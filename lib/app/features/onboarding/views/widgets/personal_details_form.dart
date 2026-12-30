import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import '../../../../shared/widgets/bauhaus_widgets.dart';
import '../../../../shared/widgets/terminal_kit.dart';
import '../../providers/onboarding_providers.dart';

class PersonalDetailsForm extends ConsumerStatefulWidget {
  final String initialStatus;
  final VoidCallback onComplete;
  final bool showInlineActions;
  final Listenable? submitTrigger;

  const PersonalDetailsForm({
    super.key,
    required this.initialStatus,
    required this.onComplete,
    this.showInlineActions = true,
    this.submitTrigger,
  });

  @override
  ConsumerState<PersonalDetailsForm> createState() =>
      _PersonalDetailsFormState();
}

class _PersonalDetailsFormState extends ConsumerState<PersonalDetailsForm> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.submitTrigger?.addListener(_onExternalSubmit);
  }

  @override
  void didUpdateWidget(covariant PersonalDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submitTrigger != widget.submitTrigger) {
      oldWidget.submitTrigger?.removeListener(_onExternalSubmit);
      widget.submitTrigger?.addListener(_onExternalSubmit);
    }
  }

  @override
  void dispose() {
    widget.submitTrigger?.removeListener(_onExternalSubmit);
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  void _onExternalSubmit() {
    if (!mounted || ref.read(onboardingViewModelProvider).isLoading) return;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingViewModelProvider).isLoading;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1.5,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPanelHeader(
                  title: '01 // RESIDENCE & ROSTERING',
                  badgeLabel: 'REQUIRED',
                  badgeColor: t.lime,
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: BauhausTextField(
                    controller: _addressController,
                    label: 'HOME ADDRESS',
                    hintText: 'Enter Home Address',
                    maxLines: 2,
                    textInputAction: TextInputAction.next,
                    prefixIcon: const Icon(Icons.home_outlined, size: 18),
                    validator: (value) =>
                        value?.trim().isEmpty ?? true ? 'Required' : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1.5,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPanelHeader(
                  title: '02 // EMERGENCY CONTACT',
                  badgeLabel: 'OPTIONAL',
                  badgeColor: t.cobalt,
                  filledBadge: true,
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BauhausTextField(
                        controller: _emergencyNameController,
                        label: 'CONTACT NAME',
                        hintText: 'Enter Contact Name',
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(Icons.person_outline, size: 18),
                      ),
                      const SizedBox(height: 14),
                      BauhausTextField(
                        controller: _emergencyPhoneController,
                        label: 'CONTACT PHONE',
                        hintText: 'Enter Contact Phone',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const TerminalNoticeBanner(
            isError: false,
            label: 'INFO',
            message:
                'Your address is used for shift proximity and NDIS compliance records. Emergency contact details stay private to your organisation.',
          ),
          if (widget.showInlineActions) ...[
            const SizedBox(height: 18),
            TerminalActionButton(
              label: 'Save & Continue',
              icon: Icons.arrow_forward,
              isLoading: isLoading,
              onPressed: isLoading ? null : _submit,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPanelHeader({
    required String title,
    required String badgeLabel,
    required Color badgeColor,
    bool filledBadge = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 11,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: badgeLabel,
            color: badgeColor,
            filled: filledBadge,
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      await ref.read(onboardingViewModelProvider.notifier).updateStep(
        'personalDetails',
        {
          'address': _addressController.text.trim(),
          'emergencyContact': {
            'name': _emergencyNameController.text.trim(),
            'phone': _emergencyPhoneController.text.trim(),
          },
          'currentStep': 2,
        },
      );
      if (mounted) {
        widget.onComplete();
      }
    }
  }
}
