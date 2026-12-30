import 'package:carenest/app/features/admin/viewmodels/admin_mileage_view_model.dart';
import 'package:carenest/app/features/admin/viewmodels/mileage_settings_view_model.dart';
import 'package:carenest/app/features/admin/views/mileage/mileage_settings_view.dart';
import 'package:carenest/app/features/admin/views/mileage/trip_review_screen.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/models/trip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AdminMileageDashboard extends ConsumerWidget {
  const AdminMileageDashboard({super.key});

  static const _filters = <String>['ALL', 'PENDING', 'APPROVED', 'REJECTED'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final viewModel = ref.watch(adminMileageViewModelProvider);
    final settingsState = ref.watch(mileageSettingsViewModelProvider);
    final rate = settingsState.reimbursementRate;

    final totalKm = viewModel.trips.fold<double>(
      0,
      (sum, trip) => sum + trip.distance,
    );
    final reimburseTotal = viewModel.trips.fold<double>(
      0,
      (sum, trip) => sum + (trip.distance * rate),
    );
    final activeFilterIndex = _filters.indexOf(viewModel.filterStatus);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'MILEAGE REVIEW',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: t.onPrimary, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                'NDIS ADMIN',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: t.onPrimary, size: 20),
            tooltip: 'Mileage settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MileageSettingsView()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Column(
              children: [
                _MileageKpiStrip(
                  pendingCount: viewModel.pendingTripsCount,
                  totalKm: totalKm,
                  reimburseTotal: reimburseTotal,
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MileageSettingsView(),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Row(
                      children: [
                        Container(width: 6, height: 6, color: t.lime),
                        const SizedBox(width: 8),
                        Text(
                          'ORG RATE',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '\$${rate.toStringAsFixed(2)} / KM',
                            style: t
                                .mono(
                                  size: 12,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        Text(
                          'EDIT',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.edit_outlined, size: 13, color: t.text),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _CompactFilterBar(
                  labels: _filters,
                  selectedIndex: activeFilterIndex >= 0 ? activeFilterIndex : 0,
                  onSelected: (index) {
                    ref
                        .read(adminMileageViewModelProvider.notifier)
                        .setFilter(_filters[index]);
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Expanded(
            child: viewModel.isLoading
                ? const Center(child: BauhausLoadingState())
                : viewModel.error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: BauhausErrorState(
                        title: 'Unable to Load Trips',
                        message: viewModel.error!,
                        onRetry: () => ref
                            .read(adminMileageViewModelProvider.notifier)
                            .fetchTrips(),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: t.lime,
                    backgroundColor: t.panel,
                    onRefresh: () => ref
                        .read(adminMileageViewModelProvider.notifier)
                        .fetchTrips(),
                    child: viewModel.filteredTrips.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 24, 14, 24),
                            children: const [
                              BauhausEmptyState(
                                title: 'No Trips Found',
                                message:
                                    'No mileage claims match the selected status filter.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                            itemCount: viewModel.filteredTrips.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final trip = viewModel.filteredTrips[index];
                              return _TripListCard(
                                trip: trip,
                                rate: rate,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          TripReviewScreen(tripId: trip.id),
                                    ),
                                  );
                                },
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

class _MileageKpiStrip extends StatelessWidget {
  final int pendingCount;
  final double totalKm;
  final double reimburseTotal;

  const _MileageKpiStrip({
    required this.pendingCount,
    required this.totalKm,
    required this.reimburseTotal,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _MileageKpiCell(
                label: 'PENDING',
                value: pendingCount.toString(),
                valueColor: t.orange,
              ),
            ),
            Container(width: 1, color: t.line),
            Expanded(
              child: _MileageKpiCell(
                label: 'TOTAL KM',
                value: totalKm.toStringAsFixed(0),
                valueColor: t.text,
              ),
            ),
            Container(width: 1, color: t.line),
            Expanded(
              child: _MileageKpiCell(
                label: 'REIMBURSE',
                value: '\$${reimburseTotal.toStringAsFixed(0)}',
                valueColor: t.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MileageKpiCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MileageKpiCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 21, weight: FontWeight.w800, color: valueColor)
                .copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  height: 1.05,
                ),
          ),
        ],
      ),
    );
  }
}

class _CompactFilterBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CompactFilterBar({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) Container(width: 1, height: 36, color: t.line),
            Expanded(
              child: InkWell(
                onTap: () => onSelected(i),
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  color: i == selectedIndex ? t.lime : Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: i == selectedIndex ? t.onPrimary : t.muted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TripListCard extends StatelessWidget {
  final Trip trip;
  final double rate;
  final VoidCallback onTap;

  const _TripListCard({
    required this.trip,
    required this.rate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final statusColor = _statusColor(t, trip.status);
    final employeeName = _employeeDisplayName(trip.employee);
    final routeSummary = _routeLabel(trip);
    final claimAmount = trip.distance * rate;
    final dateLabel = DateFormat(
      'dd MMM',
    ).format(trip.date.toLocal()).toUpperCase();

    return InkWell(
      onTap: onTap,
      child: TerminalPanel(
        color: t.card,
        borderColor: t.line,
        stripeColor: statusColor,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            TerminalMonogramTile(
              name: employeeName,
              accent: statusColor,
              size: 38,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          employeeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 15,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: trip.status,
                        color: statusColor,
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
                    routeSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 12.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${trip.distance.toStringAsFixed(1)} KM  •  $dateLabel  •  \$${claimAmount.toStringAsFixed(2)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.text,
                          letterSpacing: 0.4,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 22, color: t.muted),
          ],
        ),
      ),
    );
  }
}

final _coordPattern = RegExp(r'^-?\d+(?:\.\d+)?\s*,\s*-?\d+(?:\.\d+)?$');
final _mileageObjectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

String _employeeDisplayName(EmployeeInfo? info) {
  final full = '${info?.firstName ?? ''} ${info?.lastName ?? ''}'.trim();
  if (full.isEmpty ||
      full.contains('@') ||
      _mileageObjectIdPattern.hasMatch(full)) {
    return 'Employee';
  }
  return full;
}

String _routeLabel(Trip trip) {
  final start = trip.startLocation.trim();
  final end = trip.endLocation.trim();
  final startReadable = start.isNotEmpty && !_coordPattern.hasMatch(start);
  final endReadable = end.isNotEmpty && !_coordPattern.hasMatch(end);
  if (startReadable && endReadable) {
    return '$start → $end';
  }
  return trip.tripType.replaceAll('_', ' ');
}

Color _statusColor(TerminalThemeContext t, String status) {
  switch (status.toUpperCase()) {
    case 'APPROVED':
      return t.lime;
    case 'REJECTED':
      return t.error;
    case 'PENDING':
    default:
      return t.orange;
  }
}
