import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/business/viewmodels/add_business_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dark Kinetic Terminal form for registering a plan-management [Business]
/// under the current Organisation.
class AddBusinessDetails extends ConsumerStatefulWidget {
  const AddBusinessDetails({super.key});

  @override
  ConsumerState<AddBusinessDetails> createState() => _AddBusinessDetailsState();
}

class _AddBusinessDetailsState extends ConsumerState<AddBusinessDetails> {
  final _formKey = GlobalKey<FormState>(debugLabel: 'add_business_form_key');
  final _businessNameController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _businessAddressController = TextEditingController();
  final _businessCityController = TextEditingController();
  final _businessStateController = TextEditingController();
  final _businessZipController = TextEditingController();

  bool _isProcessingDialogVisible = false;

  bool _isCompactLayout(BuildContext context) =>
      MediaQuery.of(context).size.width < 360;

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessEmailController.dispose();
    _businessPhoneController.dispose();
    _businessAddressController.dispose();
    _businessCityController.dispose();
    _businessStateController.dispose();
    _businessZipController.dispose();
    super.dispose();
  }

  void _dismissProcessingDialogIfVisible() {
    if (!mounted || !_isProcessingDialogVisible) return;
    Navigator.of(context, rootNavigator: true).maybePop();
    _isProcessingDialogVisible = false;
  }

  void _handleStatusChange(
    BuildContext context,
    AddBusinessStatus status,
    AddBusinessViewModel viewModel,
  ) {
    if (!mounted) return;

    switch (status) {
      case AddBusinessStatus.processing:
        if (!_isProcessingDialogVisible) {
          _showProcessingDialog(context);
        }
        break;
      case AddBusinessStatus.success:
        _dismissProcessingDialogIfVisible();
        _handleSuccess(context, viewModel);
        break;
      case AddBusinessStatus.error:
        _dismissProcessingDialogIfVisible();
        _handleError(context, viewModel);
        break;
      case AddBusinessStatus.idle:
        break;
    }
  }

  void _showProcessingDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    _isProcessingDialogVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.sync,
        title: Text(l10n.addBusinessTitle.toUpperCase()),
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: t.lime),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.addingBusinessMessage,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      _isProcessingDialogVisible = false;
    });
  }

  void _handleSuccess(BuildContext context, AddBusinessViewModel viewModel) {
    if (!mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.check_box_outlined,
        title: Text(l10n.success.toUpperCase()),
        content: Text(
          l10n.businessAddedSuccess,
          style: t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
            height: 1.4,
          ),
        ),
        actions: [
          BauhausActionButton(
            text: l10n.ok.toUpperCase(),
            variant: BauhausActionVariant.primary,
            semanticsLabel: 'Success OK Dialog',
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref
                  .read(businessStatsProvider.notifier)
                  .loadBusinessStats(ref.read(organizationIdProvider));
              if (mounted && Navigator.canPop(context)) {
                Navigator.of(context).pop(true);
              }
            },
          ),
        ],
      ),
    );
    viewModel.resetStatus();
  }

  void _handleError(BuildContext context, AddBusinessViewModel viewModel) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final errorMessage = viewModel.errorMessage ?? l10n.businessAddFailed;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(t.error),
          ),
        ),
        backgroundColor: t.error,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
    viewModel.resetStatus();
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
        border: outline(t.line),
        enabledBorder: outline(t.line),
        focusedBorder: outline(t.lime, 1.5),
        errorBorder: outline(t.error, 1.5),
        focusedErrorBorder: outline(t.error, 1.5),
      ),
    );
  }

  Widget _buildAppBarTag(TerminalThemeContext t, String text) {
    final fg = t.onPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Center(
        heightFactor: 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(border: Border.all(color: fg, width: 1.5)),
          child: Text(
            text.toUpperCase(),
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntityBanner(TerminalThemeContext t, AppLocalizations l10n) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: t.cobalt,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline, size: 18, color: t.cobalt),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ENTITY LINKAGE',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.cobalt,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.addBusinessDesc.isNotEmpty
                      ? l10n.addBusinessDesc
                      : 'A Business links to NDIS clients as their plan-management entity under the Organisation.',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedPanel(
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
                  '$code // ${title.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                tag.toUpperCase(),
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.lime,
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
    ref.watch(addBusinessViewModelProvider);
    final viewModel = ref.read(addBusinessViewModelProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final isCompact = _isCompactLayout(context);
    final fieldTheme = _fieldTheme(context, t);

    return ValueListenableBuilder<AddBusinessStatus>(
      valueListenable: viewModel.addBusinessStatus,
      builder: (context, status, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleStatusChange(context, status, viewModel);
        });

        final isSubmitting = status == AddBusinessStatus.processing;
        return Scaffold(
          backgroundColor: t.bg,
          appBar: TerminalAppBar(
            title: l10n.addBusinessTitle,
            centerTitle: false,
            onBack: () => Navigator.of(context).pop(),
            actions: [_buildAppBarTag(t, 'ORG // PM')],
          ),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Form(
              key: _formKey,
              child: Theme(
                data: fieldTheme,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildEntityBanner(t, l10n),
                      const SizedBox(height: 14),
                      _buildNumberedPanel(
                        t,
                        code: '01',
                        title: l10n.businessInformation,
                        tag: 'REQ',
                        children: [
                          BauhausTextField(
                            label: l10n.businessName.toUpperCase(),
                            hintText: l10n.businessName,
                            controller: _businessNameController,
                            textInputAction: TextInputAction.next,
                            prefixIcon: const Icon(
                              Icons.business_outlined,
                              size: 18,
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return l10n.businessNameRequired;
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildNumberedPanel(
                        t,
                        code: '02',
                        title: 'CONTACT & BILLING EMAIL',
                        tag: 'REQ',
                        children: [
                          BauhausTextField(
                            label: l10n.businessEmail.toUpperCase(),
                            hintText: l10n.businessEmail,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            controller: _businessEmailController,
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              size: 18,
                            ),
                            validator: (value) {
                              final email = (value ?? '').trim();
                              if (email.isEmpty) {
                                return l10n.businessEmailRequired;
                              }
                              if (!RegExp(
                                r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$',
                              ).hasMatch(email)) {
                                return l10n.emailInvalid;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          BauhausTextField(
                            label: l10n.businessPhone.toUpperCase(),
                            hintText: l10n.businessPhone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            controller: _businessPhoneController,
                            prefixIcon: const Icon(
                              Icons.phone_outlined,
                              size: 18,
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return l10n.businessPhoneRequired;
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildNumberedPanel(
                        t,
                        code: '03',
                        title: l10n.addressInformation,
                        tag: 'REQ',
                        children: [
                          BauhausTextField(
                            label: l10n.addressLine1.toUpperCase(),
                            hintText: l10n.businessAddress,
                            textInputAction: TextInputAction.next,
                            controller: _businessAddressController,
                            prefixIcon: const Icon(
                              Icons.home_outlined,
                              size: 18,
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return l10n.businessAddressRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          BauhausTextField(
                            label: l10n.city.toUpperCase(),
                            hintText: l10n.city,
                            textInputAction: TextInputAction.next,
                            controller: _businessCityController,
                            prefixIcon: const Icon(
                              Icons.location_city_outlined,
                              size: 18,
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return l10n.cityRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          if (isCompact) ...[
                            BauhausTextField(
                              label: l10n.state.toUpperCase(),
                              hintText: l10n.state,
                              textInputAction: TextInputAction.next,
                              controller: _businessStateController,
                              validator: (value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return l10n.stateRequired;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            BauhausTextField(
                              label: l10n.postcodeLabel.toUpperCase(),
                              hintText: l10n.zipCodeHint,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              controller: _businessZipController,
                              validator: (value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return l10n.zipCodeRequired;
                                }
                                return null;
                              },
                            ),
                          ] else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: BauhausTextField(
                                    label: l10n.state.toUpperCase(),
                                    hintText: l10n.state,
                                    textInputAction: TextInputAction.next,
                                    controller: _businessStateController,
                                    validator: (value) {
                                      if ((value ?? '').trim().isEmpty) {
                                        return l10n.stateRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: BauhausTextField(
                                    label: l10n.postcodeLabel.toUpperCase(),
                                    hintText: l10n.zipCodeHint,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    controller: _businessZipController,
                                    validator: (value) {
                                      if ((value ?? '').trim().isEmpty) {
                                        return l10n.zipCodeRequired;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: TerminalBottomActionBar(
            child: TerminalActionButton(
              label: '${l10n.addBusinessButton.toUpperCase()} →',
              isLoading: isSubmitting,
              height: 48,
              onPressed: isSubmitting
                  ? null
                  : () => _handleSubmit(context, viewModel, l10n),
            ),
          ),
        );
      },
    );
  }

  void _handleSubmit(
    BuildContext context,
    AddBusinessViewModel viewModel,
    AppLocalizations l10n,
  ) {
    if (_formKey.currentState!.validate()) {
      _showConfirmationDialog(context, viewModel, l10n);
    }
  }

  void _showConfirmationDialog(
    BuildContext context,
    AddBusinessViewModel viewModel,
    AppLocalizations l10n,
  ) {
    final t = TerminalTheme.forContext(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.business_outlined,
        title: Text(l10n.addBusinessTitle.toUpperCase()),
        content: Text(
          l10n.confirmAddBusiness,
          style: t.mono(
            size: 12,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.4,
          ),
        ),
        actions: [
          BauhausActionButton(
            text: l10n.cancelButton.toUpperCase(),
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          BauhausActionButton(
            text: l10n.addBusinessButton.toUpperCase(),
            variant: BauhausActionVariant.primary,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _submitBusinessData(viewModel);
            },
          ),
        ],
      ),
    );
  }

  void _submitBusinessData(AddBusinessViewModel viewModel) {
    final businessData = {
      'businessName': _businessNameController.text.trim(),
      'businessEmail': _businessEmailController.text.trim(),
      'businessPhone': _businessPhoneController.text.trim(),
      'businessAddress': _businessAddressController.text.trim(),
      'businessCity': _businessCityController.text.trim(),
      'businessState': _businessStateController.text.trim(),
      'businessZip': _businessZipController.text.trim(),
    };
    viewModel.addBusiness(businessData);
  }
}
