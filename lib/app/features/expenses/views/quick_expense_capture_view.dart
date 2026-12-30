import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/expenses/views/add_expense_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/ocr/models/ocr_result.dart';
import 'package:carenest/app/features/ocr/services/ocr_service.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/app/shared/widgets/thumbnail_image.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class _QuickExpenseCaptureViewBody extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;

  const _QuickExpenseCaptureViewBody({
    required this.adminEmail,
    required this.organizationId,
  });

  @override
  ConsumerState<_QuickExpenseCaptureViewBody> createState() =>
      _QuickExpenseCaptureViewState();
}

class _QuickExpenseCaptureViewState
    extends ConsumerState<_QuickExpenseCaptureViewBody> {
  bool _isCapturing = true;
  bool _isProcessing = false;
  XFile? _capturedImage;
  OcrResult? _ocrResult;
  final OcrService _ocrService = OcrService();
  late final ApiMethod _api;

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: AppLocalizations.of(context)!.quickCaptureTitle,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.onPrimary,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, color: t.lime),
                    const SizedBox(width: 5),
                    Text(
                      'OCR // LIVE',
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isCapturing ? _buildCaptureLauncher() : _buildConfirmation(),
      bottomNavigationBar: _isCapturing
          ? (_isProcessing
                ? null
                : TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: 'Open Gallery',
                            icon: Icons.photo_library_outlined,
                            outlined: true,
                            borderColor: t.line,
                            uppercase: false,
                            onPressed: _scanFromGallery,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TerminalActionButton(
                            label: 'Open Camera',
                            icon: Icons.camera_alt_outlined,
                            background: t.lime,
                            uppercase: false,
                            onPressed: _scanWithNativeCamera,
                          ),
                        ),
                      ],
                    ),
                  ))
          : TerminalBottomActionBar(
              child: TerminalActionButton(
                label: AppLocalizations.of(context)!.confirmAndEdit,
                icon: Icons.arrow_forward,
                uppercase: false,
                onPressed: _navigateToAddExpenseFromState,
              ),
            ),
    );
  }

  Widget _buildViewfinderFrame({
    required BuildContext context,
    required Widget child,
    required String badgeLabel,
    String? footerLabel,
    double height = 280,
  }) {
    final t = TerminalTheme.forContext(context);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          // Four sharp L-shaped corner brackets
          Positioned(
            top: 12,
            left: 12,
            child: _cornerBracket(t.lime, true, true),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: _cornerBracket(t.lime, true, false),
          ),
          Positioned(
            bottom: 12,
            left: 12,
            child: _cornerBracket(t.lime, false, true),
          ),
          Positioned(
            bottom: 12,
            right: 12,
            child: _cornerBracket(t.lime, false, false),
          ),
          Positioned(
            top: 20,
            left: 22,
            child: TerminalStatusChip(
              label: badgeLabel,
              color: t.lime,
              showLed: true,
              fontSize: 9,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            ),
          ),
          if (footerLabel != null)
            Positioned(
              bottom: 20,
              right: 22,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.bg.withValues(alpha: 0.9),
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  footerLabel,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cornerBracket(Color color, bool isTop, bool isLeft) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        border: Border(
          top: isTop ? BorderSide(color: color, width: 2.5) : BorderSide.none,
          bottom: !isTop
              ? BorderSide(color: color, width: 2.5)
              : BorderSide.none,
          left: isLeft ? BorderSide(color: color, width: 2.5) : BorderSide.none,
          right: !isLeft
              ? BorderSide(color: color, width: 2.5)
              : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildCaptureLauncher() {
    final t = TerminalTheme.forContext(context);
    if (_isProcessing) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: t.lime, strokeWidth: 2.5),
                const SizedBox(height: 16),
                Text(
                  'PROCESSING RECEIPT...',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'EXTRACTING OCR TELEMETRY',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          _buildViewfinderFrame(
            context: context,
            height: 290,
            badgeLabel: 'SCANNER READY',
            footerLabel: 'OCR // AUTO-PARSE',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.lime.withValues(alpha: 0.12),
                      border: Border.all(color: t.lime, width: 1.5),
                    ),
                    child: Icon(Icons.camera_alt, size: 34, color: t.lime),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Scan a receipt with the native camera or pick from gallery.',
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: t.text,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: 'ENGINE',
                  value: 'OCR',
                  detail: 'Auto total',
                  accent: t.lime,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'SOURCE',
                  value: 'CAM',
                  detail: 'Or gallery',
                  accent: t.cobalt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'OUTPUT',
                  value: 'EXP',
                  detail: 'Pre-filled',
                  accent: t.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const TerminalNoticeBanner(
            label: 'GUIDE',
            message:
                'Frame the entire receipt flat under good lighting so merchant, date, and total amount parse accurately.',
            isError: false,
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmation() {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          _buildViewfinderFrame(
            context: context,
            height: 290,
            badgeLabel: 'RECEIPT LOCKED',
            footerLabel: _ocrResult != null ? 'OCR // PARSED' : 'IMG // READY',
            child: _capturedImage != null
                ? ThumbnailImage(image: FileImage(File(_capturedImage!.path)))
                : Center(
                    child: Text(
                      l10n.capturedReceipt,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: t.muted,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          TerminalSectionBar(
            title: l10n.receiptScanned,
            trailing: 'NDIS // TAX INV',
            accent: t.lime,
          ),
          const SizedBox(height: 10),
          if (_ocrResult != null)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VENDOR',
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _ocrResult!.merchant.isNotEmpty
                                ? _ocrResult!.merchant
                                : 'Unknown Merchant',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 12.5,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DATE',
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _ocrResult!.date.isNotEmpty
                                ? _ocrResult!.date
                                : '--',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t
                                .mono(
                                  size: 11.5,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TerminalPanel(
                      color: t.lime.withValues(alpha: 0.14),
                      borderColor: t.lime,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL',
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.lime,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '\$${_ocrResult!.totalAmount.toStringAsFixed(2)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t
                                .mono(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          TerminalActionButton(
            label: l10n.retake,
            icon: Icons.refresh,
            outlined: true,
            uppercase: false,
            onPressed: () {
              setState(() {
                _isCapturing = true;
                _ocrResult = null;
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _scanWithNativeCamera() async {
    setState(() {
      _isProcessing = true;
    });
    File? imageFile;
    String rawText = '';
    try {
      final hasPermission = await _ensureCameraPermission();
      if (!hasPermission) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
        return;
      }
      final File? picked = await _ocrService.pickImage(ImageSource.camera);
      if (picked == null) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
        return;
      }
      final File? cropped = await _ocrService.cropImage(picked);
      imageFile = cropped ?? picked;
      rawText = await _ocrService.extractText(imageFile);
      _logOcrPreview(rawText, 'camera');
      final source = Platform.isIOS ? 'apple_vision' : 'google_mlkit';
      final parsed = await _api.parseReceiptText(rawText, source: source);
      if (parsed['success'] == true) {
        final dynamic data = parsed['data'] ?? parsed;
        if (data is Map<String, dynamic>) {
          _ocrResult = OcrResult.fromJson(data);
        } else {
          _ocrResult = OcrResult(
            merchant: '',
            date: '',
            totalAmount: 0.0,
            currency: 'USD',
            items: const [],
            rawText: rawText,
          );
        }
      } else {
        _ocrResult = OcrResult(
          merchant: '',
          date: '',
          totalAmount: 0.0,
          currency: 'USD',
          items: const [],
          rawText: rawText,
        );
      }
      final parsedTotal = _ocrResult?.totalAmount;
      final correctedTotal = _deriveBestTotal(rawText, parsedTotal);
      final resolvedTotal = _resolveTotal(parsedTotal, correctedTotal);
      if (resolvedTotal != null && resolvedTotal > 0) {
        _ocrResult = _withUpdatedTotal(_ocrResult, resolvedTotal, rawText);
        debugPrint(
          'QuickExpenseCaptureView: totals parsed=$parsedTotal derived=$correctedTotal resolved=$resolvedTotal',
        );
      }
      _capturedImage = XFile(imageFile.path);
      await _navigateToAddExpense(imageFile: imageFile, ocrResult: _ocrResult);
      return;
    } catch (e) {
      debugPrint('QuickExpenseCaptureView: camera scan failed: $e');
      if (imageFile != null) {
        _ocrResult ??= OcrResult(
          merchant: '',
          date: '',
          totalAmount: 0.0,
          currency: 'USD',
          items: const [],
          rawText: rawText,
        );
        _capturedImage = XFile(imageFile.path);
        await _navigateToAddExpense(
          imageFile: imageFile,
          ocrResult: _ocrResult,
        );
        return;
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<bool> _ensureCameraPermission() async {
    final status = await Permission.camera.status;
    if (status.isGranted) {
      return true;
    }
    if (status.isDenied) {
      final proceed = await _showCameraRationaleDialog();
      if (!proceed) {
        return false;
      }
      final req = await Permission.camera.request();
      if (req.isGranted) return true;
      if (mounted) {
        await _showPermissionSheet(
          title: AppLocalizations.of(context)!.permissionRequired,
          message:
              '${AppLocalizations.of(context)!.permissionCamera}\n\nEnable it in Settings to scan receipts.',
        );
      }
      return false;
    }
    if (status.isRestricted) {
      if (mounted) {
        await _showPermissionSheet(
          title: AppLocalizations.of(context)!.permissionRequired,
          message:
              '${AppLocalizations.of(context)!.permissionCamera}\n\nCamera access is restricted on this device.',
        );
      }
      return false;
    }
    if (status.isPermanentlyDenied) {
      if (mounted) {
        await _showPermissionSheet(
          title: AppLocalizations.of(context)!.permissionRequired,
          message:
              '${AppLocalizations.of(context)!.permissionCamera}\n\nCamera access is disabled. Open Settings to enable it.',
        );
      }
      return false;
    }
    return false;
  }

  Future<bool> _showCameraRationaleDialog() async {
    final localizations = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final message =
        '${localizations.permissionCamera}\n\nWe only use the camera when you tap Scan Receipt.';
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: t.lime, width: 1.5),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TerminalStatusChip(
                    label: 'CAMERA ACCESS',
                    color: t.orange,
                    showLed: true,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  localizations.permissionRequired,
                  style: t.display(
                    size: 18,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: localizations.cancelButtonCaps,
                        outlined: true,
                        uppercase: false,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: localizations.grantPermission,
                        background: t.lime,
                        uppercase: false,
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  Future<void> _showPermissionSheet({
    required String title,
    required String message,
  }) async {
    final t = TerminalTheme.forContext(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: t.error, width: 1.5),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TerminalStatusChip(
                    label: 'PERMISSION DENIED',
                    color: t.error,
                    showLed: true,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: t.display(
                    size: 18,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: 'Open Settings',
                        outlined: true,
                        uppercase: false,
                        onPressed: () async {
                          await openAppSettings();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'Retry',
                        background: t.lime,
                        uppercase: false,
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _scanWithNativeCamera();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _scanFromGallery() async {
    setState(() {
      _isProcessing = true;
    });
    File? imageFile;
    String rawText = '';
    try {
      final File? picked = await _ocrService.pickImage(ImageSource.gallery);
      if (picked == null) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
        return;
      }
      final File? cropped = await _ocrService.cropImage(picked);
      imageFile = cropped ?? picked;
      rawText = await _ocrService.extractText(imageFile);
      _logOcrPreview(rawText, 'gallery');
      final source = Platform.isIOS ? 'apple_vision' : 'google_mlkit';
      final parsed = await _api.parseReceiptText(rawText, source: source);
      if (parsed['success'] == true) {
        final dynamic data = parsed['data'] ?? parsed;
        if (data is Map<String, dynamic>) {
          _ocrResult = OcrResult.fromJson(data);
        } else {
          _ocrResult = OcrResult(
            merchant: '',
            date: '',
            totalAmount: 0.0,
            currency: 'USD',
            items: const [],
            rawText: rawText,
          );
        }
      } else {
        _ocrResult = OcrResult(
          merchant: '',
          date: '',
          totalAmount: 0.0,
          currency: 'USD',
          items: const [],
          rawText: rawText,
        );
      }
      final parsedTotal = _ocrResult?.totalAmount;
      final correctedTotal = _deriveBestTotal(rawText, parsedTotal);
      final resolvedTotal = _resolveTotal(parsedTotal, correctedTotal);
      if (resolvedTotal != null && resolvedTotal > 0) {
        _ocrResult = _withUpdatedTotal(_ocrResult, resolvedTotal, rawText);
        debugPrint(
          'QuickExpenseCaptureView: totals parsed=$parsedTotal derived=$correctedTotal resolved=$resolvedTotal',
        );
      }
      _capturedImage = XFile(imageFile.path);
      await _navigateToAddExpense(imageFile: imageFile, ocrResult: _ocrResult);
      return;
    } catch (e) {
      debugPrint('QuickExpenseCaptureView: gallery scan failed: $e');
      if (imageFile != null) {
        _ocrResult ??= OcrResult(
          merchant: '',
          date: '',
          totalAmount: 0.0,
          currency: 'USD',
          items: const [],
          rawText: rawText,
        );
        _capturedImage = XFile(imageFile.path);
        await _navigateToAddExpense(
          imageFile: imageFile,
          ocrResult: _ocrResult,
        );
        return;
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _navigateToAddExpenseFromState() async {
    final image = _capturedImage;
    if (image == null) {
      return;
    }
    await _navigateToAddExpense(
      imageFile: File(image.path),
      ocrResult: _ocrResult,
    );
  }

  Future<void> _navigateToAddExpense({
    required File imageFile,
    required OcrResult? ocrResult,
  }) async {
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenseView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId,
          initialCategory: 'Office',
          initialReceiptFilePaths: [imageFile.path],
          initialTitle: ocrResult?.merchant,
          initialAmount: ocrResult?.totalAmount,
          initialDate: _parseOcrDate(ocrResult?.date),
          initialDescription: ocrResult?.rawText,
        ),
      ),
    );
    if (!mounted) return;
    Navigator.pop(context, result);
  }

  void _logOcrPreview(String rawText, String source) {
    final preview = rawText.trim();
    const maxLen = 200;
    final snippet = preview.length > maxLen
        ? preview.substring(0, maxLen)
        : preview;
    debugPrint(
      'QuickExpenseCaptureView: OCR preview ($source, len=${preview.length}): $snippet',
    );
  }

  OcrResult _withUpdatedTotal(OcrResult? base, double total, String rawText) {
    return OcrResult(
      merchant: base?.merchant ?? '',
      date: base?.date ?? '',
      totalAmount: total,
      currency: base?.currency ?? 'USD',
      items: base?.items ?? const [],
      rawText: base?.rawText.isNotEmpty == true ? base!.rawText : rawText,
    );
  }

  double? _deriveBestTotal(String rawText, double? parsedTotal) {
    final lines = rawText.split('\n');
    final candidates = <_AmountCandidate>[];
    for (var i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      final score = _scoreLineForTotal(lower);
      if (score == null) continue;
      final bestNear = _selectAmountNearLine(lines, i, score, parsedTotal);
      if (bestNear != null) {
        candidates.add(bestNear);
      }
    }

    if (candidates.isNotEmpty) {
      candidates.sort((a, b) => b.score.compareTo(a.score));
      return candidates.first.value;
    }

    final allAmounts = <double>[];
    for (var i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      if (_shouldIgnoreLineForTotal(lower)) continue;
      for (final hit in _extractAmounts(lines[i], i)) {
        if (hit.value > 0) allAmounts.add(hit.value);
      }
    }

    if (allAmounts.isEmpty) {
      return parsedTotal;
    }
    allAmounts.sort();
    return allAmounts.last;
  }

  _AmountCandidate? _selectAmountNearLine(
    List<String> lines,
    int index,
    int baseScore,
    double? parsedTotal,
  ) {
    final windowEnd = (index + 20).clamp(0, lines.length);
    final candidates = <double>[];
    for (var i = index; i < windowEnd; i++) {
      final lower = lines[i].toLowerCase();
      if (_shouldIgnoreLineForTotal(lower)) continue;
      for (final hit in _extractAmounts(lines[i], i)) {
        if (hit.value > 0) {
          candidates.add(hit.value);
        }
      }
    }
    if (candidates.isEmpty) {
      return null;
    }
    candidates.sort();
    if (parsedTotal != null && parsedTotal > 0) {
      final cap = parsedTotal * 3.0;
      final capped = candidates.where((value) => value <= cap).toList();
      if (capped.isNotEmpty) {
        capped.sort();
        return _AmountCandidate(capped.last, baseScore);
      }
    }
    return _AmountCandidate(candidates.last, baseScore);
  }

  List<_AmountHit> _extractAmounts(String line, int index) {
    final regex = RegExp(
      r'(?<!\d)(?:[$€£]|AUD|USD|NZD|GBP|EUR)?\s*-?\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})',
      caseSensitive: false,
    );
    final matches = regex.allMatches(line);
    final hits = <_AmountHit>[];
    for (final match in matches) {
      final token = match.group(0);
      if (token == null) continue;
      final value = _parseAmount(token);
      if (value == null) continue;
      hits.add(_AmountHit(value, index, line));
    }
    return hits;
  }

  double? _parseAmount(String token) {
    var cleaned = token.replaceAll(RegExp(r'[^\d,.\-()]'), '');
    if (cleaned.isEmpty) return null;
    final isNegative =
        cleaned.contains('-') ||
        (cleaned.startsWith('(') && cleaned.endsWith(')'));
    cleaned = cleaned.replaceAll('-', '');
    cleaned = cleaned.replaceAll('(', '');
    cleaned = cleaned.replaceAll(')', '');

    final hasDot = cleaned.contains('.');
    final hasComma = cleaned.contains(',');
    if (hasDot && hasComma) {
      final lastDot = cleaned.lastIndexOf('.');
      final lastComma = cleaned.lastIndexOf(',');
      final decimalSep = lastDot > lastComma ? '.' : ',';
      final thousandSep = decimalSep == '.' ? ',' : '.';
      cleaned = cleaned.replaceAll(thousandSep, '');
      cleaned = cleaned.replaceAll(decimalSep, '.');
      final value = double.tryParse(cleaned);
      if (value == null) return null;
      return isNegative ? -value : value;
    }

    if (hasComma) {
      final lastComma = cleaned.lastIndexOf(',');
      final decimals = cleaned.length - lastComma - 1;
      if (decimals == 2) {
        cleaned = cleaned.replaceAll('.', '');
        cleaned = cleaned.replaceAll(',', '.');
      } else {
        cleaned = cleaned.replaceAll(',', '');
      }
      final value = double.tryParse(cleaned);
      if (value == null) return null;
      return isNegative ? -value : value;
    }

    final value = double.tryParse(cleaned);
    if (value == null) return null;
    return isNegative ? -value : value;
  }

  int? _scoreLineForTotal(String lower) {
    if (lower.contains('invoice total')) return 100;
    if (lower.contains('grand total')) return 95;
    if (lower.contains('amount due') || lower.contains('amount payable')) {
      return 90;
    }
    if (lower.contains('balance due') || lower.contains('total due')) return 85;
    if (lower.contains('total') && !lower.contains('subtotal')) return 80;
    if (lower.contains('subtotal') || lower.contains('sub total')) return 30;
    return null;
  }

  bool _shouldIgnoreLineForTotal(String lower) {
    return lower.contains('change') ||
        lower.contains('cash') ||
        lower.contains('tender') ||
        lower.contains('paid') ||
        lower.contains('round') ||
        lower.contains('gst') ||
        lower.contains('vat') ||
        lower.contains('tax') ||
        lower.contains('discount');
  }

  double? _resolveTotal(double? parsed, double? derived) {
    if (parsed == null || parsed <= 0) return derived;
    if (derived == null || derived <= 0) return parsed;
    if (derived > parsed * 3.0) return parsed;
    return derived;
  }

  DateTime? _parseOcrDate(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;

    final direct = DateTime.tryParse(trimmed);
    if (direct != null) return direct;

    final match = RegExp(
      r'(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})',
    ).firstMatch(trimmed);
    if (match != null) {
      final part1 = int.tryParse(match.group(1) ?? '');
      final part2 = int.tryParse(match.group(2) ?? '');
      var year = int.tryParse(match.group(3) ?? '');
      if (part1 == null || part2 == null || year == null) return null;
      if (year < 100) year += 2000;

      final dayFirst = part1 > 12 || part2 <= 12;
      final day = dayFirst ? part1 : part2;
      final month = dayFirst ? part2 : part1;
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
      return DateTime(year, month, day);
    }

    return null;
  }
}

class _AmountHit {
  final double value;
  final int lineIndex;
  final String line;

  _AmountHit(this.value, this.lineIndex, this.line);
}

class _AmountCandidate {
  final double value;
  final int score;

  _AmountCandidate(this.value, this.score);
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [QuickExpenseCaptureView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class QuickExpenseCaptureView extends StatelessWidget {
  final String adminEmail;
  final String organizationId;

  const QuickExpenseCaptureView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _QuickExpenseCaptureViewBody(
        adminEmail: adminEmail,
        organizationId: organizationId,
      ),
    );
  }
}
