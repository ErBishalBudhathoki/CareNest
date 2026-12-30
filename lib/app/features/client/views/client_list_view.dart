import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    hide apiMethodProvider;
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/realtime_portal/views/family_management_view.dart';
import 'package:carenest/app/features/stakeholders/views/care_team_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/business_name_dropdown_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _ClientDeleteMode { cancel, soft, force }

enum _ClientListMode { active, history }

enum _ClientFilter { all, active, sil, pending }

/// Controllers for one editable NDIS category envelope in the plan dialog.
class _PlanCategoryDraft {
  final TextEditingController number;
  final TextEditingController name;
  final TextEditingController budget;

  _PlanCategoryDraft({String number = '', String name = '', String budget = ''})
    : number = TextEditingController(text: number),
      name = TextEditingController(text: name),
      budget = TextEditingController(text: budget);

  Map<String, dynamic> toJson() => {
    'categoryNumber': number.text.trim(),
    'name': name.text.trim(),
    'budget': double.tryParse(budget.text.trim()) ?? 0,
  };

  void dispose() {
    number.dispose();
    name.dispose();
    budget.dispose();
  }
}

const _fundingTypeLabels = <String, String>{
  'ndia_managed': 'NDIA Managed',
  'plan_managed': 'Plan Managed',
  'self_managed': 'Self Managed',
  'combination': 'Combination',
};

String _safeClientName(Patient client) {
  final first = client.clientFirstName?.trim() ?? '';
  final last = client.clientLastName?.trim() ?? '';
  final combined = '$first $last'.trim();
  if (combined.isNotEmpty && !combined.contains('@')) return combined;
  final fallback = client.clientName?.trim() ?? '';
  if (fallback.isNotEmpty && !fallback.contains('@')) return fallback;
  return 'Participant';
}

String _formatNdisNumber(String? raw) {
  final digits = (raw ?? '').replaceAll(RegExp(r'\s+'), '');
  if (digits.isEmpty) return '';
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && i % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

bool _isSilClient(Patient client) {
  final sil = client.sil;
  if (sil == null) return false;
  return (sil.propertyId?.trim().isNotEmpty ?? false) ||
      (sil.rosterOfCareId?.trim().isNotEmpty ?? false);
}

class ClientListView extends ConsumerStatefulWidget {
  const ClientListView({super.key});

  @override
  ConsumerState<ClientListView> createState() => _ClientListViewState();
}

class _ClientListViewState extends ConsumerState<ClientListView> {
  final Set<String> _activatingClientKeys = <String>{};
  final Set<String> _adminActivatingClientKeys = <String>{};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _ClientListMode _selectedListMode = _ClientListMode.active;
  _ClientFilter _selectedFilter = _ClientFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadClients();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClients({_ClientListMode? mode}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.init();

    final providerOrganizationId = ref.read(organizationIdProvider);
    final storedOrganizationId = prefs.getOrganizationId();
    final organizationId = (providerOrganizationId ?? storedOrganizationId)
        ?.trim();

    if (organizationId != null && organizationId.isNotEmpty) {
      final targetMode = mode ?? _selectedListMode;
      if (targetMode == _ClientListMode.history) {
        await ref
            .read(clientProvider.notifier)
            .fetchDeletedClientsByOrganization(organizationId);
      } else {
        await ref
            .read(clientProvider.notifier)
            .fetchClientsByOrganization(organizationId);
      }
    }
  }

  Future<void> _switchListMode(_ClientListMode mode) async {
    if (_selectedListMode == mode) return;
    setState(() {
      _selectedListMode = mode;
      if (mode == _ClientListMode.active) {
        _selectedFilter = _ClientFilter.all;
      }
    });
    await _loadClients(mode: mode);
  }

  Future<void> _selectActiveFilter(_ClientFilter filter) async {
    if (_selectedListMode == _ClientListMode.history) {
      setState(() {
        _selectedListMode = _ClientListMode.active;
        _selectedFilter = filter;
      });
      await _loadClients(mode: _ClientListMode.active);
      return;
    }
    setState(() => _selectedFilter = filter);
  }

  Future<Map<String, String>?> _getRequiredUserContext() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.init();

    final userEmail = await prefs.getUserEmailFromSharedPreferences();
    final organizationId = prefs.getOrganizationId();

    if (userEmail == null ||
        userEmail.isEmpty ||
        organizationId == null ||
        organizationId.isEmpty) {
      if (!mounted) return null;
      _showClientActionSnackBar(
        message: AppLocalizations.of(context)!.sessionDataMissing,
        isError: true,
      );
      return null;
    }

    return {'userEmail': userEmail, 'organizationId': organizationId};
  }

  void _disposeAfterDialog(List<VoidCallback> disposers) {
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      for (final dispose in disposers) {
        dispose();
      }
    });
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required IconData icon,
    required String confirmText,
    BauhausDialogTone tone = BauhausDialogTone.primary,
    Color? confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        final btnColor = confirmColor ?? t.lime;
        return BauhausDialog(
          tone: tone,
          icon: icon,
          title: Text(title.toUpperCase()),
          content: Text(
            message,
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: 'Cancel',
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            TerminalActionButton(
              label: confirmText,
              expand: false,
              height: 40,
              background: btnColor,
              foreground: terminalInkOn(btnColor),
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  Future<_ClientDeleteMode> _showDeleteClientModeDialog(Patient client) async {
    final name = _safeClientName(client);
    final result = await showDialog<_ClientDeleteMode>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.delete_forever_outlined,
          title: const Text('DELETE CLIENT'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose delete type for $name.',
                style: t.display(
                  size: 14,
                  weight: FontWeight.w700,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Delete (90 Days): hides participant and deactivates access for 90 days.\nForce Delete: permanently removes participant data.',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              TerminalActionButton(
                label: 'Delete (90 Days)',
                background: t.orange,
                foreground: terminalInkOn(t.orange),
                onPressed: () =>
                    Navigator.of(dialogContext).pop(_ClientDeleteMode.soft),
              ),
              const SizedBox(height: 8),
              TerminalActionButton(
                label: 'Force Delete',
                background: t.error,
                foreground: terminalInkOn(t.error),
                onPressed: () =>
                    Navigator.of(dialogContext).pop(_ClientDeleteMode.force),
              ),
            ],
          ),
          actions: [
            TerminalActionButton(
              label: 'Cancel',
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_ClientDeleteMode.cancel),
            ),
          ],
        );
      },
    );
    return result ?? _ClientDeleteMode.cancel;
  }

  Future<void> _showEditClientDialog(
    Patient client, {
    bool restoreAfterSave = false,
  }) async {
    if (client.id == null || client.id!.isEmpty) {
      _showClientActionSnackBar(
        message: restoreAfterSave
            ? 'Cannot update this deleted client because ID is missing.'
            : 'Cannot edit this client because ID is missing.',
        isError: true,
      );
      return;
    }

    final firstNameController = TextEditingController(
      text: client.clientFirstName ?? '',
    );
    final lastNameController = TextEditingController(
      text: client.clientLastName ?? '',
    );
    final phoneController = TextEditingController(
      text: client.clientPhone ?? '',
    );
    final addressController = TextEditingController(
      text: client.clientAddress ?? '',
    );
    final cityController = TextEditingController(text: client.clientCity ?? '');
    final stateController = TextEditingController(
      text: client.clientState ?? '',
    );
    final zipController = TextEditingController(text: client.clientZip ?? '');
    final ndisNumberController = TextEditingController(
      text: client.ndisNumber ?? '',
    );
    String selectedFundingType =
        _fundingTypeLabels.containsKey(client.fundingType)
        ? client.fundingType!
        : 'plan_managed';
    String selectedBusinessName = client.businessName?.trim() ?? '';
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    final l10n = AppLocalizations.of(context)!;
    final dialogTitle = restoreAfterSave
        ? l10n.updateRestoreClientTitle
        : l10n.editClient;
    final saveButtonText = restoreAfterSave
        ? l10n.updateRestoreClientAction
        : l10n.save;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final t = TerminalTheme.forContext(context);
            return BauhausDialog(
              maxWidth: 680,
              tone: restoreAfterSave
                  ? BauhausDialogTone.primary
                  : BauhausDialogTone.info,
              icon: restoreAfterSave
                  ? Icons.restore_from_trash_rounded
                  : Icons.edit_note_rounded,
              title: Text(dialogTitle.toUpperCase()),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BauhausTextField(
                            controller: firstNameController,
                            label: 'FIRST NAME',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BauhausTextField(
                            controller: lastNameController,
                            label: 'LAST NAME',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    BauhausTextField(
                      controller: phoneController,
                      label: 'PHONE',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 10),
                    BauhausTextField(
                      controller: addressController,
                      label: 'ADDRESS',
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: BauhausTextField(
                            controller: cityController,
                            label: 'CITY',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BauhausTextField(
                            controller: stateController,
                            label: 'STATE',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    BauhausTextField(
                      controller: zipController,
                      label: 'POSTCODE',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'PLAN MANAGEMENT BUSINESS',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    BusinessNameDropdown(
                      organizationId: ref.read(organizationIdProvider),
                      initialValue: selectedBusinessName.isEmpty
                          ? null
                          : selectedBusinessName,
                      onChanged: (selectedValue) {
                        selectedBusinessName =
                            selectedValue == 'Select Business Name'
                            ? ''
                            : selectedValue;
                      },
                    ),
                    const SizedBox(height: 12),
                    BauhausTextField(
                      controller: ndisNumberController,
                      label: 'NDIS NUMBER',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    BauhausDropdownField<String>(
                      label: 'FUNDING TYPE',
                      initialValue: selectedFundingType,
                      items: _fundingTypeLabels.entries
                          .map(
                            (entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDialogState(
                        () => selectedFundingType = v ?? 'plan_managed',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TerminalActionButton(
                  label: 'Cancel',
                  outlined: true,
                  expand: false,
                  height: 40,
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                ),
                TerminalActionButton(
                  label: saveButtonText,
                  expand: false,
                  height: 40,
                  isLoading: isSaving,
                  background: restoreAfterSave ? t.orange : t.lime,
                  foreground: terminalInkOn(
                    restoreAfterSave ? t.orange : t.lime,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          final userContext = await _getRequiredUserContext();
                          if (userContext == null) return;
                          if (!dialogContext.mounted) return;

                          setDialogState(() => isSaving = true);
                          try {
                            final notifier = ref.read(clientProvider.notifier);
                            final response = restoreAfterSave
                                ? await notifier.restoreClient(
                                    clientId: client.id!,
                                    clientFirstName: firstNameController.text
                                        .trim(),
                                    clientLastName: lastNameController.text
                                        .trim(),
                                    clientPhone: phoneController.text.trim(),
                                    clientAddress: addressController.text
                                        .trim(),
                                    clientCity: cityController.text.trim(),
                                    clientState: stateController.text.trim(),
                                    clientZip: zipController.text.trim(),
                                    businessName: selectedBusinessName.trim(),
                                    userEmail: userContext['userEmail']!,
                                    organizationId:
                                        userContext['organizationId']!,
                                  )
                                : await notifier.updateClient(
                                    clientId: client.id!,
                                    clientFirstName: firstNameController.text
                                        .trim(),
                                    clientLastName: lastNameController.text
                                        .trim(),
                                    clientPhone: phoneController.text.trim(),
                                    clientAddress: addressController.text
                                        .trim(),
                                    clientCity: cityController.text.trim(),
                                    clientState: stateController.text.trim(),
                                    clientZip: zipController.text.trim(),
                                    businessName: selectedBusinessName.trim(),
                                    userEmail: userContext['userEmail']!,
                                    organizationId:
                                        userContext['organizationId']!,
                                    ndisNumber: ndisNumberController.text
                                        .trim(),
                                    fundingType: selectedFundingType,
                                  );

                            if (!mounted || !context.mounted) return;
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            final message =
                                response['message']?.toString() ??
                                (restoreAfterSave
                                    ? l10n.clientRestoredSuccess
                                    : l10n.clientUpdatedSuccess);
                            _showClientActionSnackBar(
                              message: message,
                              isError: false,
                            );
                            if (restoreAfterSave) {
                              setState(
                                () =>
                                    _selectedListMode = _ClientListMode.active,
                              );
                              await _loadClients(mode: _ClientListMode.active);
                            } else {
                              await _loadClients();
                            }
                          } catch (e) {
                            if (!mounted || !context.mounted) return;
                            _showClientActionSnackBar(
                              message: restoreAfterSave
                                  ? l10n.clientRestoreFailed(e.toString())
                                  : l10n.clientUpdateFailed(e.toString()),
                              isError: true,
                            );
                          } finally {
                            if (mounted && dialogContext.mounted) {
                              setDialogState(() => isSaving = false);
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );

    _disposeAfterDialog([
      firstNameController.dispose,
      lastNameController.dispose,
      phoneController.dispose,
      addressController.dispose,
      cityController.dispose,
      stateController.dispose,
      zipController.dispose,
      ndisNumberController.dispose,
    ]);
  }

  Future<void> _showNdisPlanDialog(Patient client) async {
    final userContext = await _getRequiredUserContext();
    if (userContext == null || !mounted) return;

    final api = ref.read(apiMethodProvider);
    final organizationId = userContext['organizationId']!;
    final userEmail = userContext['userEmail']!;

    Map<String, dynamic> plan = {};
    try {
      final details = await api.getClientDetails(
        client.clientEmail,
        clientId: client.id,
        organizationId: organizationId,
      );
      final data = details?['data'];
      if (data is Map) {
        final candidate =
            data['plan'] ??
            (data['client'] is Map ? data['client']['plan'] : null);
        if (candidate is Map) plan = Map<String, dynamic>.from(candidate);
      }
    } catch (_) {
      // Missing plan is a valid starting state.
    }
    if (!mounted) return;

    final budgetController = TextEditingController(
      text: plan['totalBudget']?.toString() ?? '',
    );
    final documentUrlController = TextEditingController(
      text: plan['documentUrl']?.toString() ?? '',
    );
    final documentNameController = TextEditingController(
      text: plan['documentName']?.toString() ?? '',
    );
    final notesController = TextEditingController(
      text: plan['notes']?.toString() ?? '',
    );
    final categoryDrafts = <_PlanCategoryDraft>[];
    for (final raw in (plan['categories'] as List<dynamic>? ?? const [])) {
      if (raw is! Map) continue;
      categoryDrafts.add(
        _PlanCategoryDraft(
          number: raw['categoryNumber']?.toString() ?? '',
          name: raw['name']?.toString() ?? '',
          budget: raw['budget']?.toString() ?? '',
        ),
      );
    }
    DateTime? startDate = DateTime.tryParse(
      plan['startDate']?.toString() ?? '',
    );
    DateTime? endDate = DateTime.tryParse(plan['endDate']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    String? errorText;
    String? uploadWarning;
    PlatformFile? planFile;
    final participantName = _safeClientName(client);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final t = TerminalTheme.forContext(context);
            final l10n = AppLocalizations.of(dialogContext);

            Future<void> pickDate({required bool isStart}) async {
              final now = DateTime.now();
              final initial = (isStart ? startDate : endDate) ?? now;
              final picked = await showBauhausDatePicker(
                context: dialogContext,
                initialDate: initial,
                firstDate: DateTime(now.year - 5),
                lastDate: DateTime(now.year + 10),
              );
              if (picked == null) return;
              setDialogState(() {
                if (isStart) {
                  startDate = picked;
                } else {
                  endDate = picked;
                }
              });
            }

            return BauhausDialog(
              maxWidth: 640,
              tone: BauhausDialogTone.primary,
              icon: Icons.account_balance_wallet_outlined,
              title: Text(
                (l10n?.ndisPlanTitle(participantName) ?? 'NDIS PLAN')
                    .toUpperCase(),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n?.ndisPlanDescription ??
                          'The plan period and budget gate NDIA-managed invoices.',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: startDate == null
                                ? (l10n?.planStart ?? 'Plan Start')
                                : _formatShortDate(startDate),
                            icon: Icons.event_outlined,
                            outlined: true,
                            height: 40,
                            onPressed: () => pickDate(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalActionButton(
                            label: endDate == null
                                ? (l10n?.planEnd ?? 'Plan End')
                                : _formatShortDate(endDate),
                            icon: Icons.event_available_outlined,
                            outlined: true,
                            height: 40,
                            onPressed: () => pickDate(isStart: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    BauhausTextField(
                      controller: budgetController,
                      label: (l10n?.planBudget ?? 'TOTAL PLAN BUDGET (AUD)')
                          .toUpperCase(),
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final parsed = double.tryParse(value);
                        if (parsed == null || parsed < 0) {
                          return l10n?.planBudgetInvalid ??
                              'Enter a valid non-negative amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (l10n?.planCategoryBudgets ?? 'CATEGORY BUDGETS')
                                .toUpperCase(),
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        TerminalActionButton(
                          label: l10n?.planAddCategory ?? 'Add',
                          icon: Icons.add,
                          outlined: true,
                          expand: false,
                          height: 32,
                          onPressed: isSaving
                              ? null
                              : () => setDialogState(
                                  () =>
                                      categoryDrafts.add(_PlanCategoryDraft()),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final draft in categoryDrafts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SizedBox(
                              width: 58,
                              child: BauhausTextField(
                                controller: draft.number,
                                label: 'CAT',
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: BauhausTextField(
                                controller: draft.name,
                                label: 'NAME',
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 88,
                              child: BauhausTextField(
                                controller: draft.budget,
                                label: 'AUD',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                              ),
                            ),
                            IconButton(
                              tooltip:
                                  l10n?.planRemoveCategory ?? 'Remove category',
                              onPressed: isSaving
                                  ? null
                                  : () => setDialogState(
                                      () => categoryDrafts.remove(draft),
                                    ),
                              icon: Icon(
                                Icons.delete_outline,
                                color: t.error,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    BauhausTextField(
                      controller: documentNameController,
                      label: 'PLAN DOCUMENT NAME',
                    ),
                    const SizedBox(height: 10),
                    BauhausTextField(
                      controller: documentUrlController,
                      label: 'PLAN DOCUMENT URL',
                    ),
                    const SizedBox(height: 10),
                    TerminalActionButton(
                      label: planFile == null
                          ? (l10n?.planAttachDocument ?? 'Attach Plan Document')
                          : (l10n?.planSelectedFile(planFile!.name) ??
                                'Selected: ${planFile!.name}'),
                      icon: Icons.upload_file_outlined,
                      outlined: true,
                      height: 40,
                      onPressed: isSaving
                          ? null
                          : () async {
                              final result = await FilePicker.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: const ['pdf', 'doc', 'docx'],
                              );
                              final file = result?.files.single;
                              if (file == null) return;
                              setDialogState(() {
                                planFile = file;
                                documentNameController.text = file.name;
                              });
                            },
                    ),
                    const SizedBox(height: 10),
                    BauhausTextField(
                      controller: notesController,
                      label: 'NOTES',
                      maxLines: 2,
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      TerminalNoticeBanner(message: errorText!, isError: true),
                    ],
                  ],
                ),
              ),
              actions: [
                TerminalActionButton(
                  label: l10n?.planCancel ?? 'Cancel',
                  outlined: true,
                  expand: false,
                  height: 40,
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                ),
                TerminalActionButton(
                  label: l10n?.planSave ?? 'Save Plan',
                  expand: false,
                  height: 40,
                  isLoading: isSaving,
                  background: t.lime,
                  foreground: terminalInkOn(t.lime),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() {
                            isSaving = true;
                            errorText = null;
                          });

                          String? uploadedPlanUrl;
                          if (planFile?.path != null) {
                            try {
                              final storageRef = FirebaseStorage.instance
                                  .ref()
                                  .child(
                                    'ndis_plans/$organizationId/'
                                    '${client.id}/'
                                    '${DateTime.now().millisecondsSinceEpoch}_'
                                    '${planFile!.name}',
                                  );
                              await storageRef.putFile(File(planFile!.path!));
                              uploadedPlanUrl = await storageRef
                                  .getDownloadURL();
                            } catch (e) {
                              uploadWarning =
                                  l10n?.planUploadFailed('$e') ??
                                  'Failed to upload the plan document: $e';
                              uploadedPlanUrl = null;
                            }
                          }

                          final response = await api.updateClientPlan(
                            clientId: client.id!,
                            organizationId: organizationId,
                            userEmail: userEmail,
                            startDate: startDate,
                            endDate: endDate,
                            totalBudget: budgetController.text.trim().isEmpty
                                ? 0
                                : double.tryParse(budgetController.text.trim()),
                            categories: categoryDrafts
                                .map((draft) => draft.toJson())
                                .where(
                                  (category) =>
                                      (category['categoryNumber'] as String)
                                          .isNotEmpty,
                                )
                                .toList(),
                            documentUrl:
                                uploadedPlanUrl ??
                                documentUrlController.text.trim(),
                            documentName:
                                planFile?.name ??
                                documentNameController.text.trim(),
                            notes: notesController.text.trim(),
                          );
                          if (!dialogContext.mounted) return;
                          if (response['success'] == true ||
                              response['data'] != null) {
                            Navigator.of(dialogContext).pop();
                            _showClientActionSnackBar(
                              message: uploadWarning == null
                                  ? (l10n?.planUpdated ?? 'NDIS plan updated.')
                                  : 'NDIS plan updated. $uploadWarning',
                              isError: false,
                            );
                          } else {
                            setDialogState(() {
                              isSaving = false;
                              errorText =
                                  response['message']?.toString() ??
                                  response['error']?.toString() ??
                                  (l10n?.planSaveFailed ??
                                      'Failed to update the NDIS plan.');
                            });
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );

    _disposeAfterDialog([
      budgetController.dispose,
      documentUrlController.dispose,
      documentNameController.dispose,
      notesController.dispose,
      for (final draft in categoryDrafts) draft.dispose,
    ]);
  }

  Future<void> _confirmDeleteClient(Patient client) async {
    if (client.id == null || client.id!.isEmpty) {
      _showClientActionSnackBar(
        message: AppLocalizations.of(context)!.cannotDeleteClientMissingId,
        isError: true,
      );
      return;
    }

    final deleteMode = await _showDeleteClientModeDialog(client);
    if (deleteMode == _ClientDeleteMode.cancel) return;
    final forceDelete = deleteMode == _ClientDeleteMode.force;

    final userContext = await _getRequiredUserContext();
    if (userContext == null) return;

    try {
      final response = await ref
          .read(clientProvider.notifier)
          .deleteClient(
            clientId: client.id!,
            userEmail: userContext['userEmail']!,
            organizationId: userContext['organizationId']!,
            forceDelete: forceDelete,
          );
      if (!mounted) return;
      _showClientActionSnackBar(
        message:
            response['message']?.toString() ??
            AppLocalizations.of(context)!.clientDeletedSuccess,
        isError: false,
      );
      await _loadClients();
    } catch (e) {
      if (!mounted) return;
      _showClientActionSnackBar(
        message: AppLocalizations.of(context)!.clientDeleteFailed(e.toString()),
        isError: true,
      );
    }
  }

  String _formatShortDate(DateTime? value) {
    if (value == null) return '-';
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  Future<void> _confirmRestoreClient(Patient client) async {
    if (client.id == null || client.id!.isEmpty) {
      _showClientActionSnackBar(
        message: AppLocalizations.of(context)!.cannotRestoreClientMissingId,
        isError: true,
      );
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _showConfirmDialog(
      title: l10n.restoreClientTitle,
      message: l10n.restoreClientMessage(_safeClientName(client)),
      icon: Icons.restore_from_trash_outlined,
      tone: BauhausDialogTone.primary,
      confirmText: l10n.restoreClientAction,
      confirmColor: TerminalTheme.forContext(context).orange,
    );

    if (!confirmed || !mounted) return;

    final userContext = await _getRequiredUserContext();
    if (userContext == null) return;

    try {
      final response = await ref
          .read(clientProvider.notifier)
          .restoreClient(
            clientId: client.id!,
            userEmail: userContext['userEmail']!,
            organizationId: userContext['organizationId']!,
          );
      if (!mounted) return;
      _showClientActionSnackBar(
        message: response['message']?.toString() ?? l10n.clientRestoredSuccess,
        isError: false,
      );
      setState(() => _selectedListMode = _ClientListMode.active);
      await _loadClients(mode: _ClientListMode.active);
    } catch (e) {
      if (!mounted) return;
      _showClientActionSnackBar(
        message: l10n.clientRestoreFailed(e.toString()),
        isError: true,
      );
    }
  }

  String _activationKeyForClient(Patient client) {
    final id = client.id?.trim();
    if (id != null && id.isNotEmpty) return id;
    return client.clientEmail.trim().toLowerCase();
  }

  void _showActivationProgressSnackBar(String clientName) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final fg = terminalInkOn(t.cobalt);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(minutes: 1),
          backgroundColor: t.cobalt,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(fg),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Sending activation invite to $clientName...',
                  style: t.mono(size: 11.5, color: fg),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showClientActionSnackBar({
    required String message,
    required bool isError,
  }) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    final fg = terminalInkOn(bg);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: fg,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message, style: t.mono(size: 11.5, color: fg)),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _activateClientAccount(Patient client) async {
    final key = _activationKeyForClient(client);
    if (_activatingClientKeys.contains(key)) return;
    final name = _safeClientName(client);

    final confirmed = await _showConfirmDialog(
      title: 'Activate Client Account?',
      message: client.activationPending == true
          ? 'This will resend the account setup invite to $name.\n\nStatus stays Pending until setup is completed.'
          : 'This will send an account setup invite to $name.',
      icon: Icons.lock_open_rounded,
      tone: BauhausDialogTone.info,
      confirmText: 'Activate',
    );

    if (!confirmed || !mounted) return;

    setState(() => _activatingClientKeys.add(key));
    await Future<void>.delayed(Duration.zero);
    _showActivationProgressSnackBar(name);

    try {
      final response = await ref
          .read(clientProvider.notifier)
          .activateClient(client.clientEmail);
      final message =
          response['message']?.toString() ??
          'Activation email sent. Status will remain Pending until setup is completed.';
      _showClientActionSnackBar(message: message, isError: false);
      await _loadClients();
    } catch (e) {
      _showClientActionSnackBar(
        message: 'Failed to activate $name: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _activatingClientKeys.remove(key));
      }
    }
  }

  Future<void> _markClientActivatedByAdmin(Patient client) async {
    final clientId = client.id?.trim();
    if (clientId == null || clientId.isEmpty) {
      _showClientActionSnackBar(
        message: 'Client ID is missing. Unable to apply admin activation.',
        isError: true,
      );
      return;
    }

    final key = _activationKeyForClient(client);
    if (_adminActivatingClientKeys.contains(key)) return;
    final name = _safeClientName(client);

    final confirmed = await _showConfirmDialog(
      title: 'Mark Client Activated?',
      message:
          'This will mark $name as activated immediately without requiring client login.',
      icon: Icons.admin_panel_settings_outlined,
      tone: BauhausDialogTone.primary,
      confirmText: 'Mark Activated',
      confirmColor: TerminalTheme.forContext(context).orange,
    );

    if (!confirmed || !mounted) return;

    final userContext = await _getRequiredUserContext();
    if (userContext == null) return;

    setState(() => _adminActivatingClientKeys.add(key));

    try {
      final response = await ref
          .read(clientProvider.notifier)
          .markClientActivatedByAdmin(
            clientId: clientId,
            userEmail: userContext['userEmail']!,
            organizationId: userContext['organizationId']!,
          );
      final message =
          response['message']?.toString() ??
          'Client marked as activated by admin.';
      _showClientActionSnackBar(message: message, isError: false);
      await _loadClients();
    } catch (e) {
      _showClientActionSnackBar(
        message: 'Failed to mark $name as activated: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _adminActivatingClientKeys.remove(key));
      }
    }
  }

  List<Patient> _filterClients(List<Patient> clients) {
    final q = _searchQuery.trim().toLowerCase();
    return clients.where((client) {
      if (_selectedListMode == _ClientListMode.active) {
        switch (_selectedFilter) {
          case _ClientFilter.active:
            if (!client.isActivated) return false;
          case _ClientFilter.sil:
            if (!_isSilClient(client)) return false;
          case _ClientFilter.pending:
            if (client.isActivated) return false;
          case _ClientFilter.all:
            break;
        }
      }
      if (q.isEmpty) return true;
      final hay = [
        _safeClientName(client),
        client.ndisNumber ?? '',
        client.businessName ?? '',
        client.clientCity ?? '',
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final clientState = ref.watch(clientProvider);
    final l10n = AppLocalizations.of(context)!;
    final totalCount = clientState.clients.length;
    final activeCount = clientState.clients.where((c) => c.isActivated).length;
    final silCount = clientState.clients.where(_isSilClient).length;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.clients,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    await Navigator.pushNamed(context, Routes.addClientDetails);
                    _loadClients();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.onPrimary, width: 1.5),
                    ),
                    child: Text(
                      '+ ${l10n.addButton.toUpperCase()}',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              children: [
                BauhausSearchBar(
                  controller: _searchController,
                  hintText: 'SEARCH CLIENT NAME OR NDIS NO...',
                  onChanged: (value) => setState(() => _searchQuery = value),
                  onClear: () => setState(() {
                    _searchQuery = '';
                    _searchController.clear();
                  }),
                ),
                const SizedBox(height: 10),
                _buildFilterChipRow(t),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Total',
                        value: '$totalCount',
                        accent: t.line,
                        valueColor: t.text,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: _selectedListMode == _ClientListMode.history
                            ? 'Deleted'
                            : 'Active',
                        value: _selectedListMode == _ClientListMode.history
                            ? '$totalCount'
                            : '$activeCount',
                        accent: _selectedListMode == _ClientListMode.history
                            ? t.orange
                            : t.lime,
                        valueColor: _selectedListMode == _ClientListMode.history
                            ? t.orange
                            : t.lime,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'SIL',
                        value: silCount.toString().padLeft(2, '0'),
                        accent: t.cobalt,
                        valueColor: t.cobalt,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody(clientState)),
        ],
      ),
    );
  }

  Widget _buildFilterChipRow(TerminalThemeContext t) {
    final isHistory = _selectedListMode == _ClientListMode.history;
    Widget chip(String label, bool selected, VoidCallback onTap) {
      return InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? t.lime : t.card,
            border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: selected ? terminalInkOn(t.lime) : t.muted,
              letterSpacing: 0.7,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(
              'ALL',
              !isHistory && _selectedFilter == _ClientFilter.all,
              () => _selectActiveFilter(_ClientFilter.all),
            ),
            const SizedBox(width: 8),
            chip(
              'ACTIVE',
              !isHistory && _selectedFilter == _ClientFilter.active,
              () => _selectActiveFilter(_ClientFilter.active),
            ),
            const SizedBox(width: 8),
            chip(
              'SIL',
              !isHistory && _selectedFilter == _ClientFilter.sil,
              () => _selectActiveFilter(_ClientFilter.sil),
            ),
            const SizedBox(width: 8),
            chip(
              'PENDING',
              !isHistory && _selectedFilter == _ClientFilter.pending,
              () => _selectActiveFilter(_ClientFilter.pending),
            ),
            const SizedBox(width: 8),
            chip(
              'HISTORY',
              isHistory,
              () => _switchListMode(_ClientListMode.history),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ClientState state) {
    final l10n = AppLocalizations.of(context)!;
    final isHistoryMode = _selectedListMode == _ClientListMode.history;

    if (state.isLoading) {
      return BauhausLoadingState(
        message: isHistoryMode
            ? 'Loading client history...'
            : l10n.loadingClients,
      );
    }

    if (state.error != null) {
      return Center(
        child: BauhausErrorState(
          title: l10n.oopsTitle,
          message: state.error ?? l10n.somethingWentWrong,
          onRetry: _loadClients,
        ),
      );
    }

    final filtered = _filterClients(state.clients);
    if (filtered.isEmpty) {
      return Center(
        child: BauhausEmptyState(
          title: isHistoryMode
              ? 'No Client History Found'
              : l10n.noClientsFoundTitle,
          subtitle: isHistoryMode
              ? 'Soft-deleted clients will appear here for restoration.'
              : (_searchQuery.trim().isNotEmpty
                    ? 'No participants match your search or filter.'
                    : l10n.noClientsFoundSubtitle),
          icon: Icons.people_outline,
          actionLabel: isHistoryMode
              ? 'View Active Clients'
              : l10n.addClientButton,
          onAction: () async {
            if (isHistoryMode) {
              await _switchListMode(_ClientListMode.active);
              return;
            }
            await Navigator.pushNamed(context, Routes.addClientDetails);
            _loadClients();
          },
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _buildClientCard(context, filtered[index]),
    );
  }

  Widget _buildClientCard(BuildContext context, Patient client) {
    final t = TerminalTheme.forContext(context);
    final isHistoryMode = _selectedListMode == _ClientListMode.history;
    final isSil = _isSilClient(client);
    final isActivating = _activatingClientKeys.contains(
      _activationKeyForClient(client),
    );
    final isAdminActivating = _adminActivatingClientKeys.contains(
      _activationKeyForClient(client),
    );
    final displayName = _safeClientName(client);
    final ndisFormatted = _formatNdisNumber(client.ndisNumber);
    final fundingLabel =
        _fundingTypeLabels[client.fundingType] ?? 'Plan Managed';
    final hasPlan =
        client.plan != null &&
        ((client.plan!.totalBudget > 0) || client.plan!.startDate != null);
    final stripeColor = isHistoryMode
        ? t.orange
        : (isSil
              ? t.cobalt
              : (client.isActivated
                    ? t.lime
                    : (client.activationPending ? t.orange : t.line)));

    final statusLabel = isHistoryMode
        ? 'DELETED'
        : (client.isActivated
              ? 'ACTIVATED'
              : (client.activationPending ? 'PENDING' : 'UNVERIFIED'));
    final statusColor = isHistoryMode
        ? t.error
        : (client.isActivated
              ? t.lime
              : (client.activationPending ? t.orange : t.muted));

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalMonogramTile(
                name: displayName,
                accent: isSil ? t.cobalt : t.lime,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TerminalStatusChip(
                          label: statusLabel,
                          color: statusColor,
                          filled: false,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ndisFormatted.isNotEmpty
                          ? 'NDIS $ndisFormatted'
                          : fundingLabel.toUpperCase(),
                      style: t
                          .mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color: t.muted,
                            letterSpacing: 0.6,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (client.businessName != null &&
                            client.businessName!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: t.panel,
                              border: Border.all(color: t.line, width: 1),
                            ),
                            child: Text(
                              client.businessName!.trim().toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        Text(
                          hasPlan
                              ? 'PLAN ACTIVE'
                              : (isSil ? 'SIL LINKED' : 'NO PLAN SET'),
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: hasPlan ? t.lime : t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((client.clientPhone?.trim().isNotEmpty ?? false) ||
              (client.clientAddress?.trim().isNotEmpty ?? false) ||
              isHistoryMode) ...[
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            if (client.clientPhone != null &&
                client.clientPhone!.trim().isNotEmpty)
              _buildInfoRow(t, Icons.phone_outlined, client.clientPhone!),
            if (client.clientAddress != null &&
                client.clientAddress!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              _buildInfoRow(
                t,
                Icons.location_on_outlined,
                '${client.clientAddress}${(client.clientCity?.trim().isNotEmpty ?? false) ? ', ${client.clientCity}' : ''}',
              ),
            ],
            if (isHistoryMode) ...[
              const SizedBox(height: 4),
              _buildInfoRow(
                t,
                Icons.history_rounded,
                'Deleted: ${_formatShortDate(client.deletedAt)} · Purge: ${_formatShortDate(client.purgeAfter)}',
              ),
            ],
          ],
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          if (isHistoryMode)
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'Restore',
                    icon: Icons.restore_rounded,
                    background: t.orange,
                    foreground: terminalInkOn(t.orange),
                    height: 36,
                    onPressed: () => _confirmRestoreClient(client),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: 'Update & Restore',
                    icon: Icons.edit_note_rounded,
                    outlined: true,
                    height: 36,
                    onPressed: () =>
                        _showEditClientDialog(client, restoreAfterSave: true),
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    outlined: true,
                    height: 36,
                    onPressed: () => _showEditClientDialog(client),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: 'Delete',
                    icon: Icons.delete_outline,
                    outlined: true,
                    borderColor: t.error,
                    foreground: t.error,
                    height: 36,
                    onPressed: () => _confirmDeleteClient(client),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'NDIS Plan',
                    icon: Icons.account_balance_wallet_outlined,
                    outlined: true,
                    borderColor: t.orange,
                    foreground: t.orange,
                    height: 36,
                    onPressed: () => _showNdisPlanDialog(client),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TerminalActionButton(
                    label: 'Family',
                    icon: Icons.family_restroom_outlined,
                    outlined: true,
                    height: 36,
                    onPressed: () => _openFamilyAccess(client),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TerminalActionButton(
                    label: 'Care Team',
                    icon: Icons.diversity_3_outlined,
                    background: t.lime,
                    foreground: terminalInkOn(t.lime),
                    height: 36,
                    onPressed: () => _openCareTeam(client),
                  ),
                ),
              ],
            ),
            if (!client.isActivated) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: isActivating
                          ? 'Sending...'
                          : (client.activationPending
                                ? 'Resend Invite'
                                : 'Activate'),
                      icon: isActivating ? null : Icons.lock_open,
                      background: t.cobalt,
                      foreground: terminalInkOn(t.cobalt),
                      height: 36,
                      isLoading: isActivating,
                      onPressed: (isActivating || isAdminActivating)
                          ? null
                          : () => _activateClientAccount(client),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: isAdminActivating ? 'Marking...' : 'Admin Mark',
                      icon: isAdminActivating
                          ? null
                          : Icons.admin_panel_settings_outlined,
                      outlined: true,
                      borderColor: t.orange,
                      foreground: t.orange,
                      height: 36,
                      isLoading: isAdminActivating,
                      onPressed: (isActivating || isAdminActivating)
                          ? null
                          : () => _markClientActivatedByAdmin(client),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(TerminalThemeContext t, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: t.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(size: 10.5, weight: FontWeight.w500, color: t.text),
          ),
        ),
      ],
    );
  }

  void _openFamilyAccess(Patient client) {
    final clientId = client.id?.trim();
    if (clientId == null || clientId.isEmpty) {
      _showClientActionSnackBar(
        message: AppLocalizations.of(
          context,
        )!.clientIdMissingUnableToOpenFamilyAccess,
        isError: true,
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FamilyManagementView(
          clientId: clientId,
          clientName: _safeClientName(client),
        ),
      ),
    );
  }

  void _openCareTeam(Patient client) {
    final clientId = client.id?.trim();
    if (clientId == null || clientId.isEmpty) {
      _showClientActionSnackBar(
        message: AppLocalizations.of(
          context,
        )!.clientIdMissingUnableToOpenCareTeam,
        isError: true,
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CareTeamView(
          clientId: clientId,
          clientName: _safeClientName(client),
        ),
      ),
    );
  }
}
