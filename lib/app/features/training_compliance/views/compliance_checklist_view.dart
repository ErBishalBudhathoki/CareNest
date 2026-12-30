import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/training_compliance/models/compliance_checklist.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _ComplianceChecklistViewBody extends ConsumerStatefulWidget {
  const _ComplianceChecklistViewBody();

  @override
  ConsumerState<_ComplianceChecklistViewBody> createState() =>
      _ComplianceChecklistViewState();
}

class _ComplianceChecklistViewState
    extends ConsumerState<_ComplianceChecklistViewBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(complianceViewModelProvider.notifier).loadChecklists();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(complianceViewModelProvider);
    final checklists = state.checklists;
    final completedLists = checklists
        .where((c) => c.userStatus?.isCompleted ?? false)
        .length;
    final totalLists = checklists.length;
    final overallRatio = totalLists > 0 ? completedLists / totalLists : 0.0;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.complianceChecklistsTitle,
        subtitle: 'NDIS // CHECKLISTS',
      ),
      body: state.isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : checklists.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TerminalPanel(
                  borderWidth: 1.5,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fact_check_outlined, size: 32, color: t.muted),
                      const SizedBox(height: 10),
                      Text(
                        l10n.noChecklistsMessage,
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                TerminalContextBanner(
                  label: 'OVERALL COMPLIANCE',
                  title:
                      '$completedLists / $totalLists ITEMS • ${(overallRatio * 100).round()}%',
                  accent: completedLists == totalLists ? t.lime : t.orange,
                  footer: TerminalProgressBar(
                    value: overallRatio,
                    color: completedLists == totalLists ? t.lime : t.orange,
                    height: 8,
                  ),
                ),
                const SizedBox(height: 16),
                TerminalSectionBar(
                  title: 'NDIS WORKER REQUIREMENTS',
                  trailing: '$totalLists LISTS',
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < checklists.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _buildChecklistCard(context, t, l10n, checklists[i]),
                ],
              ],
            ),
    );
  }

  Widget _buildChecklistCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    ComplianceChecklist checklist,
  ) {
    final isCompleted = checklist.userStatus?.isCompleted ?? false;
    final totalItems = checklist.items.length;
    final completedItems =
        checklist.userStatus?.itemsStatus.values.where((v) => v).length ?? 0;
    final ratio = totalItems > 0 ? completedItems / totalItems : 0.0;
    final accent = isCompleted ? t.lime : t.orange;

    return TerminalPanel(
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  checklist.title,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: isCompleted ? 'COMPLETED' : 'PENDING',
                color: accent,
                filled: isCompleted,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            checklist.description,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$completedItems / $totalItems ITEMS',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(value: ratio, color: accent, height: 7),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: isCompleted ? l10n.viewButton : l10n.startChecklistButton,
            background: isCompleted ? t.cobalt : t.lime,
            height: 42,
            uppercase: false,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChecklistDetailView(checklist: checklist),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChecklistDetailViewBody extends ConsumerStatefulWidget {
  final ComplianceChecklist checklist;

  const _ChecklistDetailViewBody({required this.checklist});

  @override
  ConsumerState<_ChecklistDetailViewBody> createState() =>
      _ChecklistDetailViewState();
}

class _ChecklistDetailViewState
    extends ConsumerState<_ChecklistDetailViewBody> {
  late Map<String, bool> _itemsStatus;

  @override
  void initState() {
    super.initState();
    _itemsStatus = Map.from(widget.checklist.userStatus?.itemsStatus ?? {});
    // Initialize missing items as false
    for (var item in widget.checklist.items) {
      if (!_itemsStatus.containsKey(item.id ?? item.text)) {
        _itemsStatus[item.id ?? item.text] = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final totalItems = widget.checklist.items.length;
    final checkedCount = widget.checklist.items
        .where((item) => _itemsStatus[item.id ?? item.text] ?? false)
        .length;
    final ratio = totalItems > 0 ? checkedCount / totalItems : 0.0;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: widget.checklist.title,
        subtitle: 'CHECKLIST // AUDIT',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: TerminalContextBanner(
              label: 'OVERALL COMPLIANCE',
              title: '$checkedCount / $totalItems • ${(ratio * 100).round()}%',
              accent: checkedCount == totalItems && totalItems > 0
                  ? t.lime
                  : t.orange,
              footer: TerminalProgressBar(
                value: ratio,
                color: checkedCount == totalItems && totalItems > 0
                    ? t.lime
                    : t.orange,
                height: 8,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: widget.checklist.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = widget.checklist.items[index];
                final itemId = item.id ?? item.text;
                final isChecked = _itemsStatus[itemId] ?? false;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _itemsStatus[itemId] = !isChecked;
                      });
                    },
                    child: TerminalPanel(
                      color: t.card,
                      borderColor: isChecked ? t.lime : t.line,
                      borderWidth: 1.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Semantics(
                            checked: isChecked,
                            child: Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isChecked ? t.lime : Colors.transparent,
                                border: Border.all(
                                  color: isChecked ? t.lime : t.orange,
                                  width: 2,
                                ),
                              ),
                              child: isChecked
                                  ? Icon(
                                      Icons.check,
                                      size: 16,
                                      color: terminalInkOn(t.lime),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.text,
                                  style: t.display(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                    color: t.text,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                TerminalStatusChip(
                                  label: isChecked
                                      ? 'COMPLETED'
                                      : (item.isRequired
                                            ? 'REQUIRED'
                                            : 'OPTIONAL'),
                                  color: isChecked
                                      ? t.lime
                                      : (item.isRequired ? t.orange : t.muted),
                                  filled: isChecked,
                                  fontSize: 9,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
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
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.saveProgressButton,
          uppercase: false,
          onPressed: () async {
            final isCompleted = widget.checklist.items.every((item) {
              final itemId = item.id ?? item.text;
              return !item.isRequired || (_itemsStatus[itemId] ?? false);
            });

            final messenger = ScaffoldMessenger.of(context);
            final navigator = Navigator.of(context);
            final saved = await ref
                .read(complianceViewModelProvider.notifier)
                .updateChecklistStatus(
                  widget.checklist.id!,
                  _itemsStatus,
                  isCompleted,
                );
            // B47: confirm the save instead of closing silently; stay open on failure.
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  saved
                      ? l10n.checklistProgressSaved
                      : l10n.checklistProgressSaveFailed,
                ),
              ),
            );
            if (saved && mounted) navigator.pop();
          },
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ComplianceChecklistView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ComplianceChecklistView extends StatelessWidget {
  const ComplianceChecklistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _ComplianceChecklistViewBody(),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ChecklistDetailView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ChecklistDetailView extends StatelessWidget {
  final ComplianceChecklist checklist;

  const ChecklistDetailView({super.key, required this.checklist});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ChecklistDetailViewBody(checklist: checklist),
    );
  }
}
