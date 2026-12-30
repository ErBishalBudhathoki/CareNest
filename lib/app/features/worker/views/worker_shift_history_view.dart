import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/features/worker/repositories/worker_repository.dart';
import 'package:carenest/app/features/worker/views/widgets/worker_shift_card.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkerShiftHistoryView extends ConsumerStatefulWidget {
  const WorkerShiftHistoryView({super.key});

  @override
  ConsumerState<WorkerShiftHistoryView> createState() =>
      _WorkerShiftHistoryViewState();
}

class _WorkerShiftHistoryViewState
    extends ConsumerState<WorkerShiftHistoryView> {
  static const List<int?> _filterDays = [7, 30, 90, null];

  AsyncValue<List<ShiftModel>> _historyState = const AsyncValue.loading();
  int? _selectedDays;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _historyState = const AsyncValue.loading();
    });

    try {
      final repo = ref.read(workerRepositoryProvider);
      final data = await repo.getShiftHistory(days: _selectedDays, limit: 300);
      if (!mounted) return;
      setState(() {
        _historyState = AsyncValue.data(data);
      });
    } catch (error, stack) {
      if (!mounted) return;
      setState(() {
        _historyState = AsyncValue.error(error, stack);
      });
    }
  }

  void _setFilter(int? days) {
    if (_selectedDays == days) return;
    setState(() {
      _selectedDays = days;
    });
    _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          final t = TerminalTheme.forContext(context);
          final loadedShifts = _historyState.value;
          final shiftCount = loadedShifts?.length;
          final totalHours = loadedShifts?.fold<double>(
            0,
            (sum, s) => sum + (s.durationHours > 0 ? s.durationHours : 0),
          );
          final crisisCount = loadedShifts
              ?.where((s) => s.isIrregularSil)
              .length;
          final selectedIndex = _filterDays.indexOf(_selectedDays);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.workerShiftHistoryTitle,
              subtitle: 'SHIFT ARCHIVE',
              actions: [
                IconButton(
                  onPressed: _loadHistory,
                  icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'SHIFTS',
                              value: shiftCount != null
                                  ? shiftCount.toString()
                                  : '--',
                              accent: t.lime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'HOURS',
                              value: totalHours != null
                                  ? '${totalHours.toStringAsFixed(1)}h'
                                  : '--',
                              accent: t.cobalt,
                              valueColor: totalHours != null ? t.lime : t.muted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'CRISIS',
                              value: crisisCount != null
                                  ? crisisCount.toString()
                                  : '--',
                              accent: (crisisCount ?? 0) > 0
                                  ? t.orange
                                  : t.line,
                              valueColor: (crisisCount ?? 0) > 0
                                  ? t.orange
                                  : t.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TerminalFilterBar(
                        labels: [
                          l10n.timeRangeLast7Days,
                          l10n.timeRangeLast30Days,
                          l10n.timeRangeLast90Days,
                          l10n.allFilter,
                        ],
                        selectedIndex: selectedIndex < 0 ? 3 : selectedIndex,
                        onSelected: (index) => _setFilter(_filterDays[index]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _historyState.when(
                    loading: () => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: t.lime,
                            strokeWidth: 2.5,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'LOADING SHIFTS...',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TerminalNoticeBanner(
                              message: l10n.failedToLoadShifts,
                              isError: true,
                            ),
                            const SizedBox(height: 14),
                            TerminalActionButton(
                              label: l10n.retryButton,
                              icon: Icons.refresh,
                              onPressed: _loadHistory,
                              expand: false,
                              uppercase: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (history) {
                      if (history.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: TerminalPanel(
                              color: t.card,
                              borderColor: t.line,
                              borderWidth: 1.5,
                              stripeColor: t.muted,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.history, color: t.muted, size: 28),
                                  const SizedBox(height: 10),
                                  Text(
                                    l10n.noHistorySubtitle,
                                    style: t.mono(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: t.text,
                                      height: 1.4,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return RefreshIndicator(
                        color: t.lime,
                        backgroundColor: t.panel,
                        onRefresh: _loadHistory,
                        child: ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16 + MediaQuery.of(context).padding.bottom,
                          ),
                          itemCount: history.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            if (index == 0) {
                              return TerminalSectionBar(
                                title: 'SHIFT LOG',
                                trailing:
                                    '${history.length.toString().padLeft(2, '0')} ITEMS',
                                accent: t.lime,
                              );
                            }
                            return WorkerShiftCard(shift: history[index - 1]);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
