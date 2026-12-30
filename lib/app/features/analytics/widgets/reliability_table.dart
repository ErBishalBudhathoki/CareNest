import 'package:flutter/material.dart';
import '../models/analytics_models.dart';
import 'bauhaus_container.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class ReliabilityTable extends StatelessWidget {
  final List<ReliabilityMetric> metrics;

  const ReliabilityTable({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    // Sort by No-Show Rate Descending
    final sortedMetrics = List<ReliabilityMetric>.from(metrics)
      ..sort((a, b) => b.noShowRate.compareTo(a.noShowRate));

    return BauhausContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RELIABILITY METRICS',
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          if (metrics.isEmpty)
            Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(AppLocalizations.of(context)!.noReliabilityData),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(1.5),
                1: FlexColumnWidth(0.8),
                2: FlexColumnWidth(0.8),
                3: FlexColumnWidth(0.9),
              },
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1,
                ),
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inverseSurface,
                  ),
                  children: [
                    _HeaderCell('EMPLOYEE', align: TextAlign.left),
                    _HeaderCell('SCHED.'),
                    _HeaderCell('NO-SHOW'),
                    _HeaderCell('RATE'),
                  ],
                ),
                ...sortedMetrics
                    .take(10)
                    .map(
                      (m) => TableRow(
                        children: [
                          _DataCell(
                            m.employeeEmail.contains('@')
                                ? m.employeeEmail.split('@')[0]
                                : m.employeeEmail,
                            align: TextAlign.left,
                          ), // Safe name extraction
                          _DataCell(m.totalScheduled.toString()),
                          _DataCell(
                            m.noShows.toString(),
                            isAlert: m.noShows > 0,
                          ),
                          _DataCell(
                            '${m.noShowRate.toStringAsFixed(1)}%',
                            isAlert: m.noShowRate > 5,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  final TextAlign align;

  const _HeaderCell(this.text, {this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12.0),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onInverseSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _DataCell extends StatelessWidget {
  final String text;
  final bool isAlert;
  final TextAlign align;

  const _DataCell(
    this.text, {
    this.isAlert = false,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12.0),
      child: Text(
        text,
        maxLines: 1,
        textAlign: align,
        style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
          color: isAlert
              ? TerminalTheme.errorFor(context)
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: isAlert ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
