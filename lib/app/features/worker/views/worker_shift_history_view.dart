import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/analytics/theme/bauhaus_theme.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/features/worker/repositories/worker_repository.dart';
import 'package:carenest/app/features/worker/views/widgets/worker_shift_card.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class WorkerShiftHistoryView extends ConsumerStatefulWidget {
  const WorkerShiftHistoryView({super.key});

  @override
  ConsumerState<WorkerShiftHistoryView> createState() =>
      _WorkerShiftHistoryViewState();
}

class _WorkerShiftHistoryViewState
    extends ConsumerState<WorkerShiftHistoryView> {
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
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.workerShiftHistoryTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: colorScheme.onSurface, width: 2),
        ),
        iconTheme: IconThemeData(color: colorScheme.onPrimary),
        actions: [
          IconButton(
            onPressed: _loadHistory,
            icon: Icon(Icons.refresh, color: colorScheme.onPrimary),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFilterChip(l10n.timeRangeLast7Days, 7),
                _buildFilterChip(l10n.timeRangeLast30Days, 30),
                _buildFilterChip(l10n.timeRangeLast90Days, 90),
                _buildFilterChip(l10n.allFilter, null),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _historyState.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: BauhausTheme.blue),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.failedToLoadShifts,
                        style: BauhausTheme.bodyStyle.copyWith(
                          color: colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loadHistory,
                        child: Text(AppLocalizations.of(context)!.retryButton),
                      ),
                    ],
                  ),
                ),
              ),
              data: (history) {
                if (history.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BauhausTheme.blockDecorationFor(context),
                        child: Text(
                          l10n.noHistorySubtitle,
                          style: BauhausTheme.bodyStyle.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: history.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) =>
                      WorkerShiftCard(shift: history[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int? days) {
    final isSelected = _selectedDays == days;
    final colorScheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(
        label,
        style: BauhausTheme.bodyStyle.copyWith(
          color: isSelected
              ? colorScheme.onInverseSurface
              : colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => _setFilter(days),
      selectedColor: colorScheme.inverseSurface,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
        side: BorderSide(color: colorScheme.outline, width: 1.5),
      ),
    );
  }
}
