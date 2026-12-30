import 'dart:io';

import 'package:carenest/config/environment.dart';
import 'package:carenest/backend/pinned_http_client.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

enum _PdfLoadError { unsupported, failed }

class PdfViewPage extends StatefulWidget {
  final String pdfPath;
  final List<String> receiptUrls;

  const PdfViewPage({
    super.key,
    required this.pdfPath,
    this.receiptUrls = const [],
  });

  @override
  State<PdfViewPage> createState() => _PdfViewPageState();
}

class _PdfViewPageState extends State<PdfViewPage> {
  PdfControllerPinch? _pdfController;
  _PdfLoadError? _pdfError;
  bool _isSharing = false;
  bool _isDownloading = false;
  bool _isOpeningReceipt = false;
  bool _isOpeningExternally = false;

  @override
  void initState() {
    super.initState();
    debugPrint('📄 PdfViewPage: Initializing with path: ${widget.pdfPath}');
    debugPrint(
      '📄 PdfViewPage: Receipt URLs count: ${widget.receiptUrls.length}',
    );
    debugPrint('📄 PdfViewPage: Receipt URLs: ${widget.receiptUrls}');
    _openPdf();
  }

  Future<void> _openPdf() async {
    try {
      if (!await hasPdfSupport()) {
        if (!mounted) return;
        setState(() {
          _pdfError = _PdfLoadError.unsupported;
        });
        return;
      }
      final document = await PdfDocument.openFile(widget.pdfPath);
      if (!mounted) {
        await document.close();
        return;
      }
      setState(() {
        _pdfController = PdfControllerPinch(
          document: Future<PdfDocument>.value(document),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pdfError = e is PlatformNotSupportedException
            ? _PdfLoadError.unsupported
            : _PdfLoadError.failed;
      });
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    if (_isOpeningReceipt) return;

    setState(() => _isOpeningReceipt = true);
    final cleanUrl = url.trim().replaceAll('`', '');
    debugPrint('🔗 PdfViewPage: Attempting to launch URL: $cleanUrl');
    final uri = Uri.parse(cleanUrl);
    try {
      final isPrivateR2ApiHost = AppConfig.isPrivateR2StorageHost(uri.host);
      final isFilesDownloadProxy = uri.path.contains('/files/download');
      debugPrint(
        '🔗 PdfViewPage: URL classification host=${uri.host}, isPrivateR2ApiHost=$isPrivateR2ApiHost, isFilesDownloadProxy=$isFilesDownloadProxy',
      );

      if (isPrivateR2ApiHost || isFilesDownloadProxy) {
        final proxyUrl = isFilesDownloadProxy
            ? uri.toString()
            : AppConfig.buildFilesProxyUrl(uri.toString());
        await _downloadAndOpenAuthenticated(proxyUrl);
        return;
      }

      // Check if we can launch, but don't stop if we can't (as it might be a false negative)
      final canLaunch = await canLaunchUrl(uri);
      debugPrint('🔗 PdfViewPage: canLaunchUrl returned $canLaunch');

      if (!canLaunch) {
        debugPrint(
          '⚠️ PdfViewPage: canLaunchUrl is false, but attempting launch anyway...',
        );
      }

      // Try external application mode first (opens in browser/external app)
      debugPrint('🔗 PdfViewPage: Trying LaunchMode.externalApplication...');
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          debugPrint('✅ PdfViewPage: launchUrl(externalApplication) success');
          return;
        }
      } catch (e) {
        debugPrint('❌ PdfViewPage: launchUrl(externalApplication) failed: $e');
      }

      // Fallback to platform default (might use Custom Tabs / In-App Browser)
      debugPrint(
        '⚠️ PdfViewPage: Falling back to LaunchMode.platformDefault...',
      );
      if (await launchUrl(uri, mode: LaunchMode.platformDefault)) {
        debugPrint('✅ PdfViewPage: launchUrl(platformDefault) success');
        return;
      }

      // If we got here, everything failed
      debugPrint('❌ PdfViewPage: All launch attempts failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.receiptOpenFailed),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ PdfViewPage: Exception launching URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.receiptOpenError(e.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningReceipt = false);
      }
    }
  }

  Future<void> _downloadAndOpenAuthenticated(String url) async {
    final l10n = AppLocalizations.of(context)!;
    final uri = Uri.parse(url);
    final headers = <String, String>{};

    final user = FirebaseAuth.instance.currentUser;
    final idToken = await user?.getIdToken();
    if (idToken != null && idToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $idToken';
    }

    try {
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      if (appCheckToken != null && appCheckToken.isNotEmpty) {
        headers['X-Firebase-AppCheck'] = appCheckToken;
      }
    } catch (_) {
      // App Check token is optional for this operation.
    }

    // Backend-hosted receipts go through the CA-pinned client (GTS roots
    // only); third-party URLs fall back to the system-trust client.
    final response = await PinnedHttpClient.clientForBackendUrl(
      AppConfig.baseUrl,
      uri,
    ).get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw Exception(l10n.receiptDownloadHttpError(response.statusCode));
    }

    final fileName = _extractFileName(response, uri);
    final tempDir = await getTemporaryDirectory();
    final filePath = '${tempDir.path}/$fileName';
    final file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);

    final result = await OpenFile.open(filePath);
    if (result.type != ResultType.done) {
      throw Exception(result.message);
    }
  }

  String _extractFileName(http.Response response, Uri fallbackUri) {
    final disposition = response.headers['content-disposition'] ?? '';
    final quotedMatch = RegExp(
      r'filename=\"([^\"]+)\"',
    ).firstMatch(disposition);
    if (quotedMatch != null && quotedMatch.groupCount >= 1) {
      final value = quotedMatch.group(1);
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    final sourceUrl = fallbackUri.queryParameters['url'];
    if (sourceUrl != null && sourceUrl.isNotEmpty) {
      final source = Uri.tryParse(sourceUrl);
      final sourceName = source?.pathSegments.isNotEmpty == true
          ? source!.pathSegments.last
          : '';
      if (sourceName.isNotEmpty) return sourceName;
    }

    final fallbackName = fallbackUri.pathSegments.isNotEmpty
        ? fallbackUri.pathSegments.last
        : '';
    if (fallbackName.isNotEmpty) return fallbackName;
    return 'receipt_${DateTime.now().millisecondsSinceEpoch}';
  }

  void _showReceiptsDialog(BuildContext context) {
    debugPrint('Show receipts dialog called');
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.attachedReceipts,
                style: BauhausDesign.getTextTheme(context).headlineSmall,
              ),
              const SizedBox(height: 20),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.receiptUrls.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    return Semantics(
                      button: true,
                      label: AppLocalizations.of(
                        context,
                      )!.openReceiptNumber(index + 1),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Icon(
                          Icons.description_outlined,
                          size: 24,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          AppLocalizations.of(
                            context,
                          )!.receiptNumber(index + 1),
                          style: BauhausDesign.getTextTheme(context).bodyLarge,
                        ),
                        trailing: const Icon(Icons.open_in_new, size: 20),
                        onTap: () {
                          Navigator.pop(context);
                          _launchUrl(widget.receiptUrls[index]);
                        },
                        tileColor: colorScheme.surface,
                        shape: RoundedRectangleBorder(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleShare() async {
    if (_isSharing) return;

    setState(() => _isSharing = true);
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(widget.pdfPath)],
          subject: AppLocalizations.of(context)!.invoicePdfTitle,
          sharePositionOrigin: box != null
              ? box.localToGlobal(Offset.zero) & box.size
              : null,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.pdfShareError(e.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  static bool _isPickerCancel(Object error) {
    if (error is! PlatformException) return false;
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code == 'cancel' ||
        code == 'cancelled' ||
        code == 'canceled' ||
        code == 'already_active' ||
        message.contains('cancel');
  }

  Future<void> _handleDownload() async {
    if (_isDownloading) return;

    setState(() => _isDownloading = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      final file = File(widget.pdfPath);
      if (!file.existsSync()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.pdfSaveError('File not found')),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.pdfSaveError('The PDF file is empty')),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
        return;
      }
      final fileName = widget.pdfPath.split('/').last;
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save PDF',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
      if (!mounted) return;
      if (savedPath == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Save cancelled')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.pdfSavedSuccessfully),
            backgroundColor: Theme.of(context).colorScheme.secondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        if (_isPickerCancel(e)) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Save cancelled')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.pdfSaveError(e.toString()),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<void> _handleOpenExternally() async {
    if (_isOpeningExternally) return;

    setState(() => _isOpeningExternally = true);
    try {
      final result = await OpenFile.open(widget.pdfPath);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.pdfOpenError(e.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningExternally = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final pdfController = _pdfController;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.invoicePdfTitle,
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: colorScheme.onSurface, width: 2),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: _isOpeningExternally
                ? SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  )
                : BauhausIconButton(
                    icon: Icons.open_in_new,
                    onPressed: _handleOpenExternally,
                    variant: BauhausActionVariant.neutral,
                    tooltip: l10n.pdfOpenExternally,
                  ),
          ),
          if (widget.receiptUrls.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: _isOpeningReceipt
                  ? SizedBox(
                      width: 40,
                      height: 40,
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                  : BauhausIconButton(
                      icon: Icons.receipt_long,
                      onPressed: () {
                        if (widget.receiptUrls.length == 1) {
                          _launchUrl(widget.receiptUrls.first);
                        } else {
                          _showReceiptsDialog(context);
                        }
                      },
                      variant: BauhausActionVariant.neutral,
                      tooltip: l10n.viewReceipts,
                    ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: _isSharing
                ? SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  )
                : BauhausIconButton(
                    icon: Icons.share,
                    onPressed: _handleShare,
                    variant: BauhausActionVariant.neutral,
                    tooltip: l10n.pdfShare,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: _isDownloading
                ? SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  )
                : BauhausIconButton(
                    icon: Icons.download,
                    onPressed: _handleDownload,
                    variant: BauhausActionVariant.neutral,
                    tooltip: l10n.pdfDownload,
                  ),
          ),
          if (_pdfController != null)
            PdfPageNumber(
              controller: _pdfController!,
              builder: (_, loadingState, page, pagesCount) => Container(
                alignment: Alignment.center,
                margin: EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space3,
                  vertical: 8, // Adjust vertical padding for app bar alignment
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space3,
                  vertical: BauhausDesign.space1,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$page/${pagesCount ?? 0}',
                  style: BauhausDesign.getTextTheme(context).labelLarge
                      ?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
        ],
      ),
      body: pdfController == null
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _pdfError == null
                          ? Icons.picture_as_pdf_outlined
                          : Icons.error_outline,
                      size: 56,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      switch (_pdfError) {
                        _PdfLoadError.unsupported => l10n.pdfViewingUnsupported,
                        _PdfLoadError.failed => l10n.pdfCouldNotLoad,
                        null => l10n.pdfLoading,
                      },
                      textAlign: TextAlign.center,
                      style: BauhausDesign.getTextTheme(context).bodyLarge,
                    ),
                  ],
                ),
              ),
            )
          : PdfViewPinch(
              controller: pdfController,
              onDocumentError: (error) {
                debugPrint('PDF Viewer Error: $error');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.pdfLoadingError(error.toString())),
                    backgroundColor: colorScheme.error,
                    duration: const Duration(seconds: 5),
                  ),
                );
              },
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: pdfController == null
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                FloatingActionButton(
                  heroTag: '-',
                  backgroundColor: colorScheme.surface,
                  foregroundColor: colorScheme.primary,
                  elevation: 2,
                  child: const Icon(Icons.keyboard_arrow_left, size: 28),
                  onPressed: () {
                    pdfController.previousPage(
                      curve: Curves.ease,
                      duration: const Duration(milliseconds: 100),
                    );
                  },
                ),
                SizedBox(width: BauhausDesign.space4),
                FloatingActionButton(
                  heroTag: '+',
                  backgroundColor: colorScheme.surface,
                  foregroundColor: colorScheme.primary,
                  elevation: 2,
                  child: const Icon(Icons.keyboard_arrow_right, size: 28),
                  onPressed: () {
                    pdfController.nextPage(
                      curve: Curves.ease,
                      duration: const Duration(milliseconds: 100),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
