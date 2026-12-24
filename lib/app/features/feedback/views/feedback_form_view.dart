import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/services/crashlytics/crashlytics_service.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/feedback/models/user_feedback.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:carenest/config/environment.dart';
import 'dart:io';

/// In-app feedback form for users to submit issues.
/// Attaches device context and sends to Crashlytics.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _FeedbackFormViewBody extends StatefulWidget {
  final String? userEmail;
  final String? initialTitle;
  final String? initialDescription;

  const _FeedbackFormViewBody({
    this.userEmail,
    this.initialTitle,
    this.initialDescription,
  });

  @override
  State<_FeedbackFormViewBody> createState() => _FeedbackFormViewState();
}

class _FeedbackFormViewState extends State<_FeedbackFormViewBody> {
  ColorScheme get _colorScheme => Theme.of(context).colorScheme;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialTitle ?? '';
    _descriptionController.text = widget.initialDescription ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    final packageInfo = await PackageInfo.fromPlatform();
    final info = <String, String>{
      'appVersion': packageInfo.version,
      'buildNumber': packageInfo.buildNumber,
    };

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      info['platform'] = 'Android';
      info['device'] = '${android.manufacturer} ${android.model}';
      info['osVersion'] = 'Android ${android.version.release}';
    } else if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      info['platform'] = 'iOS';
      info['device'] = ios.utsname.machine;
      info['osVersion'] = '${ios.systemName} ${ios.systemVersion}';
    }

    return info;
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final deviceInfo = await _getDeviceInfo();
      final crashlytics = CrashlyticsService.instance;

      // Log the user feedback as a custom log
      crashlytics.log('=== USER FEEDBACK SUBMITTED ===');
      crashlytics.log('Title: ${_titleController.text}');
      crashlytics.log('Description: ${_descriptionController.text}');
      crashlytics.log('User: ${widget.userEmail ?? 'Unknown'}');

      // Add device context
      for (final entry in deviceInfo.entries) {
        await crashlytics.setCustomKey('feedback_${entry.key}', entry.value);
      }
      await crashlytics.setCustomKey('feedback_title', _titleController.text);
      await crashlytics.setCustomKey(
        'feedback_timestamp',
        DateTime.now().toIso8601String(),
      );

      // Record as non-fatal error so it appears in Crashlytics dashboard
      await crashlytics.recordError(
        UserFeedback('User Feedback: ${_titleController.text}'),
        StackTrace.current,
        reason: _descriptionController.text,
        fatal: false,
      );

      setState(() {
        _isSubmitting = false;
        _submitted = true;
      });
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)?.feedbackError ??
                  'Failed to submit feedback. Please try again.',
            ),
            backgroundColor: TerminalTheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: _colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n?.feedbackTitle ?? 'Submit Feedback',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _submitted ? _buildSuccessState(l10n) : _buildForm(l10n),
    );
  }

  Widget _buildSuccessState(AppLocalizations? l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              decoration: BoxDecoration(
                color: TerminalTheme.success.withValues(alpha: 0.1),
                border: Border.all(color: TerminalTheme.success, width: 2),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 64,
                color: TerminalTheme.success,
              ),
            ),
            const SizedBox(height: BauhausDesign.space5),
            Text(
              l10n?.feedbackSuccess ?? 'Thank you for your feedback!',
              style: TerminalTheme.textTheme(context).headlineSmall
                  ?.copyWith(
                    color: _colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BauhausDesign.space3),
            Text(
              l10n?.feedbackSuccessMessage ??
                  'Your feedback helps us improve CareNest.',
              style: TerminalTheme.textTheme(
                context,
              ).bodyLarge?.copyWith(color: _colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BauhausDesign.space6),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _colorScheme.primary,
                  foregroundColor: _colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                    side: BorderSide(color: _colorScheme.outline, width: 2),
                  ),
                ),
                child: Text(
                  l10n?.closeButton ?? 'Close',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(AppLocalizations? l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space5),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.feedbackSubtitle ??
                  'Describe the issue or share your suggestions',
              style: TerminalTheme.textTheme(
                context,
              ).bodyLarge?.copyWith(color: _colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: BauhausDesign.space5),

            // Title Field
            Text(
              l10n?.feedbackTitleLabel ?? 'Issue Title',
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: _colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: BauhausDesign.space2),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText:
                    l10n?.feedbackTitleHint ?? 'Brief summary of the issue',
                filled: true,
                fillColor: _colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(color: _colorScheme.outline, width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(color: _colorScheme.outline, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(
                    color: TerminalTheme.primary,
                    width: 2,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n?.feedbackTitleRequired ?? 'Please enter a title';
                }
                return null;
              },
            ),
            const SizedBox(height: BauhausDesign.space5),

            // Description Field
            Text(
              l10n?.feedbackDescriptionLabel ?? 'Description',
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: _colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: BauhausDesign.space2),
            TextFormField(
              controller: _descriptionController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText:
                    l10n?.feedbackDescriptionHint ??
                    'What happened? What did you expect to happen?',
                filled: true,
                fillColor: _colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(color: _colorScheme.outline, width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(color: _colorScheme.outline, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  borderSide: BorderSide(
                    color: TerminalTheme.primary,
                    width: 2,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n?.feedbackDescriptionRequired ??
                      'Please describe the issue';
                }
                return null;
              },
            ),
            const SizedBox(height: BauhausDesign.space4),

            // Info note
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space3),
              decoration: BoxDecoration(
                color: TerminalTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                border: Border.all(color: TerminalTheme.accent),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: TerminalTheme.accent,
                    size: 20,
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  Expanded(
                    child: Text(
                      l10n?.feedbackInfoNote ??
                          'Device info will be included to help us debug.',
                      style: TerminalTheme.textTheme(
                        context,
                      ).bodySmall?.copyWith(color: TerminalTheme.accent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BauhausDesign.space6),

            // TEST CRASH BUTTON (DEVELOPMENT FLAVOR ONLY)
            if (AppConfig.appFlavor == Flavor.development) ...[
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () =>
                      CrashlyticsService.instance.forceCrashForTesting(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _colorScheme.error,
                    foregroundColor: _colorScheme.onError,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusMd,
                      ),
                    ),
                  ),
                  child: const Text(
                    'FORCE TEST CRASH (DEV)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
            ],

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _colorScheme.primary,
                  foregroundColor: _colorScheme.onPrimary,
                  disabledBackgroundColor: _colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                    side: BorderSide(color: _colorScheme.outline, width: 2),
                  ),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _colorScheme.onPrimary,
                          ),
                        ),
                      )
                    : Text(
                        l10n?.feedbackSubmit ?? 'Submit Feedback',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [FeedbackFormView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class FeedbackFormView extends StatelessWidget {
  final String? userEmail;
  final String? initialTitle;
  final String? initialDescription;

  const FeedbackFormView({super.key, this.userEmail, this.initialTitle, this.initialDescription});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _FeedbackFormViewBody(userEmail: userEmail, initialTitle: initialTitle, initialDescription: initialDescription),
    );
  }
}
