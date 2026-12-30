import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/viewmodels/update_invoice_email_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/popup_client_details.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dark Kinetic Terminal form for configuring outbound invoice email
/// credentials (sender email + app password) for an Organisation.
class AddUpdateInvoicingEmailView extends ConsumerStatefulWidget {
  final String email;
  final String appPassword;
  final String organizationName;
  const AddUpdateInvoicingEmailView(
    this.email,
    this.appPassword,
    this.organizationName, {
    super.key,
  });

  @override
  ConsumerState<AddUpdateInvoicingEmailView> createState() =>
      _AddUpdateInvoicingEmailViewState();
}

class _AddUpdateInvoicingEmailViewState
    extends ConsumerState<AddUpdateInvoicingEmailView> {
  late final ApiMethod apiMethod;
  final _formKey = GlobalKey<FormState>(
    debugLabel: 'add_update_invoice_email_form_key',
  );
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final UpdateInvoiceEmailViewModel _addUpdateInvoicingEmailViewController =
      UpdateInvoiceEmailViewModel();
  final _invoicingBusinessEmailController = TextEditingController();
  final _invoicingBusinessEmailPasswordController = TextEditingController();
  final ValueNotifier<bool> _passwordVisibilityNotifier = ValueNotifier<bool>(
    true,
  );
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(app_providers.apiMethodProvider);
  }

  @override
  void dispose() {
    _invoicingBusinessEmailController.dispose();
    _invoicingBusinessEmailPasswordController.dispose();
    _passwordVisibilityNotifier.dispose();
    super.dispose();
  }

  ThemeData _fieldTheme(BuildContext context, TerminalThemeContext t) {
    final base = Theme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1.0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        bodyMedium: t.mono(size: 13, weight: FontWeight.w600, color: t.text),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: t.bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        hintStyle: t.mono(size: 12, weight: FontWeight.w500, color: t.muted),
        errorStyle: t.mono(size: 10.5, weight: FontWeight.w600, color: t.error),
        prefixIconColor: t.muted,
        suffixIconColor: t.muted,
        border: outline(t.line),
        enabledBorder: outline(t.line),
        focusedBorder: outline(t.lime, 1.5),
        errorBorder: outline(t.error, 1.5),
        focusedErrorBorder: outline(t.error, 1.5),
      ),
    );
  }

  Widget _buildSectionPanel(
    TerminalThemeContext t, {
    required String code,
    required String title,
    required String tag,
    required List<Widget> children,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$code // $title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                tag,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final isUpdate = widget.appPassword == 'found';
    final emailValid = _isValidEmail(_invoicingBusinessEmailController.text);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: isUpdate ? 'UPDATE INVOICE EMAIL' : 'INVOICE EMAIL SETUP',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Text(
                'SMTP_CFG',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Theme(
          data: _fieldTheme(context, t),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerminalPanel(
                  color: t.panel,
                  borderColor: t.line,
                  borderWidth: 1,
                  stripeColor: t.cobalt,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: t.cobalt, width: 1),
                            ),
                            child: Text(
                              'AUTOMATED DISPATCH',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w800,
                                color: t.cobalt,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'NDIS_BILLING',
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
                      Text(
                        widget.organizationName.trim().isNotEmpty
                            ? widget.organizationName.trim()
                            : 'ORGANISATION',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Configure outbound email credentials for automated NDIS invoice dispatch to participants, nominees, and registered plan managers.',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildSectionPanel(
                  t,
                  code: '01',
                  title: 'SENDER ADDRESS',
                  tag: 'REQUIRED',
                  children: [
                    BauhausTextField(
                      label: 'SENDER EMAIL ADDRESS',
                      hintText: 'billing@organisation.com.au',
                      controller: _invoicingBusinessEmailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(Icons.mail_outline, size: 18),
                      suffixIcon: emailValid
                          ? Icon(
                              Icons.verified_outlined,
                              size: 18,
                              color: t.lime,
                            )
                          : null,
                      onChanged: (_) => setState(() {}),
                      validator: (value) {
                        final email = (value ?? '').trim();
                        if (email.isEmpty) return 'Please enter email';
                        if (!_isValidEmail(email)) {
                          return 'Please enter valid email';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildSectionPanel(
                  t,
                  code: '02',
                  title: 'APP PASSWORD',
                  tag: 'AUTH_TLS',
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: _passwordVisibilityNotifier,
                      builder: (context, isHidden, child) {
                        return BauhausTextField(
                          label: 'APP PASSWORD',
                          hintText: 'Enter your app-specific password',
                          controller: _invoicingBusinessEmailPasswordController,
                          obscureText: isHidden,
                          textInputAction: TextInputAction.done,
                          prefixIcon: const Icon(Icons.lock_outline, size: 18),
                          suffixIcon: IconButton(
                            tooltip: isHidden
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              isHidden
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: t.muted,
                            ),
                            onPressed: () {
                              _passwordVisibilityNotifier.value = !isHidden;
                            },
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Please enter email app password';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            _addUpdateInvoicingEmailViewController.email =
                                value;
                          },
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: t.primaryContainer.withValues(
                      alpha: t.isLight ? 0.25 : 0.45,
                    ),
                    border: Border.all(color: t.lime, width: 1),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, size: 16, color: t.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Use an app-specific password for enhanced security. Generate one in your email provider\'s security settings.',
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.onPrimaryContainer,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: isUpdate ? 'Update Email Details' : 'Save Config',
          uppercase: false,
          isLoading: _submitting,
          height: 48,
          onPressed: _submitting ? null : _submitForm,
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    Map<String, dynamic> result;
    try {
      result = await _addInvoicingEmailDetails(widget.email);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
    if (!mounted) return;

    final isSuccess = result['success'] == true;
    final detailsMessage = (result['message'] ?? '').toString().trim();

    if (isSuccess) {
      final ctx = _scaffoldKey.currentContext!;
      Navigator.of(ctx, rootNavigator: true).pop();
      popUpClientDetails(
        ctx,
        'Success',
        'Invoicing email',
        detailMessage: detailsMessage.isNotEmpty
            ? detailsMessage
            : 'Invoicing email details added successfully',
      );
      return;
    }

    popUpClientDetails(
      _scaffoldKey.currentContext!,
      'Error',
      'Invoicing email',
      detailMessage: detailsMessage.isNotEmpty
          ? detailsMessage
          : 'Failed to add invoicing email details',
    );
  }

  bool _isValidEmail(String input) {
    final email = input.trim();
    if (email.isEmpty) return false;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  Future<Map<String, dynamic>> _addInvoicingEmailDetails(String email) async {
    final ins = await apiMethod.addUpdateInvoicingEmailDetail(
      email,
      widget.organizationName,
      _invoicingBusinessEmailController.text,
      _invoicingBusinessEmailPasswordController.text,
    );
    if (kDebugMode) {
      debugPrint('Response: $ins');
    }

    final backendMessage = (ins['message'] ?? '').toString().trim();
    final lowerMessage = backendMessage.toLowerCase();
    final alreadyExists = lowerMessage.contains('already');
    final unauthorized =
        lowerMessage.contains('unauthorized') || lowerMessage.contains('401');

    if (ins['success'] == true) {
      if (kDebugMode) {
        debugPrint('Details added Successful');
      }
      return {
        'success': true,
        'message': backendMessage.isNotEmpty
            ? backendMessage
            : 'Invoicing email details added successfully',
      };
    }

    if (alreadyExists) {
      return {
        'success': false,
        'message': 'Data already added for invoicing email',
      };
    }

    if (unauthorized) {
      return {
        'success': false,
        'message': 'Session expired or unauthorized. Please login again.',
      };
    }

    if (kDebugMode) {
      debugPrint('Details added Failed');
    }
    return {
      'success': false,
      'message': backendMessage.isNotEmpty
          ? backendMessage
          : 'Failed to add invoicing email details',
    };
  }
}
