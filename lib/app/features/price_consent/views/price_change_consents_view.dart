import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import '../models/price_consent_state.dart';
import '../viewmodels/price_consent_view_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Admin surface for NDIA price-change consents: campaigns participants
/// must agree to before new prices apply to their supports.
///
/// Reached from the admin dashboard Command Desk → "Price Change Consents".
/// Org-scoped server-side; this screen only renders the caller's org data.
class PriceChangeConsentsView extends ConsumerStatefulWidget {
  const PriceChangeConsentsView({super.key});

  @override
  ConsumerState<PriceChangeConsentsView> createState() =>
      _PriceChangeConsentsViewState();
}

class _PriceChangeConsentsViewState
    extends ConsumerState<PriceChangeConsentsView> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(priceConsentViewModelProvider);

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(
          l10n.priceConsentsTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: cs.onPrimary,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            onPressed: () => _openCreateSheet(context),
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.priceConsentsNew,
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.error != null)
            Container(
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                border: Border.all(color: cs.onErrorContainer, width: 2),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: cs.onErrorContainer,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.error!,
                      style: TextStyle(
                        color: cs.onErrorContainer,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      ref.read(priceConsentViewModelProvider.notifier)
                        ..clearError()
                        ..loadCampaigns();
                    },
                    child: Text(
                      l10n.priceConsentsRetry,
                      style: TextStyle(
                        color: cs.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: state.isLoading && state.campaigns.isEmpty
                ? const BauhausLoadingState()
                : state.campaigns.isEmpty
                ? RefreshIndicator(
                    onRefresh: () => ref
                        .read(priceConsentViewModelProvider.notifier)
                        .loadCampaigns(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        BauhausEmptyState(
                          title: l10n.priceConsentsTitle,
                          message: l10n.priceConsentsNone,
                          icon: Icons.rule_rounded,
                          actionLabel: l10n.priceConsentsNew,
                          onAction: () => _openCreateSheet(context),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => ref
                        .read(priceConsentViewModelProvider.notifier)
                        .loadCampaigns(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: state.campaigns.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => index == 0
                          ? _ConsentTelemetry(campaigns: state.campaigns)
                          : _CampaignCard(
                              campaign: state.campaigns[index - 1],
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PriceChangeCampaignDetailView(
                                    campaignId: state.campaigns[index - 1].id,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreateSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: const _CreateCampaignSheet(),
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final PriceChangeCampaignItem campaign;
  final VoidCallback onTap;
  const _CampaignCard({required this.campaign, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final s = campaign.consentSummary;
    return Material(
      color: cs.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: cs.outline)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: cs.surfaceContainerHighest,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: cs.outline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        campaign.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerminalTheme.mono(
                          size: 12,
                          weight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                    ),
                    _StatusChip(status: campaign.status),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.priceConsentsEffective}: '
                            '${campaign.effectiveDate != null ? DateFormat.yMMMd().format(campaign.effectiveDate!.toLocal()).toUpperCase() : '—'}',
                            style: TerminalTheme.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'CONSENTED ${s.consented}  •  DECLINED ${s.declined}  •  PENDING ${s.pending}  •  TOTAL ${s.total}',
                            style: TerminalTheme.mono(
                              size: 10,
                              weight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: cs.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConsentTelemetry extends StatelessWidget {
  final List<PriceChangeCampaignItem> campaigns;
  const _ConsentTelemetry({required this.campaigns});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pending = campaigns.fold<int>(
      0,
      (sum, c) => sum + c.consentSummary.pending,
    );
    final dates = campaigns
        .map((c) => c.effectiveDate)
        .whereType<DateTime>()
        .toList();
    dates.sort();
    final effective = dates.isEmpty
        ? '—'
        : DateFormat('dd MMM yyyy').format(dates.first.toLocal()).toUpperCase();
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: cs.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: cs.outline)),
            ),
            child: Text(
              'CONSENT TELEMETRY',
              style: TerminalTheme.mono(
                size: 11,
                weight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: _tile(context, 'PENDING', '$pending')),
                const SizedBox(width: 8),
                Expanded(
                  child: _tile(context, 'CAMPAIGNS', '${campaigns.length}'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tile(
                    context,
                    'EFFECTIVE',
                    effective,
                    highlight: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    String label,
    String value, {
    bool highlight = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: highlight ? cs.primary : cs.outline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TerminalTheme.mono(
              size: 10,
              weight: FontWeight.w700,
              color: highlight ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerminalTheme.mono(
              size: 16,
              weight: FontWeight.w700,
              color: highlight ? cs.primary : cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (label, variant) = switch (status) {
      'draft' => (l10n.priceConsentsStatusDraft, BauhausChipVariant.warning),
      'sent' => (l10n.priceConsentsStatusSent, BauhausChipVariant.success),
      'closed' => (l10n.priceConsentsStatusClosed, BauhausChipVariant.neutral),
      _ => (status, BauhausChipVariant.neutral),
    };
    return BauhausChip(
      label: label,
      variant: variant,
      size: BauhausChipSize.small,
    );
  }
}

/// New-campaign form (draft). Participants are frozen server-side to the
/// org's active clients unless the API caller restricts them.
class _CreateCampaignSheet extends ConsumerStatefulWidget {
  const _CreateCampaignSheet();

  @override
  ConsumerState<_CreateCampaignSheet> createState() =>
      _CreateCampaignSheetState();
}

class _CreateCampaignSheetState extends ConsumerState<_CreateCampaignSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _itemsController = TextEditingController();
  DateTime? _effectiveDate;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _itemsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: _effectiveDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _effectiveDate = picked);
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    if (title.length < 3) {
      _snack(l10n.priceConsentsValidationTitle, error: true);
      return;
    }
    if (description.length < 10) {
      _snack(l10n.priceConsentsValidationDescription, error: true);
      return;
    }
    if (_effectiveDate == null) {
      _snack(l10n.priceConsentsValidationDate, error: true);
      return;
    }
    final items = _itemsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final id = await ref
        .read(priceConsentViewModelProvider.notifier)
        .createCampaign(
          title: title,
          description: description,
          effectiveDate: _effectiveDate!,
          supportItemNumbers: items,
        );
    if (!mounted) return;
    if (id == null) {
      final error = ref.read(priceConsentViewModelProvider).error;
      _snack(error ?? l10n.priceConsentsCreateFailed, error: true);
    } else {
      _snack(l10n.priceConsentsCreated);
      Navigator.of(context).pop();
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(priceConsentViewModelProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BauhausSectionHeader(title: l10n.priceConsentsNew),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _titleController,
            label: l10n.priceConsentsNewTitle,
            hintText: l10n.priceConsentsNewTitleHint,
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _descriptionController,
            maxLines: 3,
            label: l10n.priceConsentsNewDescription,
            hintText: l10n.priceConsentsNewDescriptionHint,
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _itemsController,
            label: l10n.priceConsentsNewItems,
            hintText: l10n.priceConsentsNewItemsHint,
          ),
          const SizedBox(height: 12),
          _label(l10n.payrollEffectiveDate),
          BauhausActionButton(
            text: _effectiveDate != null
                ? DateFormat.yMMMd().format(_effectiveDate!)
                : l10n.priceConsentsPickDate,
            icon: Icons.event_rounded,
            isOutlined: true,
            isFullWidth: true,
            onPressed: _pickDate,
          ),
          const SizedBox(height: 20),
          BauhausActionButton(
            text: l10n.priceConsentsCreateDraft,
            variant: BauhausActionVariant.primary,
            isFullWidth: true,
            isLoading: state.isMutating,
            onPressed: state.isMutating ? null : _create,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: TerminalTheme.neoMonoStyle(
        context,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
      ),
    ),
  );
}

/// Campaign detail: audit header, lifecycle actions, per-participant
/// consents with the admin-recorded consent dialog.
class PriceChangeCampaignDetailView extends ConsumerStatefulWidget {
  final String campaignId;
  const PriceChangeCampaignDetailView({super.key, required this.campaignId});

  @override
  ConsumerState<PriceChangeCampaignDetailView> createState() =>
      _PriceChangeCampaignDetailViewState();
}

class _PriceChangeCampaignDetailViewState
    extends ConsumerState<PriceChangeCampaignDetailView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(priceConsentViewModelProvider.notifier)
            .loadDetail(widget.campaignId);
      }
    });
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context)!;
    final error = await ref
        .read(priceConsentViewModelProvider.notifier)
        .send(widget.campaignId);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error ?? l10n.priceConsentsSent)));
  }

  Future<void> _remind() async {
    final l10n = AppLocalizations.of(context)!;
    final error = await ref
        .read(priceConsentViewModelProvider.notifier)
        .remind(widget.campaignId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? l10n.priceConsentsReminded)),
    );
  }

  Future<void> _close() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.priceConsentsClose),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BauhausTextField(
              controller: controller,
              maxLines: 3,
              label: l10n.priceConsentsCloseReason,
              hintText: l10n.priceConsentsCloseReasonHint,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          BauhausActionButton(
            text: l10n.priceConsentsClose,
            variant: BauhausActionVariant.danger,
            isSmall: true,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    if (reason == null || reason.trim().length < 10 || !mounted) return;
    final error = await ref
        .read(priceConsentViewModelProvider.notifier)
        .close(widget.campaignId, reason.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error ?? l10n.priceConsentsClosed)));
  }

  Future<void> _record(ConsentRow row) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _RecordConsentDialog(row: row),
    );
    if (saved == true && mounted) {
      ref
          .read(priceConsentViewModelProvider.notifier)
          .loadDetail(widget.campaignId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(priceConsentViewModelProvider);
    final detail = state.detail;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(
          detail?.campaign.title ?? l10n.priceConsentsTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: cs.onPrimary,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        scrolledUnderElevation: 0,
      ),
      body: state.detailLoading && detail == null
          ? const BauhausLoadingState()
          : detail == null
          ? BauhausErrorState(
              onRetry: () => ref
                  .read(priceConsentViewModelProvider.notifier)
                  .loadDetail(widget.campaignId),
              retryText: l10n.priceConsentsRetry,
            )
          : RefreshIndicator(
              onRefresh: () => ref
                  .read(priceConsentViewModelProvider.notifier)
                  .loadDetail(widget.campaignId),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  BauhausCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _StatusChip(status: detail.campaign.status),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                detail.campaign.title,
                                style: TerminalTheme.textTheme(context)
                                    .titleMedium
                                    ?.copyWith(
                                      color: cs.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          detail.campaign.description,
                          style: TerminalTheme.textTheme(
                            context,
                          ).bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.priceConsentsEffective}: '
                          '${detail.campaign.effectiveDate != null ? DateFormat.yMMMd().format(detail.campaign.effectiveDate!.toLocal()) : '—'}'
                          '${detail.campaign.supportItemNumbers.isNotEmpty ? '  •  ${l10n.priceConsentsItems}: ${detail.campaign.supportItemNumbers.join(', ')}' : ''}',
                          style: TerminalTheme.neoMonoStyle(
                            context,
                            color: cs.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (detail.campaign.status == 'draft')
                        BauhausActionButton(
                          text: l10n.priceConsentsSend,
                          icon: Icons.send_rounded,
                          variant: BauhausActionVariant.primary,
                          isLoading: state.isMutating,
                          onPressed: state.isMutating ? null : _send,
                        ),
                      if (detail.campaign.status == 'sent')
                        BauhausActionButton(
                          text: l10n.priceConsentsRemind,
                          icon: Icons.notifications_active_rounded,
                          isOutlined: true,
                          isLoading: state.isMutating,
                          onPressed: state.isMutating ? null : _remind,
                        ),
                      if (detail.campaign.status != 'closed')
                        BauhausActionButton(
                          text: l10n.priceConsentsClose,
                          icon: Icons.lock_rounded,
                          isOutlined: true,
                          onPressed: _close,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  BauhausSectionHeader(
                    title:
                        '${l10n.priceConsentsDetail} (${detail.consents.length})',
                  ),
                  const SizedBox(height: 8),
                  ...detail.consents.map(
                    (row) => _ConsentRowCard(
                      row: row,
                      onRecord:
                          row.status == 'pending' || row.status == 'no_response'
                          ? () => _record(row)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}

class _ConsentRowCard extends StatelessWidget {
  final ConsentRow row;
  final VoidCallback? onRecord;
  const _ConsentRowCard({required this.row, this.onRecord});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final (label, fg, bg) = switch (row.status) {
      'consented' => (
        l10n.priceConsentsAgreed.toUpperCase(),
        cs.onPrimary,
        cs.primary,
      ),
      'declined' => (
        l10n.priceConsentsDeclined.toUpperCase(),
        cs.onError,
        cs.error,
      ),
      'no_response' => (
        l10n.priceConsentsNoResponse.toUpperCase(),
        cs.onSurfaceVariant,
        cs.surfaceContainerHighest,
      ),
      _ => (
        l10n.priceConsentsPending.toUpperCase(),
        cs.onTertiary,
        cs.tertiary,
      ),
    };
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outline),
      ),
      margin: const EdgeInsets.only(bottom: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: bg),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // Name (first + last) only — never ids or emails.
                            (row.clientName ??
                                    l10n.priceConsentsUnknownParticipant)
                                .toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalTheme.display(
                              size: 14,
                              weight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (row.method != null) row.method!,
                              if (row.recordedBy?.name != null)
                                row.recordedBy!.name!,
                              if (row.respondedAt != null)
                                DateFormat.yMMMd().add_jm().format(
                                  row.respondedAt!.toLocal(),
                                ),
                            ].where((s) => s.isNotEmpty).join('  •  '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalTheme.mono(
                              size: 10,
                              weight: FontWeight.w500,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (row.evidenceNote != null &&
                              row.evidenceNote!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              row.evidenceNote!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TerminalTheme.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: cs.onSurfaceVariant.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          color: bg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            label,
                            style: TerminalTheme.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ),
                        if (onRecord != null) ...[
                          const SizedBox(height: 6),
                          Material(
                            color: cs.surfaceContainerHighest,
                            child: InkWell(
                              onTap: onRecord,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: cs.outline),
                                ),
                                child: Text(
                                  l10n.priceConsentsRecord.toUpperCase(),
                                  style: TerminalTheme.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Admin-recorded consent: status + method + REQUIRED evidence note.
class _RecordConsentDialog extends ConsumerStatefulWidget {
  final ConsentRow row;
  const _RecordConsentDialog({required this.row});

  @override
  ConsumerState<_RecordConsentDialog> createState() =>
      _RecordConsentDialogState();
}

class _RecordConsentDialogState extends ConsumerState<_RecordConsentDialog> {
  final _evidenceController = TextEditingController();
  String _status = 'consented';
  String _method = 'admin_recorded';

  static const _statuses = ['consented', 'declined', 'no_response'];
  static const _methods = ['admin_recorded', 'paper', 'email', 'phone'];

  @override
  void dispose() {
    _evidenceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final evidence = _evidenceController.text.trim();
    if (_method == 'admin_recorded' && evidence.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.priceConsentsValidationEvidence)),
      );
      return;
    }
    final error = await ref
        .read(priceConsentViewModelProvider.notifier)
        .recordConsent(
          campaignId:
              ref.read(priceConsentViewModelProvider).detail?.campaign.id ?? '',
          clientId: widget.row.clientId,
          status: _status,
          method: _method,
          evidenceNote: evidence,
        );
    if (!mounted) return;
    Navigator.of(context).pop(error == null);
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(priceConsentViewModelProvider);
    return AlertDialog(
      title: Text(l10n.priceConsentsRecordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            children: _statuses
                .map(
                  (s) => BauhausChip(
                    label: switch (s) {
                      'consented' => l10n.priceConsentsAgreed,
                      'declined' => l10n.priceConsentsDeclined,
                      _ => l10n.priceConsentsNoResponse,
                    },
                    isSelected: _status == s,
                    onTap: () => setState(() => _status = s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: _methods
                .map(
                  (m) => BauhausChip(
                    label: switch (m) {
                      'admin_recorded' => l10n.priceConsentsMethodAdmin,
                      'paper' => l10n.priceConsentsMethodPaper,
                      'email' => l10n.priceConsentsMethodEmail,
                      _ => l10n.priceConsentsMethodPhone,
                    },
                    isSelected: _method == m,
                    onTap: () => setState(() => _method = m),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _evidenceController,
            maxLines: 2,
            label: l10n.priceConsentsEvidence,
            hintText: l10n.priceConsentsEvidenceHint,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        BauhausActionButton(
          text: l10n.priceConsentsSave,
          variant: BauhausActionVariant.primary,
          isSmall: true,
          isLoading: state.isMutating,
          onPressed: state.isMutating ? null : _save,
        ),
      ],
    );
  }
}
