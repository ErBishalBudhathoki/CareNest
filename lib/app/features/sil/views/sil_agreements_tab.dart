import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/services/service_agreement_pdf_service.dart';
import 'package:carenest/app/features/sil/views/sil_clause_library_dialog.dart';
import 'package:carenest/app/features/sil/utils/roc_invoice_idempotency.dart';
import 'package:carenest/app/features/sil/viewmodels/sil_viewmodels.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

const _auStates = ['NSW', 'VIC', 'QLD', 'WA', 'SA', 'TAS', 'ACT', 'NT'];
const _shiftTypes = ['day', 'evening', 'active_night', 'sleepover', 'split'];
const _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
final _objectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

/// Never exposes raw emails or database IDs for people.
String _safePatientName(Patient? client, String fallback) {
  if (client == null) return fallback;
  final first = client.clientFirstName?.trim() ?? '';
  final last = client.clientLastName?.trim() ?? '';
  if (first.isNotEmpty || last.isNotEmpty) {
    return [first, last].where((s) => s.isNotEmpty).join(' ');
  }
  final name = client.clientName?.trim() ?? '';
  if (name.isNotEmpty && !name.contains('@')) return name;
  return fallback;
}

String _safeActorName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.contains('@') || _objectIdPattern.hasMatch(trimmed)) {
    return 'Employee';
  }
  return trimmed;
}

bool _isAgreementExpiring(SILServiceAgreement agreement) {
  if (agreement.status == 'pending_signature') return true;
  final active = agreement.status == 'active' || agreement.status == 'signed';
  if (!active || agreement.effectiveTo == null) return false;
  final end = DateTime.tryParse(agreement.effectiveTo!);
  if (end == null) return false;
  final diff = end.difference(DateTime.now()).inDays;
  return diff >= 0 && diff <= 60;
}

Color _agreementAccent(TerminalThemeContext t, SILServiceAgreement agreement) {
  if (agreement.status == 'expired' || agreement.status == 'terminated') {
    return t.error;
  }
  if (_isAgreementExpiring(agreement)) return t.orange;
  if (agreement.status == 'active' || agreement.status == 'signed') {
    return t.lime;
  }
  return t.cobalt;
}

/// SIL Management → Agreements tab: list of auto-generated and custom service
/// agreements styled in Dark Kinetic Terminal, plus the 5-step custom builder
/// wizard and external-sign / PDF share flows.
class SilAgreementsTab extends ConsumerStatefulWidget {
  const SilAgreementsTab({super.key, required this.clients});

  final List<Patient> clients;

  @override
  ConsumerState<SilAgreementsTab> createState() => _SilAgreementsTabState();
}

class _SilAgreementsTabState extends ConsumerState<SilAgreementsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(silServiceAgreementsViewModelProvider.notifier).load();
    });
  }

  String _clientName(String clientId) {
    final fallback = AppLocalizations.of(context)!.silAgreementParticipant;
    for (final client in widget.clients) {
      if (client.id == clientId) return _safePatientName(client, fallback);
    }
    return fallback;
  }

  Future<void> _openWizard() async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AgreementWizardDialog(clients: widget.clients),
    );
    if (!mounted || saved != true) return;
    await ref.read(silServiceAgreementsViewModelProvider.notifier).load();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.silAgreementSaved)));
  }

  Future<void> _openDetail(SILServiceAgreement agreement) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AgreementDetailDialog(
        agreement: agreement,
        clientName: _clientName(agreement.clientId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(silServiceAgreementsViewModelProvider);

    if (state.isLoading && state.agreements.isEmpty) {
      return const BauhausLoadingState();
    }
    if (state.error != null && state.agreements.isEmpty) {
      return BauhausErrorState(
        title: l10n.silAgreementsTitle,
        description: state.error,
        onRetry: () =>
            ref.read(silServiceAgreementsViewModelProvider.notifier).load(),
      );
    }

    final activeCount = state.agreements
        .where((a) => a.status == 'active' || a.status == 'signed')
        .length;
    final expiringCount = state.agreements.where(_isAgreementExpiring).length;
    final draftCount = state.agreements
        .where((a) => a.status == 'draft')
        .length;

    return ColoredBox(
      color: t.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'ACTIVE',
                    value: activeCount.toString().padLeft(2, '0'),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'EXPIRING',
                    value: expiringCount.toString().padLeft(2, '0'),
                    accent: t.orange,
                    valueColor: t.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'DRAFT',
                    value: draftCount.toString().padLeft(2, '0'),
                    accent: t.line,
                    valueColor: t.text,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SERVICE AGREEMENTS // ${state.agreements.length.toString().padLeft(2, '0')} SHOWN',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'LIVE TELEMETRY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                BauhausActionButton(
                  text: l10n.silClauseLibraryManage,
                  icon: Icons.library_books_outlined,
                  isSmall: true,
                  isOutlined: true,
                  onPressed: () => showSilClauseLibraryDialog(context),
                ),
                BauhausActionButton(
                  text: l10n.silAgreementNew,
                  icon: Icons.add,
                  isSmall: true,
                  onPressed: widget.clients.isEmpty ? null : _openWizard,
                ),
              ],
            ),
          ),
          Expanded(
            child: state.agreements.isEmpty
                ? BauhausEmptyState(
                    title: l10n.silAgreementEmpty,
                    message: l10n.silAgreementsDesc,
                    icon: Icons.description_outlined,
                    action: BauhausActionButton(
                      text: l10n.silAgreementNew,
                      icon: Icons.add,
                      onPressed: widget.clients.isEmpty ? null : _openWizard,
                    ),
                  )
                : RefreshIndicator(
                    color: t.lime,
                    backgroundColor: t.panel,
                    onRefresh: () => ref
                        .read(silServiceAgreementsViewModelProvider.notifier)
                        .load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: state.agreements.length,
                      itemBuilder: (context, index) {
                        final agreement = state.agreements[index];
                        final calc = agreement.calculation;
                        final active =
                            agreement.status == 'active' ||
                            agreement.status == 'signed';
                        final expiring = _isAgreementExpiring(agreement);
                        final accent = _agreementAccent(t, agreement);
                        final clientName = _clientName(agreement.clientId);
                        final fromDate = agreement.effectiveFrom
                            .split('T')
                            .first;
                        final toDate = agreement.effectiveTo?.split('T').first;
                        final validity = toDate == null
                            ? fromDate
                            : '$fromDate → $toDate';
                        final badgeLabel = expiring && active
                            ? 'EXPIRING'
                            : (active
                                  ? l10n.silStatusActive
                                  : agreement.status);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            onTap: () => _openDetail(agreement),
                            child: TerminalPanel(
                              color: t.card,
                              borderColor: expiring ? t.orange : t.line,
                              borderWidth: 1.5,
                              stripeColor: accent,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      TerminalMonogramTile(
                                        name: clientName,
                                        accent: accent,
                                        filled: !active && accent == t.cobalt,
                                        size: 38,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              clientName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: t.display(
                                                size: 16,
                                                weight: FontWeight.w800,
                                                color: t.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${agreement.agreementNumber} · ${agreement.status}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: t.mono(
                                                size: 10,
                                                weight: FontWeight.w600,
                                                color: t.muted,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TerminalStatusChip(
                                        label: badgeLabel,
                                        color: accent,
                                        filled: expiring && active,
                                        fontSize: 9,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Divider(
                                    color: t.line,
                                    height: 1,
                                    thickness: 1,
                                  ),
                                  const SizedBox(height: 10),
                                  if (calc != null) ...[
                                    _LedgerRow(
                                      t: t,
                                      label: l10n.silAgreementWeeklyTotal,
                                      value:
                                          '\$${calc.totals.weeklyAmount.toStringAsFixed(2)}',
                                    ),
                                    const SizedBox(height: 4),
                                    _LedgerRow(
                                      t: t,
                                      label: l10n.silAgreementPeriodTotal,
                                      value:
                                          '\$${calc.totals.periodAmount.toStringAsFixed(2)}',
                                      valueColor: active ? t.lime : t.text,
                                    ),
                                    const SizedBox(height: 4),
                                    _LedgerRow(
                                      t: t,
                                      label: 'DURATION',
                                      value:
                                          '${calc.totals.periodWeeks.toStringAsFixed(1)} ${l10n.silAgreementWeeks.toLowerCase()} · '
                                          '${calc.totals.years.toStringAsFixed(2)} ${l10n.silAgreementYears.toLowerCase()}',
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                  _LedgerRow(
                                    t: t,
                                    label: 'VALIDITY',
                                    value: validity,
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    height: 38,
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active ? t.lime : t.panel,
                                      border: Border.all(
                                        color: active ? t.lime : t.line,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'OPEN AGREEMENT',
                                            style: t.mono(
                                              size: 11,
                                              weight: FontWeight.w800,
                                              color: active
                                                  ? terminalInkOn(t.lime)
                                                  : t.text,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_forward,
                                          size: 16,
                                          color: active
                                              ? terminalInkOn(t.lime)
                                              : t.text,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.t,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final TerminalThemeContext t;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t
              .mono(
                size: 11,
                weight: FontWeight.w800,
                color: valueColor ?? t.text,
              )
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Wizard
// ---------------------------------------------------------------------------

class _AgreementLineDraft {
  final supportController = TextEditingController();
  final hoursController = TextEditingController(text: '1');
  final priceController = TextEditingController();
  final selectedDays = <String>{};
  String shiftType = 'day';

  void dispose() {
    supportController.dispose();
    hoursController.dispose();
    priceController.dispose();
  }

  Map<String, dynamic> toBody(int fallbackIndex) {
    return {
      'supportNumber': supportController.text.trim(),
      'shiftType': shiftType,
      'hoursPerWeek': double.tryParse(hoursController.text.trim()) ?? 0,
      'unitPrice': double.tryParse(priceController.text.trim()) ?? 0,
      'gstCode': 'P2',
      'days': selectedDays.toList(),
    };
  }
}

class _AgreementSectionDraft {
  _AgreementSectionDraft({String key = '', String title = '', String body = ''})
    : keyController = TextEditingController(text: key),
      titleController = TextEditingController(text: title),
      bodyController = TextEditingController(text: body);

  final TextEditingController keyController;
  final TextEditingController titleController;
  final TextEditingController bodyController;

  Map<String, dynamic> toBody() => {
    'key': keyController.text.trim(),
    'title': titleController.text.trim(),
    'body': bodyController.text.trim(),
  };

  void dispose() {
    keyController.dispose();
    titleController.dispose();
    bodyController.dispose();
  }
}

class _AgreementWizardDialog extends ConsumerStatefulWidget {
  const _AgreementWizardDialog({required this.clients});
  final List<Patient> clients;

  @override
  ConsumerState<_AgreementWizardDialog> createState() =>
      _AgreementWizardDialogState();
}

class _AgreementWizardDialogState
    extends ConsumerState<_AgreementWizardDialog> {
  static const _stepCount = 5;

  int _step = 0;
  String? _clientId;
  String _stateCode = 'NSW';
  String _source = 'built';
  String _paymentFrequency = 'fortnightly';
  DateTime _effectiveFrom = DateTime.now();
  DateTime? _effectiveTo;
  final _boardController = TextEditingController();
  final _nomineeController = TextEditingController();
  final List<_AgreementLineDraft> _lines = [_AgreementLineDraft()];
  final List<_AgreementSectionDraft> _sections = [];

  final Set<String> _insertedClauseIds = <String>{};
  bool _starterLoaded = false;
  bool _starterLoading = false;
  bool _previewLoading = false;
  String? _previewError;
  SILAgreementCalculation? _preview;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final withId = widget.clients.where((c) => c.id != null).toList();
    _clientId = withId.isEmpty ? null : withId.first.id;
  }

  @override
  void dispose() {
    _boardController.dispose();
    _nomineeController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    for (final section in _sections) {
      section.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _lineBodies() {
    return [
      for (var i = 0; i < _lines.length; i++)
        if (_lines[i].supportController.text.trim().isNotEmpty)
          _lines[i].toBody(i),
    ];
  }

  Map<String, dynamic> _previewBody() {
    return {
      if (_clientId != null) 'clientId': _clientId,
      'state': _stateCode,
      'lines': _lineBodies(),
      if (_effectiveTo != null)
        'period': {
          'from': silIsoDate(_effectiveFrom),
          'to': silIsoDate(_effectiveTo!),
        },
      'participantContribution': {
        'boardAndLodgingWeekly':
            double.tryParse(_boardController.text.trim()) ?? 0,
        'paymentFrequency': _paymentFrequency,
      },
    };
  }

  Future<void> _loadStarter() async {
    if (_starterLoading) return;
    setState(() => _starterLoading = true);
    final starter = await ref
        .read(silServiceAgreementsViewModelProvider.notifier)
        .loadClauseStarter(
          stateCode: _stateCode,
          clientId: _clientId,
          nomineeName: _nomineeController.text.trim(),
          effectiveFrom: silIsoDate(_effectiveFrom),
          effectiveTo: _effectiveTo == null ? null : silIsoDate(_effectiveTo!),
          paymentFrequency: _paymentFrequency,
        );
    if (!mounted) return;
    setState(() {
      _starterLoading = false;
      if (starter != null && starter.clauses.isNotEmpty) {
        _starterLoaded = true;
        for (final section in _sections) {
          section.dispose();
        }
        _sections
          ..clear()
          ..addAll(
            starter.clauses.map(
              (c) => _AgreementSectionDraft(
                key: c.key,
                title: c.title,
                body: c.body,
              ),
            ),
          );
        if (starter.stateCode.isNotEmpty) {
          _stateCode = starter.stateCode;
        }
        if (_nomineeController.text.trim().isNotEmpty) {
          for (final section in _sections) {
            section.bodyController.text = section.bodyController.text
                .replaceAll('{{nomineeName}}', _nomineeController.text.trim());
          }
        } else {
          for (final section in _sections) {
            section.bodyController.text = section.bodyController.text
                .replaceAll('{{nomineeName}}', 'not applicable');
          }
        }
      }
    });
  }

  Future<String> _renderClausePlaceholders(String text) async {
    final prefs = await SharedPreferences.getInstance();
    final providerName = prefs.getString('organizationName') ?? 'the provider';
    var participantName = 'the participant';
    for (final c in widget.clients) {
      if (c.id == _clientId) {
        participantName = _safePatientName(c, 'the participant');
      }
    }
    final nominee = _nomineeController.text.trim();
    return text
        .replaceAll('{{providerName}}', providerName)
        .replaceAll('{{participantName}}', participantName)
        .replaceAll(
          '{{nomineeName}}',
          nominee.isEmpty ? 'not applicable' : nominee,
        )
        .replaceAll('{{effectiveFrom}}', silIsoDate(_effectiveFrom))
        .replaceAll(
          '{{effectiveTo}}',
          _effectiveTo == null ? 'the end date' : silIsoDate(_effectiveTo!),
        )
        .replaceAll('{{paymentFrequency}}', _paymentFrequency);
  }

  Future<void> _insertFromLibrary() async {
    final clause = await showSilClauseInsertDialog(
      context,
      alreadyInsertedIds: _insertedClauseIds,
      alreadyInsertedTitles: _sections
          .map((s) => s.titleController.text.trim())
          .where((t) => t.isNotEmpty)
          .toSet(),
    );
    if (!mounted || clause == null) return;
    final body = await _renderClausePlaceholders(clause.body);
    if (!mounted) return;
    setState(() {
      _sections.add(
        _AgreementSectionDraft(
          key: clause.key,
          title: clause.title,
          body: body,
        ),
      );
      _insertedClauseIds.add(clause.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.silClauseLibraryInserted),
      ),
    );
  }

  Future<void> _runPreview() async {
    if (_lineBodies().isEmpty) {
      setState(() {
        _preview = null;
        _previewError = AppLocalizations.of(context)!.silAgreementNoLines;
      });
      return;
    }
    setState(() {
      _previewLoading = true;
      _previewError = null;
    });
    final calc = await ref
        .read(silServiceAgreementsViewModelProvider.notifier)
        .preview(_previewBody());
    if (!mounted) return;
    setState(() {
      _previewLoading = false;
      _preview = calc;
      if (calc == null) {
        _previewError = AppLocalizations.of(context)!.silAgreementPreviewFailed;
      }
    });
  }

  Future<void> _goTo(int step) async {
    final l10n = AppLocalizations.of(context)!;
    if (step == 3 && !_starterLoaded) {
      await _loadStarter();
    }
    if (step == 4) {
      await _runPreview();
    }
    if (!mounted) return;
    if (step == 0 && _clientId == null) {
      setState(() => _saveError = l10n.silAgreementNoLines);
      return;
    }
    setState(() {
      _step = step;
      _saveError = null;
    });
  }

  Map<String, dynamic> _createBody() {
    final lines = _lineBodies();
    return {
      'clientId': _clientId,
      'effectiveFrom': silIsoDate(_effectiveFrom),
      if (_effectiveTo != null) 'effectiveTo': silIsoDate(_effectiveTo!),
      'source': _source,
      'state': _stateCode,
      'participantContribution': {
        'boardAndLodgingWeekly':
            double.tryParse(_boardController.text.trim()) ?? 0,
        'paymentFrequency': _paymentFrequency,
      },
      if (_nomineeController.text.trim().isNotEmpty)
        'nomineeConsent': {
          'nomineeName': _nomineeController.text.trim(),
          'relationship': 'guardian',
          'paceEndorsed': false,
        },
      'lines': lines,
      if (_effectiveTo != null)
        'period': {
          'from': silIsoDate(_effectiveFrom),
          'to': silIsoDate(_effectiveTo!),
        },
      'sections': [for (final section in _sections) section.toBody()],
      'clauseLibraryIds': _insertedClauseIds.toList(),
    };
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_clientId == null) {
      setState(() => _saveError = l10n.silAgreementNoLines);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final saved = await ref
        .read(silServiceAgreementsViewModelProvider.notifier)
        .save(_createBody());
    if (!mounted) return;
    if (saved != null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _saveError =
            ref.read(silServiceAgreementsViewModelProvider).error ??
            l10n.silAgreementSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final stepTitles = [
      l10n.silAgreementStepParties,
      l10n.silAgreementStepSupports,
      l10n.silAgreementStepPeriod,
      l10n.silAgreementStepClauses,
      l10n.silAgreementStepReview,
    ];
    final canSave = !_saving && _clientId != null;
    final colorScheme = Theme.of(context).colorScheme;
    final headerFg = BauhausDesign.readableOnColor(colorScheme.secondary);

    return BauhausDialog(
      tone: BauhausDialogTone.info,
      icon: Icons.description_outlined,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.silAgreementWizardTitle),
          const SizedBox(height: 2),
          Text(
            '${_step + 1}/$_stepCount · ${stepTitles[_step]}',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: headerFg,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < _stepCount; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 4,
                    color: i <= _step ? t.lime : t.line,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (_step == 0) _buildPartiesStep(t, l10n),
          if (_step == 1) _buildSupportsStep(t, l10n),
          if (_step == 2) _buildPeriodStep(t, l10n),
          if (_step == 3) _buildClausesStep(t, l10n),
          if (_step == 4) _buildReviewStep(t, l10n),
          if (_saveError != null) ...[
            const SizedBox(height: 12),
            TerminalNoticeBanner(message: _saveError!, isError: true),
          ],
        ],
      ),
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        ),
        if (_step > 0)
          BauhausActionButton(
            text: l10n.silAgreementBack,
            isOutlined: true,
            onPressed: _saving ? null : () => _goTo(_step - 1),
          ),
        if (_step < _stepCount - 1)
          BauhausActionButton(
            text: l10n.silAgreementNext,
            onPressed: () => _goTo(_step + 1),
          )
        else
          BauhausActionButton(
            text: l10n.silAgreementSaveDraft,
            onPressed: canSave ? _save : null,
            isLoading: _saving,
          ),
      ],
    );
  }

  Widget _dateButton({
    required TerminalThemeContext t,
    required String label,
    required String value,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(size: 11, weight: FontWeight.w800, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.calendar_today_outlined, size: 14, color: t.lime),
          ],
        ),
      ),
    );
  }

  Widget _buildPartiesStep(TerminalThemeContext t, AppLocalizations l10n) {
    final withId = widget.clients.where((c) => c.id != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.silAgreementOneParticipantHint,
          style: t.mono(size: 10.5, color: t.muted, height: 1.35),
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausDropdownField<String>(
          label: l10n.silAgreementParticipant,
          initialValue: _clientId,
          items: withId
              .map(
                (c) => DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    _safePatientName(c, l10n.silAgreementParticipant),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _clientId = v;
            _starterLoaded = false;
          }),
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausTextField(
          controller: _nomineeController,
          label: l10n.silAgreementNomineeName,
          hintText: l10n.silAgreementNomineeHint,
          onChanged: (_) => _starterLoaded = false,
        ),
        const SizedBox(height: BauhausDesign.space3),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _dateButton(
                  t: t,
                  label: l10n.silAgreementEffectiveFrom,
                  value: silIsoDate(_effectiveFrom),
                  onPressed: () async {
                    final picked = await showBauhausDatePicker(
                      context: context,
                      initialDate: _effectiveFrom,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _effectiveFrom = picked;
                        _starterLoaded = false;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: _dateButton(
                  t: t,
                  label: l10n.silAgreementEffectiveTo,
                  value: _effectiveTo == null ? '—' : silIsoDate(_effectiveTo!),
                  onPressed: () async {
                    final picked = await showBauhausDatePicker(
                      context: context,
                      initialDate: _effectiveTo ?? _effectiveFrom,
                      firstDate: _effectiveFrom,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _effectiveTo = picked;
                        _starterLoaded = false;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        if (_effectiveTo != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _effectiveTo = null;
                _starterLoaded = false;
              }),
              child: Text(l10n.silAgreementPeriodHint),
            ),
          ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausTextField(
          controller: _boardController,
          label: l10n.silAgreementBoardWeekly,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: BauhausDesign.space3),
        Text(
          l10n.silAgreementPaymentFrequency,
          style: t.mono(size: 10.5, weight: FontWeight.w700, color: t.muted),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: BauhausDesign.space2,
          runSpacing: BauhausDesign.space1,
          children: [
            for (final freq in const ['weekly', 'fortnightly', 'monthly'])
              BauhausChip(
                label: freq,
                isSmall: true,
                isSelected: _paymentFrequency == freq,
                onTap: () => setState(() => _paymentFrequency = freq),
              ),
          ],
        ),
        const SizedBox(height: BauhausDesign.space3),
        Text(
          l10n.silAgreementSourceLabel,
          style: t.mono(size: 10.5, weight: FontWeight.w700, color: t.muted),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: BauhausDesign.space2,
          runSpacing: BauhausDesign.space1,
          children: [
            BauhausChip(
              label: l10n.silAgreementBuilt,
              isSmall: true,
              isSelected: _source == 'built',
              onTap: () => setState(() => _source = 'built'),
            ),
            BauhausChip(
              label: l10n.silAgreementExternal,
              isSmall: true,
              isSelected: _source == 'external',
              onTap: () => setState(() => _source = 'external'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSupportsStep(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _lines.length; i++) _buildLineEditor(t, l10n, i),
        Align(
          alignment: Alignment.centerLeft,
          child: BauhausActionButton(
            text: l10n.silAgreementAddLine,
            icon: Icons.add,
            isSmall: true,
            isOutlined: true,
            onPressed: () => setState(() => _lines.add(_AgreementLineDraft())),
          ),
        ),
      ],
    );
  }

  Widget _buildLineEditor(
    TerminalThemeContext t,
    AppLocalizations l10n,
    int index,
  ) {
    final line = _lines[index];
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      color: t.card,
      borderColor: t.line,
      stripeColor: t.cobalt,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.silAgreementLineLabel} ${index + 1}'.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (_lines.length > 1)
                IconButton(
                  tooltip: l10n.silAgreementRemoveLine,
                  icon: Icon(Icons.delete_outline, color: t.error, size: 18),
                  onPressed: () => setState(() {
                    _lines.removeAt(index).dispose();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 6),
          BauhausTextField(
            controller: line.supportController,
            label: l10n.silAgreementSupportItem,
            hintText: '01_801_0138_1_1',
          ),
          const SizedBox(height: BauhausDesign.space2),
          Row(
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: line.hoursController,
                  label: l10n.silAgreementHoursWeek,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausTextField(
                  controller: line.priceController,
                  label: l10n.silAgreementUnitPrice,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            l10n.silAgreementShiftType,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: BauhausDesign.space1,
            runSpacing: BauhausDesign.space1,
            children: [
              for (final type in _shiftTypes)
                BauhausChip(
                  label: type,
                  isSmall: true,
                  isSelected: line.shiftType == type,
                  onTap: () => setState(() => line.shiftType = type),
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            l10n.silAgreementPattern,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: BauhausDesign.space1,
            runSpacing: BauhausDesign.space1,
            children: [
              for (final day in _weekDays)
                BauhausChip(
                  label: day,
                  isSmall: true,
                  isSelected: line.selectedDays.contains(day),
                  onTap: () => setState(() {
                    if (!line.selectedDays.remove(day)) {
                      line.selectedDays.add(day);
                    }
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodStep(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BauhausDropdownField<String>(
          label: l10n.silAgreementState,
          initialValue: _stateCode,
          items: _auStates
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) => setState(() {
            _stateCode = v ?? 'NSW';
            _starterLoaded = false;
          }),
        ),
        const SizedBox(height: BauhausDesign.space3),
        Text(
          l10n.silAgreementPeriodHint,
          style: t.mono(size: 10.5, color: t.muted, height: 1.35),
        ),
        const SizedBox(height: BauhausDesign.space2),
        TerminalPanel(
          color: t.card,
          borderColor: t.line,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(10),
          child: Text(
            _effectiveTo == null
                ? '${l10n.silAgreementPeriod}: ${l10n.silAgreementNoPeriod}'
                : '${l10n.silAgreementPeriod}: '
                      '${silIsoDate(_effectiveFrom)} → ${silIsoDate(_effectiveTo!)}',
            style: t
                .mono(size: 11, weight: FontWeight.w700, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
        const SizedBox(height: BauhausDesign.space2),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _dateButton(
                  t: t,
                  label: l10n.silAgreementStartDate,
                  value: silIsoDate(_effectiveFrom),
                  onPressed: () async {
                    final picked = await showBauhausDatePicker(
                      context: context,
                      initialDate: _effectiveFrom,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _effectiveFrom = picked;
                        _starterLoaded = false;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: _dateButton(
                  t: t,
                  label: l10n.silAgreementEndDate,
                  value: _effectiveTo == null ? '—' : silIsoDate(_effectiveTo!),
                  onPressed: () async {
                    final picked = await showBauhausDatePicker(
                      context: context,
                      initialDate: _effectiveTo ?? _effectiveFrom,
                      firstDate: _effectiveFrom,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _effectiveTo = picked;
                        _starterLoaded = false;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        if (_effectiveTo != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _effectiveTo = null;
                _starterLoaded = false;
              }),
              child: Text(l10n.silAgreementNoPeriod),
            ),
          ),
        const SizedBox(height: BauhausDesign.space3),
        TerminalPanel(
          color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
          borderColor: t.orange,
          stripeColor: t.orange,
          padding: const EdgeInsets.all(10),
          child: Text(
            l10n.silAgreementPublicHolidayNote,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w600,
              color: t.text,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClausesStep(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.silAgreementClauseLibraryHint,
          style: t.mono(size: 10.5, color: t.muted, height: 1.35),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            BauhausActionButton(
              text: l10n.silClauseLibraryInsert,
              isSmall: true,
              isOutlined: true,
              onPressed: _insertFromLibrary,
            ),
            BauhausActionButton(
              text: l10n.silAgreementClauseState,
              isSmall: true,
              isOutlined: true,
              isLoading: _starterLoading,
              onPressed: _loadStarter,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_sections.isEmpty && !_starterLoading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: BauhausDesign.space3),
            child: Text(
              l10n.silAgreementStarterClauses,
              style: t.mono(size: 11, color: t.muted),
            ),
          ),
        for (var i = 0; i < _sections.length; i++)
          TerminalPanel(
            margin: const EdgeInsets.only(bottom: 10),
            color: t.card,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BauhausTextField(
                  controller: _sections[i].titleController,
                  label: l10n.silAgreementClauseTitle,
                ),
                const SizedBox(height: 6),
                BauhausTextField(
                  controller: _sections[i].bodyController,
                  label: l10n.silAgreementClauseBody,
                  maxLines: 4,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildReviewStep(TerminalThemeContext t, AppLocalizations l10n) {
    final preview = _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.silAgreementReviewHint,
                style: t.mono(size: 10.5, color: t.muted, height: 1.35),
              ),
            ),
            const SizedBox(width: 8),
            BauhausActionButton(
              text: l10n.silAgreementRecalc,
              isSmall: true,
              isOutlined: true,
              isLoading: _previewLoading,
              onPressed: _runPreview,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_previewLoading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: CircularProgressIndicator(color: t.lime, strokeWidth: 2),
            ),
          )
        else if (_previewError != null)
          TerminalNoticeBanner(message: _previewError!, isError: true)
        else if (preview != null) ...[
          TerminalPanel(
            color: t.card,
            borderColor: t.lime,
            borderWidth: 1.5,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _summaryRow(
                  t,
                  l10n.silAgreementWeeklyTotal,
                  '${preview.totals.weeklyHours.toStringAsFixed(1)} h · '
                  '\$${preview.totals.weeklyAmount.toStringAsFixed(2)}',
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementPeriodTotal,
                  '\$${preview.totals.periodAmount.toStringAsFixed(2)}',
                  highlight: true,
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementAnnualised,
                  '\$${preview.totals.annualisedAmount.toStringAsFixed(2)}',
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementBaselineAnnual,
                  '\$${preview.totals.baselineAnnualisedAmount.toStringAsFixed(2)}',
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementWeeks,
                  '${preview.totals.periodWeeks.toStringAsFixed(2)} '
                  '(${preview.totals.periodDays} d)',
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementYears,
                  preview.totals.years.toStringAsFixed(2),
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementHolidayRated,
                  '${preview.phOccurrences.length}',
                ),
                _summaryRow(
                  t,
                  l10n.silAgreementGstFree,
                  '\$${preview.totals.gstAmount.toStringAsFixed(2)}',
                ),
                if (preview.totals.boardAndLodgingWeekly > 0)
                  _summaryRow(
                    t,
                    l10n.silAgreementBoardContribution,
                    '\$${preview.totals.boardAndLodgingPeriod.toStringAsFixed(2)}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final line in preview.lines)
            TerminalPanel(
              margin: const EdgeInsets.only(bottom: 6),
              color: t.panel,
              borderColor: t.line,
              stripeColor: line.phOccurrences > 0 ? t.orange : t.cobalt,
              padding: const EdgeInsets.all(9),
              child: Text(
                '${line.supportNumber} · ${line.hoursPerWeek.toStringAsFixed(1)}h/wk · '
                '\$${line.periodAmount.toStringAsFixed(2)}'
                '${line.phOccurrences > 0 ? ' · ${l10n.silAgreementHolidayRated}: ${line.phOccurrences}' : ''}'
                '${line.phFallback && line.phOccurrences > 0 ? ' (${l10n.silAgreementPhFallback})' : ''}',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w600, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          for (final occurrence in preview.phOccurrences)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${occurrence.date} · ${occurrence.supportNumber} → '
                '${occurrence.phSupportNumber} '
                '\$${occurrence.phUnitPrice.toStringAsFixed(2)}',
                style: t
                    .mono(size: 10, weight: FontWeight.w600, color: t.orange)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _summaryRow(
    TerminalThemeContext t,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w600,
                color: t.muted,
              ),
            ),
          ),
          Text(
            value,
            style: t
                .mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: highlight ? t.lime : t.text,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Detail dialog
// ---------------------------------------------------------------------------

class _AgreementDetailDialog extends ConsumerStatefulWidget {
  const _AgreementDetailDialog({
    required this.agreement,
    required this.clientName,
  });

  final SILServiceAgreement agreement;
  final String clientName;

  @override
  ConsumerState<_AgreementDetailDialog> createState() =>
      _AgreementDetailDialogState();
}

class _AgreementDetailDialogState
    extends ConsumerState<_AgreementDetailDialog> {
  late SILServiceAgreement _agreement = widget.agreement;
  bool _busy = false;
  bool _sending = false;
  String? _error;

  Future<void> _sendForSignature() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _sending = true;
      _error = null;
    });
    final updated = await ref
        .read(silServiceAgreementsViewModelProvider.notifier)
        .sendForSignature(_agreement.id);
    if (!mounted) return;
    if (updated == null) {
      setState(() {
        _sending = false;
        _error =
            ref.read(silServiceAgreementsViewModelProvider).error ??
            l10n.silAgreementSendFailed;
      });
      return;
    }
    setState(() {
      _agreement = updated;
      _sending = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.silAgreementSentForSignature)));
  }

  Future<void> _sharePdf() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final file = await ServiceAgreementPdfService().generateAgreementPdf(
        agreement: _agreement,
        clientName: widget.clientName,
      );
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Service agreement ${_agreement.agreementNumber}',
          text: 'Service agreement ${_agreement.agreementNumber}',
          sharePositionOrigin: box != null
              ? box.localToGlobal(Offset.zero) & box.size
              : null,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silAgreementPdfShareFailed)));
    }
  }

  Future<void> _pickAndMarkExternallySigned() async {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: _agreement.signedByName);
    String role = _agreement.signedByRole;
    String? pickedPath;
    String? pickedName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final dt = TerminalTheme.forContext(dialogContext);
          return BauhausDialog(
            tone: BauhausDialogTone.info,
            icon: Icons.upload_file_outlined,
            title: Text(l10n.silAgreementSignExternallyTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.silAgreementSignExternallyHint,
                  style: dt.mono(size: 11, color: dt.muted, height: 1.35),
                ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausActionButton(
                  text: pickedPath == null
                      ? l10n.silAgreementAttachPdf
                      : '${l10n.silAgreementPdfAttached}: $pickedName',
                  icon: Icons.upload_file_outlined,
                  isOutlined: true,
                  isFullWidth: true,
                  onPressed: () async {
                    final result = await FilePicker.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['pdf'],
                    );
                    final file = result?.files.single;
                    if (file?.path != null) {
                      setDialogState(() {
                        pickedPath = file!.path;
                        pickedName = file.name;
                      });
                    }
                  },
                ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausTextField(
                  controller: nameController,
                  label: l10n.silAgreementSignatoryName,
                ),
                const SizedBox(height: BauhausDesign.space2),
                Wrap(
                  spacing: BauhausDesign.space2,
                  runSpacing: BauhausDesign.space2,
                  children: [
                    for (final r in const [
                      'participant',
                      'guardian',
                      'nominee',
                      'advocate',
                      'provider',
                    ])
                      BauhausChip(
                        label: r,
                        isSmall: true,
                        isSelected: role == r,
                        onTap: () => setDialogState(() => role = r),
                      ),
                  ],
                ),
              ],
            ),
            actions: [
              BauhausActionButton(
                text: l10n.cancel,
                variant: BauhausActionVariant.ghost,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              BauhausActionButton(
                text: l10n.save,
                onPressed: () {
                  if (pickedPath == null) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(l10n.silAgreementPdfRequired)),
                    );
                    return;
                  }
                  Navigator.of(dialogContext).pop(true);
                },
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true || pickedPath == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(silRepositoryProvider);
      final pdfUrl = await repo.uploadAgreementPdf(File(pickedPath!));
      final updated = await ref
          .read(silServiceAgreementsViewModelProvider.notifier)
          .markExternallySigned(_agreement.id, {
            'externalSignedPdfUrl': pdfUrl,
            'signedBy': nameController.text.trim(),
            'role': role,
          });
      if (!mounted) return;
      if (updated == null) {
        setState(() {
          _busy = false;
          _error =
              ref.read(silServiceAgreementsViewModelProvider).error ??
              l10n.silAgreementSaveFailed;
        });
      } else {
        setState(() {
          _agreement = updated;
          _busy = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.silAgreementAlreadySigned)));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = silErrorMessage(e);
      });
    }
  }

  Future<void> _openSignedPdf() async {
    final url = _agreement.externalSignedPdfUrl.isNotEmpty
        ? _agreement.externalSignedPdfUrl
        : _agreement.signedPdfUrl;
    if (url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final colorScheme = Theme.of(context).colorScheme;
    final calc = _agreement.calculation;
    final locked =
        _agreement.status == 'signed' ||
        _agreement.status == 'active' ||
        _agreement.status == 'expired' ||
        _agreement.status == 'terminated';
    final hasPdf =
        _agreement.externalSignedPdfUrl.isNotEmpty ||
        _agreement.signedPdfUrl.isNotEmpty;
    final headerFg = BauhausDesign.readableOnColor(colorScheme.primary);

    return BauhausDialog(
      tone: BauhausDialogTone.primary,
      icon: Icons.description_outlined,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.clientName),
          Text(
            '${_agreement.agreementNumber} · ${_agreement.status}',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: headerFg,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            TerminalNoticeBanner(message: _error!, isError: true),
            const SizedBox(height: 10),
          ],
          if (calc != null) ...[
            Text(
              l10n.silAgreementStepReview.toUpperCase(),
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: t.lime,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              stripeColor: _agreementAccent(t, _agreement),
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LedgerRow(
                    t: t,
                    label: l10n.silAgreementWeeklyTotal,
                    value: '\$${calc.totals.weeklyAmount.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 4),
                  _LedgerRow(
                    t: t,
                    label: l10n.silAgreementPeriodTotal,
                    value: '\$${calc.totals.periodAmount.toStringAsFixed(2)}',
                    valueColor: t.lime,
                  ),
                  const SizedBox(height: 4),
                  _LedgerRow(
                    t: t,
                    label: l10n.silAgreementAnnualised,
                    value:
                        '\$${calc.totals.annualisedAmount.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 4),
                  _LedgerRow(
                    t: t,
                    label:
                        '${l10n.silAgreementWeeks} · ${l10n.silAgreementYears}',
                    value:
                        '${calc.totals.periodWeeks.toStringAsFixed(2)} · '
                        '${calc.totals.years.toStringAsFixed(2)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final line in calc.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${line.supportNumber} · '
                  '${line.hoursPerWeek.toStringAsFixed(1)}h/wk · '
                  '\$${line.periodAmount.toStringAsFixed(2)}'
                  '${line.phOccurrences > 0 ? ' · PH ${line.phOccurrences}' : ''}',
                  style: t
                      .mono(size: 10.5, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            if (calc.phOccurrences.isNotEmpty) ...[
              const SizedBox(height: 10),
              TerminalPanel(
                color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
                borderColor: t.orange,
                stripeColor: t.orange,
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.silAgreementHolidayRated} (${calc.phOccurrences.length})',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.orange,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final o in calc.phOccurrences)
                      Text(
                        '${o.date} · ${o.supportNumber} → ${o.phSupportNumber} '
                        '(\$${o.phUnitPrice.toStringAsFixed(2)}'
                        '${o.phFallback ? ', ${l10n.silAgreementPhFallback}' : ''})',
                        style: t
                            .mono(
                              size: 10,
                              weight: FontWeight.w600,
                              color: t.text,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
          ],
          if (_agreement.sections.isNotEmpty) ...[
            Text(
              l10n.silAgreementStepClauses.toUpperCase(),
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: t.lime,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            for (final section in _agreement.sections)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 10),
                  childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(
                    section.title.isEmpty ? section.key : section.title,
                    style: t.display(
                      size: 13,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        section.body,
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
          if (_agreement.history.isNotEmpty) ...[
            Text(
              l10n.silAgreementHistory.toUpperCase(),
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: t.muted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            for (final entry in _agreement.history)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${entry.at?.split('T').first ?? ''} · ${entry.action}'
                  '${_safeActorName(entry.by).isEmpty ? '' : ' · ${_safeActorName(entry.by)}'}',
                  style: t
                      .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
          ],
        ],
      ),
      actions: [
        BauhausActionButton(
          text: l10n.silAgreementSharePdf,
          isOutlined: locked,
          onPressed: _sharePdf,
        ),
        if (hasPdf)
          BauhausActionButton(
            text: l10n.silAgreementSignedPdf,
            isOutlined: true,
            onPressed: _openSignedPdf,
          ),
        if (!locked)
          BauhausActionButton(
            text: l10n.silAgreementSendForSignature,
            isOutlined: true,
            isLoading: _sending,
            onPressed: _agreement.status == 'pending_signature'
                ? null
                : _sendForSignature,
          ),
        if (!locked)
          BauhausActionButton(
            text: l10n.silAgreementSignExternally,
            isOutlined: true,
            isLoading: _busy,
            onPressed: _pickAndMarkExternallySigned,
          ),
        BauhausActionButton(
          text: l10n.silAgreementClose,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
