import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/system_ui_service.dart';

/// Dark Kinetic Terminal wrapper for the profile photo upload screen.
class PhotoUploadScreen extends StatelessWidget {
  final String email;
  const PhotoUploadScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _PhotoUploadScreenBody(email: email),
    );
  }
}

class _PhotoUploadScreenBody extends ConsumerStatefulWidget {
  final String email;
  const _PhotoUploadScreenBody({required this.email});

  @override
  ConsumerState<_PhotoUploadScreenBody> createState() =>
      _PhotoUploadScreenBodyState();
}

class _PhotoUploadScreenBodyState
    extends ConsumerState<_PhotoUploadScreenBody> {
  // State variables
  File? _imageFile;
  int? _imageBytes;
  bool _isLoading = false;

  // Services and Utils
  late final ApiMethod _apiMethod;
  final ImagePicker _picker = ImagePicker();
  final ImageCropper _imageCropper = ImageCropper();
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(apiMethodProvider);
  }

  void _showSnackBar({
    required String message,
    required Color backgroundColor,
  }) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final foregroundColor = terminalInkOn(backgroundColor);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: foregroundColor,
          ),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _pickImage() async {
    final t = TerminalTheme.forContext(context);
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80, // Slightly higher quality for better cropping
      );

      if (pickedFile == null) return;

      // Hide system UI before cropping
      await SystemUIService.hideSystemUI();

      final croppedFile = await _imageCropper.cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1.0, ratioY: 1.0),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Photo',
            toolbarColor: t.lime,
            toolbarWidgetColor: t.onPrimary,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            hideBottomControls:
                true, // Hide bottom controls to avoid navigation bar interference
            statusBarLight: false,
            activeControlsWidgetColor: t.lime,
            cropFrameColor: t.lime,
            cropGridColor: t.lime.withValues(alpha: 0.5),
            dimmedLayerColor: t.bg.withValues(alpha: 0.8),
            showCropGrid: true,
            cropFrameStrokeWidth: 3,
            cropGridStrokeWidth: 1,
            cropGridRowCount: 3,
            cropGridColumnCount: 3,
            backgroundColor: t.bg,
          ),
          IOSUiSettings(
            title: 'Crop Photo',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            hidesNavigationBar: true,
          ),
        ],
      );

      // Show system UI after cropping
      await SystemUIService.showSystemUI();

      if (croppedFile != null) {
        final file = File(croppedFile.path);
        final length = await file.length();
        if (!mounted) return;
        setState(() {
          _imageFile = file;
          _imageBytes = length;
        });
      }
    } catch (e) {
      // Ensure system UI is restored even if cropping fails
      await SystemUIService.showSystemUI();
      debugPrint('Error picking/cropping image: $e');
      if (mounted) {
        _showSnackBar(
          message: 'Could not select image. Please try again.',
          backgroundColor: TerminalTheme.warningFor(context),
        );
      }
    }
  }

  Future<void> _uploadPhoto() async {
    if (_imageFile == null) {
      _showSnackBar(
        message: 'Please select an image first',
        backgroundColor: TerminalTheme.warningFor(context),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _apiMethod.uploadPhoto(widget.email, _imageFile!);

      final isSuccess =
          response['success'] == true || response['statusCode'] == 200;

      if (isSuccess) {
        // Instant UI update with local image bytes
        final localBytes = await _imageFile!.readAsBytes();
        ref.read(photoDataProvider.notifier).updatePhotoData(localBytes);
        await SharedPreferencesUtils().setPhoto(localBytes, widget.email);

        if (mounted) {
          _showSnackBar(
            message: 'Photo uploaded successfully',
            backgroundColor: TerminalTheme.successFor(context),
          );
        }

        // Non-blocking background refresh to sync with server
        // (won't overwrite local data on failure)
        ref
            .read(photoDataProvider.notifier)
            .fetchPhotoData(widget.email, forceRefresh: true);

        // Pop after delay
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      } else {
        if (mounted) {
          _showSnackBar(
            message: response['message'] ?? 'Upload failed',
            backgroundColor: TerminalTheme.warningFor(context),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          message: 'Error uploading photo: $e',
          backgroundColor: TerminalTheme.warningFor(context),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '0.0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb < 0.1) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${mb.toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Profile Photo',
        subtitle: 'NDIS // MEDIA',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children:
                    [
                          TerminalContextBanner(
                            label: 'PROFILE MEDIA',
                            title: 'Show Your Best Side',
                            subtitle:
                                'A great photo builds trust and makes your profile stand out.',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 14),
                          _buildMediaPanel(t),
                          const SizedBox(height: 14),
                          _buildQueuePanel(t),
                          const SizedBox(height: 14),
                          _buildTipsCard(t),
                          const SizedBox(height: 12),
                        ]
                        .animate(interval: 70.ms)
                        .fadeIn(duration: 280.ms, curve: t.hudCurve)
                        .slideY(
                          begin: 0.08,
                          duration: 280.ms,
                          curve: t.hudCurve,
                        ),
              ),
            ),
          ),
          TerminalBottomActionBar(
            child: _imageFile != null
                ? TerminalActionButton(
                    label: 'Upload & Save',
                    icon: Icons.cloud_upload_outlined,
                    isLoading: _isLoading,
                    onPressed: _isLoading ? null : _uploadPhoto,
                    uppercase: false,
                  )
                : TerminalActionButton(
                    label: 'Choose from Gallery',
                    icon: Icons.add_photo_alternate_outlined,
                    onPressed: _pickImage,
                    uppercase: false,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPanel(TerminalThemeContext t) {
    return TerminalPanel(
      borderColor: _imageFile == null ? t.line : t.lime,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: _imageFile == null
                  ? _buildPlaceholder(t)
                  : _buildImagePreview(t),
            ),
          ),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: _imageFile == null ? 'Choose from Gallery' : 'Change Photo',
            icon: Icons.add_photo_alternate_outlined,
            onPressed: _isLoading ? null : _pickImage,
            outlined: _imageFile != null,
            uppercase: false,
            height: 42,
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(TerminalThemeContext t) {
    return Container(
      key: const ValueKey('photo_placeholder'),
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.lime.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.12),
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Icon(Icons.add_a_photo_outlined, color: t.lime, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            'TAP TO SELECT MEDIA',
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'JPG, PNG • 1:1 SQUARE CROP',
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(TerminalThemeContext t) {
    return Container(
      key: const ValueKey('image_preview'),
      height: 240,
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.lime, width: 2),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(_imageFile!, fit: BoxFit.cover),
          Positioned(
            right: 8,
            bottom: 8,
            child: TerminalStatusChip(
              label: _isLoading ? 'UPLOADING' : 'SELECTED',
              color: _isLoading ? t.orange : t.lime,
              filled: true,
              showLed: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueuePanel(TerminalThemeContext t) {
    final statusLabel = _isLoading
        ? 'UPLOADING'
        : (_imageFile != null ? 'READY' : 'STANDBY');
    final progress = _imageFile != null ? 1.0 : 0.0;
    final barColor = _isLoading ? t.orange : t.lime;

    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'UPLOAD QUEUE // $statusLabel',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                _formatBytes(_imageBytes),
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: _imageFile != null ? barColor : t.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalProgressBar(value: progress, color: barColor, height: 6),
        ],
      ),
    );
  }

  Widget _buildTipsCard(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.cobalt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'A Few Quick Tips',
            trailing: '03 RULES',
            accent: t.cobalt,
          ),
          const SizedBox(height: 14),
          _buildTipRow(
            t,
            Icons.face_retouching_natural,
            'Use a clear, recent photo of your face.',
          ),
          const SizedBox(height: 10),
          _buildTipRow(
            t,
            Icons.wb_sunny_outlined,
            'Find a spot with good, natural lighting.',
          ),
          const SizedBox(height: 10),
          _buildTipRow(
            t,
            Icons.blur_off_outlined,
            'A simple, uncluttered background works best.',
          ),
        ],
      ),
    );
  }

  Widget _buildTipRow(TerminalThemeContext t, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.bg,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Icon(icon, color: t.lime, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
