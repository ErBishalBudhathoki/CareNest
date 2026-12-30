import 'dart:io';

import 'package:carenest/app/features/feedback/models/user_feedback.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/services/crashlytics/crashlytics_service.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/config/environment.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// In-app feedback form for users to submit issues.
/// Attaches device context and sends to Crashlytics.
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
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)?.feedbackError ??
                  'Failed to submit feedback. Please try again.',
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
          ),
        );
      }
    }
  }

  OutlineInputBorder _inputBorder(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n?.feedbackTitle ?? 'Submit Feedback',
        subtitle: 'NDIS // V2.4',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: _submitted ? _buildSuccessState(t, l10n) : _buildForm(t, l10n),
    );
  }

  Widget _buildSuccessState(TerminalThemeContext t, AppLocalizations? l10n) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: TerminalPanel(
                borderColor: t.lime,
                borderWidth: 1.5,
                stripeColor: t.lime,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.lime.withValues(
                          alpha: t.isLight ? 0.14 : 0.16,
                        ),
                        border: Border.all(color: t.lime, width: 2),
                      ),
                      child: Icon(Icons.check_rounded, size: 42, color: t.lime),
                    ),
                    const SizedBox(height: 18),
                    TerminalStatusChip(
                      label: 'TRANSMITTED',
                      color: t.lime,
                      filled: true,
                      showLed: true,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n?.feedbackSuccess ?? 'Thank you for your feedback!',
                      style: t.display(
                        size: 18,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n?.feedbackSuccessMessage ??
                          'Your feedback helps us improve CareNest.',
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        TerminalBottomActionBar(
          child: TerminalActionButton(
            label: l10n?.closeButton ?? 'Close',
            icon: Icons.check,
            onPressed: () => Navigator.of(context).pop(),
            uppercase: false,
          ),
        ),
      ],
    );
  }

  Widget _buildForm(TerminalThemeContext t, AppLocalizations? l10n) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalContextBanner(
                    label: 'FEEDBACK // DIAGNOSTICS',
                    title: l10n?.feedbackTitle ?? 'Submit Feedback',
                    subtitle:
                        l10n?.feedbackSubtitle ??
                        'Describe the issue or share your suggestions',
                    accent: t.lime,
                  ),
                  const SizedBox(height: 14),

                  // 01 // Issue Title
                  TerminalPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '01 // ${(l10n?.feedbackTitleLabel ?? 'Issue Title').toUpperCase()}',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Text(
                              'REQUIRED',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _titleController,
                          style: t.mono(
                            size: 13,
                            weight: FontWeight.w600,
                            color: t.text,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                l10n?.feedbackTitleHint ??
                                'Brief summary of the issue',
                            filled: true,
                            fillColor: t.bg,
                            border: _inputBorder(t.line),
                            enabledBorder: _inputBorder(t.line),
                            focusedBorder: _inputBorder(t.lime, 2),
                            errorBorder: _inputBorder(t.error),
                            focusedErrorBorder: _inputBorder(t.error, 2),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n?.feedbackTitleRequired ??
                                  'Please enter a title';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 02 // Description
                  TerminalPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '02 // ${(l10n?.feedbackDescriptionLabel ?? 'Description').toUpperCase()}',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Text(
                              '${_descriptionController.text.length} CHARS',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 6,
                          onChanged: (_) => setState(() {}),
                          style: t.mono(
                            size: 13,
                            weight: FontWeight.w500,
                            color: t.text,
                            height: 1.45,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                l10n?.feedbackDescriptionHint ??
                                'What happened? What did you expect to happen?',
                            filled: true,
                            fillColor: t.bg,
                            border: _inputBorder(t.line),
                            enabledBorder: _inputBorder(t.line),
                            focusedBorder: _inputBorder(t.lime, 2),
                            errorBorder: _inputBorder(t.error),
                            focusedErrorBorder: _inputBorder(t.error, 2),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n?.feedbackDescriptionRequired ??
                                  'Please describe the issue';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Info note
                  TerminalPanel(
                    color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
                    borderColor: t.orange,
                    borderWidth: 1.5,
                    stripeColor: t.orange,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalStatusChip(
                          label: 'INFO',
                          color: t.orange,
                          filled: true,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n?.feedbackInfoNote ??
                                'Device info will be included to help us debug.',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w600,
                              color: t.text,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TEST CRASH BUTTON (DEVELOPMENT FLAVOR ONLY)
                  if (AppConfig.appFlavor == Flavor.development) ...[
                    const SizedBox(height: 16),
                    TerminalActionButton(
                      label: 'FORCE TEST CRASH (DEV)',
                      icon: Icons.bug_report_outlined,
                      background: t.error,
                      borderColor: t.error,
                      onPressed: () =>
                          CrashlyticsService.instance.forceCrashForTesting(),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
        TerminalBottomActionBar(
          child: TerminalActionButton(
            label: l10n?.feedbackSubmit ?? 'Submit Feedback',
            icon: Icons.arrow_forward,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submitFeedback,
            uppercase: false,
          ),
        ),
      ],
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the terminal theme above
/// [FeedbackFormView] so the screen and anything it opens (dialogs, sheets)
/// render in the terminal palette.
class FeedbackFormView extends StatelessWidget {
  final String? userEmail;
  final String? initialTitle;
  final String? initialDescription;

  const FeedbackFormView({
    super.key,
    this.userEmail,
    this.initialTitle,
    this.initialDescription,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _FeedbackFormViewBody(
        userEmail: userEmail,
        initialTitle: initialTitle,
        initialDescription: initialDescription,
      ),
    );
  }
}
