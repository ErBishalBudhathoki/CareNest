import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import 'package:path/path.dart' as path;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carenest/app/shared/widgets/authed_network_image.dart';
import 'package:carenest/app/shared/widgets/thumbnail_image.dart';
import 'package:carenest/config/environment.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'file_types.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Enhanced file viewer widget that supports multiple file types
/// including images, PDFs, and Word documents with proper error handling
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class EnhancedFileViewerWidget extends ConsumerWidget {
  final List<String> filePaths;
  final String? description;

  const EnhancedFileViewerWidget({
    super.key,
    required this.filePaths,
    this.description,
  });

  /// Get file type based on extension
  ExpenseFileType _getFileType(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    switch (extension) {
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.gif':
      case '.bmp':
      case '.webp':
        return ExpenseFileType.image;
      case '.pdf':
        return ExpenseFileType.pdf;
      case '.doc':
      case '.docx':
        return ExpenseFileType.document;
      default:
        return ExpenseFileType.unknown;
    }
  }

  /// Get appropriate icon for file type
  IconData _getFileIcon(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    switch (extension) {
      case '.pdf':
        return Icons.picture_as_pdf;
      case '.doc':
      case '.docx':
        return Icons.description;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.gif':
      case '.bmp':
      case '.webp':
        return Icons.image;
      default:
        return Icons.attach_file;
    }
  }

  /// Get file color based on type
  Color _getFileColor(BuildContext context, String filePath) {
    final colorScheme = Theme.of(context).colorScheme;
    final extension = path.extension(filePath).toLowerCase();
    switch (extension) {
      case '.pdf':
        return colorScheme.error;
      case '.doc':
      case '.docx':
        return colorScheme.secondary;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.gif':
      case '.bmp':
      case '.webp':
        return colorScheme.secondary;
      default:
        return colorScheme.onSurfaceVariant;
    }
  }

  /// Check if the path is a URL (server file) or local file path
  bool _isUrl(String path) {
    return path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('/uploads/');
  }

  /// Get the full server URL for uploaded files
  String _getServerUrl(String path) {
    final resolved = AppConfig.resolveResourceUrl(path);
    debugPrint(
      'Constructing server URL: originalPath=$path, fullUrl=$resolved',
    );
    return resolved;
  }

  /// Get file size in readable format
  String _getFileSize(String filePath) {
    try {
      if (_isUrl(filePath)) {
        return 'Server file';
      }

      final file = File(filePath);
      if (!file.existsSync()) return 'File not found';

      final bytes = file.lengthSync();
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (e) {
      return 'Unknown size';
    }
  }

  /// Open file with appropriate viewer
  Future<void> _openFile(
    BuildContext context,
    WidgetRef ref,
    String filePath,
  ) async {
    final fileType = _getFileType(filePath);
    final isServerFile = _isUrl(filePath);

    // Check if local file exists (only for local files)
    if (!isServerFile) {
      final file = File(filePath);
      if (!file.existsSync()) {
        _showErrorDialog(
          context,
          'File not found',
          'The selected file could not be found on the device.',
        );
        return;
      }
    }

    try {
      switch (fileType) {
        case ExpenseFileType.image:
          // Show full-screen image viewer
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => _FullScreenImageViewer(
                imagePath: filePath,
                isServerFile: isServerFile,
              ),
            ),
          );
          break;
        case ExpenseFileType.pdf:
        case ExpenseFileType.document:
          if (isServerFile) {
            // For server files, download and open locally for better compatibility
            await _downloadAndOpenFile(context, ref, filePath);
          } else {
            // For local files, try to open with open_file package
            try {
              final result = await OpenFile.open(filePath);
              if (!context.mounted) return;
              if (result.type != ResultType.done) {
                debugPrint('OpenFile result: ${result.message}');
                _showErrorDialog(
                  context,
                  'Cannot open file',
                  'No app found to open this file type. Please install a PDF or document viewer app.',
                );
              }
            } catch (e) {
              if (!context.mounted) return;
              debugPrint('Error opening local file: $e');
              _showErrorDialog(
                context,
                'Error opening file',
                'Failed to open the file: $e',
              );
            }
          }
          break;
        case ExpenseFileType.unknown:
          _showErrorDialog(
            context,
            'Unsupported file type',
            'This file type is not supported for viewing.',
          );
          break;
      }
    } catch (e) {
      if (!context.mounted) return;
      _showErrorDialog(
        context,
        'Error opening file',
        'An error occurred while trying to open the file: $e',
      );
    }
  }

  /// Check if file exists on server
  Future<bool> _checkFileAvailability(WidgetRef ref, String url) async {
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final response = await apiMethod.head(url);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error checking file availability: $e');
      return false;
    }
  }

  /// Download and open server file locally
  Future<void> _downloadAndOpenFile(
    BuildContext context,
    WidgetRef ref,
    String filePath,
  ) async {
    BuildContext? dialogContext;

    try {
      final serverUrl = _getServerUrl(filePath);
      debugPrint(
        'DEBUG: Starting download for file: $filePath (URL: $serverUrl)',
      );

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          dialogContext = context;
          return AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text(AppLocalizations.of(context)!.checkingFileAvailability),
              ],
            ),
          );
        },
      );

      // Check availability first
      final isAvailable = await _checkFileAvailability(ref, serverUrl);
      if (!context.mounted) return;

      if (!isAvailable) {
        if (dialogContext != null &&
            dialogContext!.mounted &&
            Navigator.of(dialogContext!).canPop()) {
          Navigator.of(dialogContext!).pop();
          dialogContext = null;
        }
        _showErrorDialog(
          context,
          'File Unavailable',
          'The requested file could not be found on the server. It may have been moved or deleted.',
        );
        return;
      }

      // Update dialog text
      if (dialogContext != null &&
          dialogContext!.mounted &&
          Navigator.of(dialogContext!).canPop()) {
        Navigator.of(dialogContext!).pop();
        dialogContext = null;
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          dialogContext = context;
          return AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text(AppLocalizations.of(context)!.downloadingFile),
              ],
            ),
          );
        },
      );

      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final response = await apiMethod.getRawUrl(serverUrl);
      if (!context.mounted) return;
      debugPrint('DEBUG: HTTP response status: ${response.statusCode}');
      debugPrint(
        'DEBUG: Response content length: ${response.bodyBytes.length}',
      );

      if (response.statusCode == 200) {
        // Get temporary directory
        final tempDir = await getTemporaryDirectory();
        final fileName = path.basename(filePath);
        final tempFile = File('${tempDir.path}/$fileName');

        debugPrint('DEBUG: Saving file to: ${tempFile.path}');

        // Write file to temporary location
        await tempFile.writeAsBytes(response.bodyBytes);

        debugPrint(
          'DEBUG: File saved successfully, size: ${await tempFile.length()} bytes',
        );

        // Close loading dialog before opening file
        if (dialogContext != null &&
            dialogContext!.mounted &&
            Navigator.of(dialogContext!).canPop()) {
          Navigator.of(dialogContext!).pop();
          dialogContext = null;
        }

        debugPrint('DEBUG: Attempting to open file with OpenFile package');

        // Try to open with open_file package
        final result = await OpenFile.open(tempFile.path);
        if (!context.mounted) return;
        debugPrint('DEBUG: OpenFile result type: ${result.type}');
        debugPrint('DEBUG: OpenFile result message: ${result.message}');

        if (result.type != ResultType.done) {
          debugPrint('OpenFile result: ${result.message}');
          _showErrorDialog(
            context,
            'Cannot open file',
            'No app found to open this file type. Please install a PDF or document viewer app.\n\nResult: ${result.message}',
          );
        } else {
          debugPrint('DEBUG: File opened successfully!');
        }
      } else {
        // Close loading dialog on error
        if (dialogContext != null &&
            dialogContext!.mounted &&
            Navigator.of(dialogContext!).canPop()) {
          Navigator.of(dialogContext!).pop();
          dialogContext = null;
        }

        debugPrint(
          'DEBUG: HTTP request failed with status: ${response.statusCode}',
        );
        _showErrorDialog(
          context,
          'Download failed',
          'Failed to download file from server. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      debugPrint('DEBUG: Exception in _downloadAndOpenFile: $e');

      // Close loading dialog if still open
      if (dialogContext != null &&
          dialogContext!.mounted &&
          Navigator.of(dialogContext!).canPop()) {
        Navigator.of(dialogContext!).pop();
      }

      debugPrint('Error downloading/opening file: $e');
      _showErrorDialog(
        context,
        'Error',
        'Failed to download or open the file: $e',
      );
    }
  }

  /// Show error dialog
  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      ),
    );
  }

  /// Show detailed error dialog for image loading failures with retry option
  void _showImageErrorDialog(
    BuildContext context,
    String filePath,
    String url,
    String error,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            SizedBox(width: 8),
            Text(AppLocalizations.of(context)!.imageLoadError),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Failed to load image from server:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                path.basename(filePath),
                style: TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Error details:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 4.0),
            Container(
              padding: EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.error.withValues(alpha: 0.1),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.error.withValues(alpha: 0.1),
                ),
              ),
              child: Text(
                error,
                style: TextStyle(
                  fontSize: 12,
                ).copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This might be due to:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              '• Network connectivity issues\n• Server file not found\n• Invalid file format\n• Server configuration problems',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context)!.close),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Force rebuild to retry loading
              (context as Element).markNeedsBuild();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              foregroundColor: Theme.of(context).colorScheme.onSecondary,
            ),
            child: Text(AppLocalizations.of(context)!.retryButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (filePaths.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Icon(
              Icons.attach_file,
              color: Theme.of(context).colorScheme.secondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Receipt Attachments',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.secondary.withValues(alpha: 0.1),
              ),
              child: Text(
                '${filePaths.length} file${filePaths.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Files grid
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: filePaths.length,
            itemBuilder: (context, index) {
              final filePath = filePaths[index];
              final fileType = _getFileType(filePath);
              final fileName = path.basename(filePath);
              final isServerFile = _isUrl(filePath);
              final fileExists = isServerFile || File(filePath).existsSync();

              return GestureDetector(
                onTap: () => _openFile(context, ref, filePath),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border.all(
                      color: fileExists
                          ? _getFileColor(
                              context,
                              filePath,
                            ).withValues(alpha: 0.1)
                          : Theme.of(
                              context,
                            ).colorScheme.error.withValues(alpha: 0.1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // File preview/icon
                      Expanded(
                        flex: 3,
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: fileExists
                                ? _getFileColor(
                                    context,
                                    filePath,
                                  ).withValues(alpha: 0.1)
                                : Theme.of(
                                    context,
                                  ).colorScheme.error.withValues(alpha: 0.1),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              topRight: Radius.circular(12),
                            ),
                          ),
                          child: fileExists
                              ? (fileType == ExpenseFileType.image
                                    ? ClipRRect(
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(12),
                                          topRight: Radius.circular(12),
                                        ),
                                        child: isServerFile
                                            ? ThumbnailImage(
                                                image:
                                                    CachedNetworkImageProvider(
                                                      _getServerUrl(filePath),
                                                      cacheManager:
                                                          AuthedCacheManager
                                                              .instance,
                                                    ),
                                                frameBuilder:
                                                    (
                                                      context,
                                                      child,
                                                      frame,
                                                      wasSynchronouslyLoaded,
                                                    ) {
                                                      if (wasSynchronouslyLoaded ||
                                                          frame != null)
                                                        return child;
                                                      return const Center(
                                                        child:
                                                            CircularProgressIndicator(),
                                                      );
                                                    },
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      final url = _getServerUrl(
                                                        filePath,
                                                      );
                                                      debugPrint(
                                                        'Failed to load image from URL: $url',
                                                      );
                                                      debugPrint(
                                                        'Error: $error',
                                                      );
                                                      return GestureDetector(
                                                        onTap: () {
                                                          // Show detailed error dialog and retry option
                                                          _showImageErrorDialog(
                                                            context,
                                                            filePath,
                                                            url,
                                                            error.toString(),
                                                          );
                                                        },
                                                        child:
                                                            _buildImageErrorWidget(
                                                              context,
                                                              filePath,
                                                              url,
                                                              error.toString(),
                                                            ),
                                                      );
                                                    },
                                              )
                                            : ThumbnailImage(
                                                image: FileImage(
                                                  File(filePath),
                                                ),
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return _buildFileIcon(
                                                        context,
                                                        filePath,
                                                        fileExists,
                                                      );
                                                    },
                                              ),
                                      )
                                    : _buildFileIcon(
                                        context,
                                        filePath,
                                        fileExists,
                                      ))
                              : _buildFileIcon(context, filePath, fileExists),
                        ),
                      ),

                      // File info
                      Expanded(
                        flex: 2,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  fileName,
                                  style: TextStyle(fontSize: 12).copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: fileExists
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.onSurface
                                        : Theme.of(context).colorScheme.error,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(height: 4.0),
                              Text(
                                fileExists
                                    ? _getFileSize(filePath)
                                    : 'File not found',
                                style: TextStyle(fontSize: 12).copyWith(
                                  fontSize: 9,
                                  color: fileExists
                                      ? Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant
                                      : Theme.of(context).colorScheme.error,
                                ),
                              ),
                              if (fileExists) ...[
                                SizedBox(height: 4.0),
                                Text(
                                  'Tap to view',
                                  style: TextStyle(fontSize: 12).copyWith(
                                    fontSize: 8,
                                    color: _getFileColor(context, filePath),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Description
        if (description != null && description!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              border: Border.all(
                color: Theme.of(context).colorScheme.secondaryContainer,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.description,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Build file icon widget
  Widget _buildFileIcon(
    BuildContext context,
    String filePath,
    bool fileExists,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          fileExists ? _getFileIcon(filePath) : Icons.error_outline,
          size: 40,
          color: fileExists
              ? _getFileColor(context, filePath)
              : Theme.of(context).colorScheme.error,
        ),
        SizedBox(height: 8.0),
        Text(
          fileExists
              ? path.extension(filePath).toUpperCase().substring(1)
              : 'ERROR',
          style: TextStyle(fontSize: 12).copyWith(
            fontWeight: FontWeight.bold,
            color: fileExists
                ? _getFileColor(context, filePath)
                : Theme.of(context).colorScheme.error,
          ),
        ),
      ],
    );
  }

  /// Build enhanced error widget for image loading failures
  Widget _buildImageErrorWidget(
    BuildContext context,
    String filePath,
    String url,
    String error,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image,
            size: 32,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 4),
          Text(
            'Image failed to load',
            style: TextStyle(fontSize: 12).copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            'Tap to retry',
            style: TextStyle(fontSize: 12).copyWith(
              fontSize: 8,
              color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.error.withValues(alpha: 0.1),
              ),
            ),
            child: Text(
              'Server file',
              style: TextStyle(fontSize: 12).copyWith(
                fontSize: 7,
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen image viewer
class _FullScreenImageViewer extends StatelessWidget {
  final String imagePath;
  final bool isServerFile;

  const _FullScreenImageViewer({
    required this.imagePath,
    this.isServerFile = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        title: Text(
          path.basename(imagePath),
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.share,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: () {
              // TODO: Implement share functionality
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.shareComingSoon),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(child: InteractiveViewer(child: _buildImageWidget(context))),
    );
  }

  /// Get the full server URL for uploaded files
  String _getServerUrl(String path) {
    return AppConfig.resolveResourceUrl(path);
  }

  /// Build the appropriate image widget based on file type
  Widget _buildImageWidget(BuildContext context) {
    if (isServerFile) {
      final serverUrl = _getServerUrl(imagePath);
      debugPrint('Full-screen viewer loading image from URL: $serverUrl');
      return CachedNetworkImage(
        imageUrl: serverUrl,
        // Backend-hosted files need Firebase credentials (private /uploads);
        // public/third-party URLs pass through untouched.
        cacheManager: AuthedCacheManager.instance,
        fit: BoxFit.contain,
        placeholder: (context, url) {
          debugPrint('Full-screen placeholder for URL: $url');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                SizedBox(height: 16),
                Text(
                  'Loading image...',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        },
        errorWidget: (context, url, error) {
          debugPrint('Full-screen error loading URL: $url');
          debugPrint('Full-screen error details: $error');
          return Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cannot load server image',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This might be due to network issues, an invalid URL, or the image may no longer exist on the server.',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.black26),
                    child: Text(
                      'URL: $url',
                      style: TextStyle(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          // Force reload by rebuilding the widget
                          Navigator.of(context).pop();
                          Future.delayed(const Duration(milliseconds: 100), () {
                            if (!context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => _FullScreenImageViewer(
                                  imagePath: imagePath,
                                  isServerFile: isServerFile,
                                ),
                              ),
                            );
                          });
                        },
                        icon: Icon(Icons.refresh),
                        label: Text(AppLocalizations.of(context)!.retryButton),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.secondary,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        icon: Icon(Icons.open_in_new),
                        label: Text(
                          AppLocalizations.of(context)!.openInBrowser,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.secondary,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSecondary,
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
    } else {
      return File(imagePath).existsSync()
          ? Image.file(
              File(imagePath),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.broken_image,
                        size: 64,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Cannot load image',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Image file not found',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
    }
  }
}
