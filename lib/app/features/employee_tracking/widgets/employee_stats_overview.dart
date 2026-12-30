import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../models/employee_tracking_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class EmployeeStatsOverview extends StatelessWidget {
  final Map<String, int> stats;
  final VoidCallback? onRefresh;
  final bool isLoading;

  const EmployeeStatsOverview({
    super.key,
    required this.stats,
    this.onRefresh,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = stats['total'] ?? 0;
    final active = stats['active'] ?? 0;
    final onBreak = stats['onBreak'] ?? 0;
    final offline = stats['offline'] ?? 0;

    return Container(
      margin: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'EMPLOYEE OVERVIEW',
                        style: TerminalTheme.textTheme(context).headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              letterSpacing: 0.6,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BauhausDesign.space2,
                        vertical: BauhausDesign.space1,
                      ),
                      decoration: BoxDecoration(
                        color: TerminalTheme.tertiaryFor(context),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                          width: 2,
                        ),
                        boxShadow: const [],
                      ),
                      child: Text(
                        isLoading ? 'SYNCING' : 'LIVE',
                        style: TerminalTheme.textTheme(context).labelSmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onError,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    if (onRefresh != null) ...[
                      const SizedBox(width: BauhausDesign.space2),
                      BauhausActionButton(
                        onPressed: isLoading ? null : onRefresh,
                        icon: Icons.refresh,
                        variant: BauhausActionVariant.ghost,
                        isLoading: isLoading,
                        isSmall: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: BauhausDesign.space3),
                Text(
                  'TOTAL HEADCOUNT',
                  style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    total.toString(),
                    style: TerminalTheme.textTheme(context).displayMedium
                        ?.copyWith(
                          color: TerminalTheme.primaryFor(context),
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.08, end: 0),
          const SizedBox(height: BauhausDesign.space4),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 360;
              final tileWidth = isNarrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - BauhausDesign.space4) / 2;

              return Wrap(
                spacing: BauhausDesign.space4,
                runSpacing: BauhausDesign.space4,
                children: [
                  _NeoStatTile(
                    width: tileWidth,
                    label: 'Active',
                    value: active.toString(),
                    icon: Icons.work,
                    accentColor: TerminalTheme.primaryFor(context),
                  ),
                  _NeoStatTile(
                    width: tileWidth,
                    label: 'On Break',
                    value: onBreak.toString(),
                    icon: Icons.coffee,
                    accentColor: TerminalTheme.tertiaryFor(context),
                  ),
                  _NeoStatTile(
                    width: tileWidth,
                    label: 'Offline',
                    value: offline.toString(),
                    icon: Icons.offline_bolt,
                    accentColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  _NeoStatTile(
                    width: tileWidth,
                    label: 'Total',
                    value: total.toString(),
                    icon: Icons.people,
                    accentColor: TerminalTheme.primaryFor(context),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06, end: 0);
            },
          ),
          const SizedBox(height: BauhausDesign.space4),
          _NeoStatusStrip(
            total: total,
            active: active,
            onBreak: onBreak,
            offline: offline,
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06, end: 0),
        ],
      ),
    );
  }
}

class _NeoStatTile extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;

  const _NeoStatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          boxShadow: const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space1),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
              child: Icon(icon, size: 16, color: accentColor),
            ),
            const SizedBox(height: BauhausDesign.space2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TerminalTheme.textTheme(
                  context,
                ).headlineLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: BauhausDesign.space1),
            Text(
              label.toUpperCase(),
              style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeoStatusStrip extends StatelessWidget {
  final int total;
  final int active;
  final int onBreak;
  final int offline;

  const _NeoStatusStrip({
    required this.total,
    required this.active,
    required this.onBreak,
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    if (total <= 0) {
      return Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          boxShadow: const [],
        ),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
            ),
            const SizedBox(width: BauhausDesign.space2),
            Expanded(
              child: Text(
                'No employee activity yet',
                style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    int safeFlex(int count) => count > 0 ? count : 1;

    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STATUS STRIP',
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Row(
            children: [
              Expanded(
                flex: safeFlex(active),
                child: Container(
                  height: 10,
                  color: TerminalTheme.primaryFor(context),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                flex: safeFlex(onBreak),
                child: Container(
                  height: 10,
                  color: TerminalTheme.tertiaryFor(context),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                flex: safeFlex(offline),
                child: Container(
                  height: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Wrap(
            spacing: BauhausDesign.space3,
            runSpacing: BauhausDesign.space1,
            children: [
              _LegendChip(
                color: TerminalTheme.primaryFor(context),
                label: 'Active',
                value: active,
              ),
              _LegendChip(
                color: TerminalTheme.tertiaryFor(context),
                label: 'On Break',
                value: onBreak,
              ),
              _LegendChip(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                label: 'Offline',
                value: offline,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final Color color;
  final String label;
  final int value;

  const _LegendChip({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space2,
        vertical: BauhausDesign.space1,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 1,
              ),
            ),
          ),
          const SizedBox(width: BauhausDesign.space1),
          Text(
            '$label $value',
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class EmployeeFilterChips extends StatelessWidget {
  final WorkStatus? selectedFilter;
  final Function(WorkStatus?) onFilterChanged;
  final Map<WorkStatus, int> statusCounts;

  const EmployeeFilterChips({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.statusCounts,
  });

  @override
  Widget build(BuildContext context) {
    final totalCount = statusCounts.values.fold<int>(
      0,
      (int sum, int count) => sum + count,
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by Status',
            style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                BauhausChip(
                  label: 'All ($totalCount)',
                  isSelected: selectedFilter == null,
                  onTap: () => onFilterChanged(null),
                  variant: BauhausChipVariant.neutral,
                ),
                const SizedBox(width: BauhausDesign.space2),
                BauhausChip(
                  label: 'Active (${statusCounts[WorkStatus.active] ?? 0})',
                  isSelected: selectedFilter == WorkStatus.active,
                  onTap: () => onFilterChanged(WorkStatus.active),
                  variant: BauhausChipVariant.success,
                ),
                const SizedBox(width: BauhausDesign.space2),
                BauhausChip(
                  label: 'On Break (${statusCounts[WorkStatus.onBreak] ?? 0})',
                  isSelected: selectedFilter == WorkStatus.onBreak,
                  onTap: () => onFilterChanged(WorkStatus.onBreak),
                  variant: BauhausChipVariant.warning,
                ),
                const SizedBox(width: BauhausDesign.space2),
                BauhausChip(
                  label: 'Offline (${statusCounts[WorkStatus.offline] ?? 0})',
                  isSelected: selectedFilter == WorkStatus.offline,
                  onTap: () => onFilterChanged(WorkStatus.offline),
                  variant:
                      BauhausChipVariant.neutral, // Using neutral for offline
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
