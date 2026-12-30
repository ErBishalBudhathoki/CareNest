import 'dart:io';
import 'package:flutter/material.dart';
import 'package:carenest/app/shared/widgets/thumbnail_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/flushbar_widget.dart';
import 'package:dotted_border/dotted_border.dart';
import '../../../services/system_ui_service.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Widget for attaching photos to invoices
/// Supports both gallery selection and camera capture with high quality
class InvoicePhotoAttachmentWidget extends ConsumerStatefulWidget {
  final Function(List<File>) onPhotosSelected;
  final List<File>? initialPhotos;
  final String? photoDescription;
  final Function(String)? onDescriptionChanged;
  final int maxPhotos;

  const InvoicePhotoAttachmentWidget({
    super.key,
    required this.onPhotosSelected,
    this.initialPhotos,
    this.photoDescription,
    this.onDescriptionChanged,
    this.maxPhotos = 5,
  });

  @override
  ConsumerState<InvoicePhotoAttachmentWidget> createState() =>
      _InvoicePhotoAttachmentWidgetState();
}

class _InvoicePhotoAttachmentWidgetState
    extends ConsumerState<InvoicePhotoAttachmentWidget> {
  List<File> _selectedPhotos = [];
  final ImagePicker _picker = ImagePicker();
  final ImageCropper _imageCropper = ImageCropper();
  final FlushBarWidget _flushBarWidget = FlushBarWidget();
  final TextEditingController _descriptionController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedPhotos = widget.initialPhotos ?? [];
    _descriptionController.text = widget.photoDescription ?? '';
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromSource(ImageSource source) async {
    if (_selectedPhotos.length >= widget.maxPhotos) {
      _showMessage('Maximum ${widget.maxPhotos} photos allowed', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (source == ImageSource.gallery) {
        // For gallery, allow multiple selection
        await _pickMultipleImages();
      } else {
        // For camera, single image only
        await _pickSingleImage(source);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Error picking image: $e");
      _showMessage('Could not select photo. Please try again.', isError: true);
    }
  }

  Future<void> _pickSingleImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 90, // High quality for invoices
      maxWidth: 2048,
      maxHeight: 2048,
    );

    if (pickedFile == null) {
      setState(() => _isLoading = false);
      return;
    }

    await _processSingleImage(pickedFile.path);
  }

  Future<void> _pickMultipleImages() async {
    final remainingSlots = widget.maxPhotos - _selectedPhotos.length;

    final pickedFiles = await _picker.pickMultiImage(
      imageQuality: 90,
      maxWidth: 2048,
      maxHeight: 2048,
    );

    if (pickedFiles.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    // Limit to remaining slots
    final filesToProcess = pickedFiles.take(remainingSlots).toList();

    if (filesToProcess.length < pickedFiles.length) {
      _showMessage(
        'Only ${filesToProcess.length} photos added due to limit',
        isError: true,
      );
    }

    // Process each selected image
    for (final pickedFile in filesToProcess) {
      await _processSingleImage(pickedFile.path);
    }
  }

  Future<void> _processSingleImage(String imagePath) async {
    try {
      // Hide system UI before cropping
      await SystemUIService.hideSystemUI();

      // Optional cropping for better presentation
      final croppedFile = await _imageCropper.cropImage(
        sourcePath: imagePath,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Invoice Photo',
            toolbarColor: TerminalTheme.primaryFor(context),
            toolbarWidgetColor: Theme.of(context).colorScheme.surface,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
            hideBottomControls:
                true, // Hide bottom controls to avoid navigation bar interference
            statusBarLight: false,
            activeControlsWidgetColor: TerminalTheme.primaryFor(context),
            cropFrameColor: TerminalTheme.primaryFor(context),
            cropGridColor: TerminalTheme.primaryFor(
              context,
            ).withValues(alpha: 0.1),
            dimmedLayerColor: Colors.black.withValues(alpha: 0.1),
            showCropGrid: true,
            // Additional settings to prevent navigation bar interference
            cropFrameStrokeWidth: 3,
            cropGridStrokeWidth: 1,
            cropGridRowCount: 3,
            cropGridColumnCount: 3,
          ),
          IOSUiSettings(
            title: 'Crop Invoice Photo',
            aspectRatioLockEnabled: false,
            resetAspectRatioEnabled: true,
            hidesNavigationBar: true,
          ),
        ],
      );

      // Show system UI after cropping
      await SystemUIService.showSystemUI();

      final File finalFile = croppedFile != null
          ? File(croppedFile.path)
          : File(imagePath);

      setState(() {
        _selectedPhotos.add(finalFile);
        _isLoading = false;
      });

      widget.onPhotosSelected(_selectedPhotos);
      _showMessage('Photo added successfully!');
    } catch (e) {
      // Ensure system UI is restored even if cropping fails
      await SystemUIService.showSystemUI();

      setState(() {
        _isLoading = false;
      });

      _showMessage('Error processing image: $e', isError: true);
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _selectedPhotos.removeAt(index);
    });
    widget.onPhotosSelected(_selectedPhotos);
    _showMessage('Photo removed');
  }

  void _showMessage(String message, {bool isError = false}) {
    _flushBarWidget.flushBar(
      title: isError ? 'Error' : 'Success',
      message: message,
      context: context,
      backgroundColor: isError
          ? TerminalTheme.errorFor(context)
          : TerminalTheme.successFor(context),
    );
  }

  void _showPhotoSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Add Invoice Photo',
                style: TerminalTheme.textTheme(
                  context,
                ).titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              _buildSourceOption(
                icon: Icons.camera_alt_outlined,
                title: 'Take Photo',
                subtitle: 'Use device camera for high quality',
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromSource(ImageSource.camera);
                },
              ),
              _buildSourceOption(
                icon: Icons.photo_library_outlined,
                title: 'Choose from Gallery',
                subtitle: 'Select from existing photos',
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromSource(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: TerminalTheme.primaryFor(context).withValues(alpha: 0.1),
        ),
        child: Icon(icon, color: TerminalTheme.primaryFor(context), size: 24),
      ),
      title: Text(
        title,
        style: TerminalTheme.textTheme(
          context,
        ).bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.attach_file,
                color: TerminalTheme.primaryFor(context),
                size: 20,
              ),
              const SizedBox(width: BauhausDesign.space2),
              Text(
                'Invoice Attachments',
                style: TerminalTheme.textTheme(context).titleMedium,
              ),
              const Spacer(),
              Text(
                '${_selectedPhotos.length}/${widget.maxPhotos}',
                style: TerminalTheme.textTheme(context).bodySmall,
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),

          // Photo grid
          if (_selectedPhotos.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: _selectedPhotos.length,
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).colorScheme.onSurface,
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        child: ThumbnailImage(
                          image: FileImage(_selectedPhotos[index]),
                          width: double.infinity,
                          height: double.infinity,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removePhoto(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: TerminalTheme.errorFor(context),
                          ),
                          child: Icon(
                            Icons.close,
                            color: Theme.of(context).colorScheme.onError,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

          if (_selectedPhotos.isNotEmpty)
            const SizedBox(height: BauhausDesign.space4),

          // Add photo button
          if (_selectedPhotos.length < widget.maxPhotos)
            GestureDetector(
              onTap: _isLoading ? null : _showPhotoSourceDialog,
              child: DottedBorder(
                options: RoundedRectDottedBorderOptions(
                  radius: const Radius.circular(8),
                  color: TerminalTheme.primaryFor(
                    context,
                  ).withValues(alpha: 0.3),
                  strokeWidth: 2,
                  dashPattern: const [8, 4],
                ),
                child: Container(
                  height: 80,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: TerminalTheme.primaryFor(
                      context,
                    ).withValues(alpha: 0.05),
                  ),
                  child: _isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: TerminalTheme.primaryFor(context),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              color: TerminalTheme.primaryFor(context),
                              size: 32,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add Photo',
                              style: TerminalTheme.textTheme(context).bodyMedium
                                  ?.copyWith(
                                    color: TerminalTheme.primaryFor(context),
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                ),
              ),
            ),

          const SizedBox(height: BauhausDesign.space4),

          // Description field
          BauhausTextField(
            controller: _descriptionController,
            label: 'Photo Description (Optional)',
            hintText: 'Describe the attached photos...',
            prefixIcon: Icon(
              Icons.description_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            maxLines: 2,
            onChanged: widget.onDescriptionChanged,
          ),
        ],
      ),
    );
  }
}
