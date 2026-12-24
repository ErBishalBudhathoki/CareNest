import 'package:carenest/app/features/invoice/viewmodels/update_invoice_email_viewmodel.dart';
import 'package:carenest/app/shared/widgets/popup_client_details.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/backend/api_method.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
  //final _invoicingBusinessNameController = TextEditingController();
  final _invoicingBusinessEmailController = TextEditingController();
  final _invoicingBusinessEmailPasswordController = TextEditingController();

  // Separate notifier for password visibility
  final ValueNotifier<bool> _passwordVisibilityNotifier = ValueNotifier<bool>(
    true,
  ); // Default to hidden
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(app_providers.apiMethodProvider);
  }

  @override
  void dispose() {
    //_invoicingBusinessNameController.dispose();
    _invoicingBusinessEmailController.dispose();
    _invoicingBusinessEmailPasswordController.dispose();
    _passwordVisibilityNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //final size = MediaQuery.of(context).size;
    //final theme = Theme.of(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.appPassword == 'found'
              ? 'Update Invoicing Email Details'
              : 'Add Invoicing Email Details',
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
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Organization Header Card
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: _panelDecoration(),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(BauhausDesign.space3),
                      decoration: BoxDecoration(
                        color: TerminalTheme.primary,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.onSurface,
                          width: 2,
                        ),
                        boxShadow: const [BauhausDesign.shadowHardSm],
                      ),
                      child: Image.asset(
                        'assets/icons/3D Icons/business.png',
                        width: 32,
                        height: 32,
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Organization',
                            style: TerminalTheme.textTheme(context)
                                .labelMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: BauhausDesign.space1),
                          Text(
                            widget.organizationName,
                            style: TerminalTheme.textTheme(context)
                                .headlineMedium
                                ?.copyWith(color: TerminalTheme.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space6),

              // Form Section Header
              Text(
                'Email Configuration',
                style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: TerminalTheme.primary,
                ),
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                'Configure your email settings for invoice delivery',
                style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              // Email Field
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: _panelDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Email Address'),
                    const SizedBox(height: BauhausDesign.space1),
                    TextFormField(
                      controller: _invoicingBusinessEmailController,
                      keyboardType: TextInputType.emailAddress,
                      style: TerminalTheme.textTheme(context).bodyMedium,
                      decoration: _squareInputDecoration(
                        hintText: 'Enter your email address',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Image.asset(
                            'assets/icons/3D Icons/3dicons-mail-dynamic-color.png',
                            width: 20,
                            height: 20,
                          ),
                        ),
                        suffixIcon:
                            _isValidEmail(
                              _invoicingBusinessEmailController.text,
                            )
                            ? Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Image.asset(
                                  'assets/icons/3D Icons/3dicons-shield-dynamic-color.png',
                                  width: 20,
                                  height: 20,
                                ),
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (value) {
                        final email = (value ?? '').trim();
                        if (email.isEmpty) {
                          return 'Please enter email';
                        }
                        if (!_isValidEmail(email)) {
                          return 'Please enter valid email';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              // Password Field
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: _panelDecoration(),
                child: ValueListenableBuilder<bool>(
                  valueListenable: _passwordVisibilityNotifier,
                  builder: (context, isHidden, child) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('App Password'),
                        const SizedBox(height: BauhausDesign.space1),
                        TextFormField(
                          controller: _invoicingBusinessEmailPasswordController,
                          obscureText: isHidden,
                          style: TerminalTheme.textTheme(context).bodyMedium,
                          decoration: _squareInputDecoration(
                            hintText: 'Enter your app password',
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Image.asset(
                                'assets/icons/3D Icons/3dicons-lock-dynamic-color.png',
                                width: 20,
                                height: 20,
                              ),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                isHidden
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () {
                                _passwordVisibilityNotifier.value = !isHidden;
                              },
                            ),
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
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),

              // Help Text
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: BoxDecoration(
                  color: TerminalTheme.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.zero,
                  border: Border.all(color: TerminalTheme.info, width: 2),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/icons/3D Icons/3dicons-flash-dynamic-color.png',
                      width: 32,
                      height: 32,
                    ),
                    const SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Text(
                        'Use an app-specific password for enhanced security. You can generate one in your email provider\'s security settings.',
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: TerminalTheme.info,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space6),
              // Submit Button
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _submitting ? null : _submitForm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BauhausDesign.space6,
                        vertical: BauhausDesign.space3,
                      ),
                      decoration: BoxDecoration(
                        color: TerminalTheme.primary,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.onSurface,
                          width: 2,
                        ),
                        boxShadow: const [BauhausDesign.shadowHardSm],
                      ),
                      child: _submitting
                          ? Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Theme.of(context).colorScheme.onPrimary,
                                ),
                              ),
                            )
                          : Text(
                              widget.appPassword == 'found'
                                  ? 'Update Email Details'
                                  : 'Add Email Details',
                              textAlign: TextAlign.center,
                              style: TerminalTheme.textTheme(context)
                                  .labelLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _squareInputDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.onSurface,
        width: 2,
      ),
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space4,
        vertical: BauhausDesign.space3,
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: TerminalTheme.primary, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: TerminalTheme.error, width: 2),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: TerminalTheme.error, width: 2),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.zero,
      border: Border.fromBorderSide(
        BorderSide(color: Theme.of(context).colorScheme.onSurface, width: 2),
      ),
      boxShadow: [BauhausDesign.shadowHardSm],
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
      final context = _scaffoldKey.currentContext!;
      Navigator.of(context, rootNavigator: true).pop();
      popUpClientDetails(
        context,
        'Success',
        'Invoicing email',
        detailMessage: detailsMessage.isNotEmpty
            ? detailsMessage
            : 'Invoicing email details added successfully',
      );
      return;
    }

    // Keep the form open on failure so the user can correct and retry.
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
    var ins = await apiMethod.addUpdateInvoicingEmailDetail(
      email,
      widget.organizationName,
      _invoicingBusinessEmailController.text,
      _invoicingBusinessEmailPasswordController.text,
    );
    if (kDebugMode) {
      debugPrint("Response: $ins");
    }

    final backendMessage = (ins['message'] ?? '').toString().trim();
    final lowerMessage = backendMessage.toLowerCase();
    final alreadyExists = lowerMessage.contains('already');
    final unauthorized =
        lowerMessage.contains('unauthorized') || lowerMessage.contains('401');

    if (ins['success'] == true) {
      if (kDebugMode) {
        debugPrint("Details added Successful ");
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
      debugPrint("Details added Failed");
    }
    return {
      'success': false,
      'message': backendMessage.isNotEmpty
          ? backendMessage
          : 'Failed to add invoicing email details',
    };
  }
}
