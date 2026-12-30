import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/client_portal/viewmodels/client_portal_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

String _safeWorkerName(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty || cleaned.contains('@')) return 'Employee';
  return cleaned;
}

double _durationHours(String startTime, String endTime) {
  int? toMinutes(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  final s = toMinutes(startTime);
  final e = toMinutes(endTime);
  if (s == null || e == null) return 0;
  var diff = e - s;
  if (diff < 0) diff += 24 * 60;
  return diff / 60.0;
}

String _formatServiceDateHeader(String raw) {
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw.toUpperCase();
  return DateFormat('EEE dd MMM').format(parsed).toUpperCase();
}

class ClientServiceHistoryView extends ConsumerStatefulWidget {
  final String clientId;

  const ClientServiceHistoryView({super.key, required this.clientId});

  @override
  ConsumerState<ClientServiceHistoryView> createState() =>
      _ClientServiceHistoryViewState();
}

class _ClientServiceHistoryViewState
    extends ConsumerState<ClientServiceHistoryView> {
  static const _filterValues = ['all', 'with_feedback', 'needs_feedback'];
  static const _filterLabels = ['ALL', 'RATED', 'PENDING'];

  int _filterIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final int _pageSize = 20;
  int _limit = 20;
  bool _isLoadingMore = false;

  String get _filter => _filterValues[_filterIndex];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(clientPortalViewModelProvider.notifier)
          .loadServiceHistory(widget.clientId, limit: _limit);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(clientPortalViewModelProvider);
    final allHistory = state.serviceHistory;
    final history = _applySearch(_applyFilter(allHistory));
    final canLoadMore = allHistory.length >= _limit;

    final totalHours = allHistory.fold<double>(
      0,
      (sum, item) => sum + _durationHours(item.startTime, item.endTime),
    );
    final ratedItems = allHistory.where((item) => item.rating > 0).toList();
    final avgRating = ratedItems.isEmpty
        ? '—'
        : '${(ratedItems.fold<int>(0, (s, i) => s + i.rating) / ratedItems.length).toStringAsFixed(1)} ★';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Service History',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS-LOG',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => ref
                .read(clientPortalViewModelProvider.notifier)
                .loadServiceHistory(widget.clientId, limit: _limit),
            icon: Icon(Icons.refresh, color: t.onPrimary),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: BauhausLoadingState())
          : state.error != null && allHistory.isEmpty
          ? Center(
              child: BauhausErrorState(
                title: 'Unable to Load History',
                message: state.error!,
                onRetry: () => ref
                    .read(clientPortalViewModelProvider.notifier)
                    .loadServiceHistory(widget.clientId),
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () async {
                await ref
                    .read(clientPortalViewModelProvider.notifier)
                    .loadServiceHistory(widget.clientId, limit: _limit);
              },
              child: ListView(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                children: [
                  TerminalContextBanner(
                    label: '■ ACTIVE PARTICIPANT LOG',
                    title: 'Service Record',
                    subtitle:
                        'NDIS SUPPORT HISTORY • ${allHistory.length} LOADED',
                    trailing: TerminalStatusChip(
                      label: 'LIVE',
                      color: t.lime,
                      filled: false,
                    ),
                    accent: t.lime,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Completed',
                          value: '${allHistory.length}',
                          accent: t.line,
                          valueColor: t.text,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Hours',
                          value: totalHours.toStringAsFixed(1),
                          accent: t.lime,
                          valueColor: t.lime,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Avg Rating',
                          value: avgRating,
                          accent: t.orange,
                          valueColor: t.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TerminalFilterBar(
                    labels: _filterLabels,
                    selectedIndex: _filterIndex,
                    onSelected: (index) => setState(() => _filterIndex = index),
                  ),
                  const SizedBox(height: 12),
                  BauhausSearchBar(
                    controller: _searchController,
                    hintText: 'Search services, workers, or notes...',
                    onChanged: (value) => setState(() => _searchQuery = value),
                    onClear: () {
                      setState(() {
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  TerminalSectionBar(
                    title: 'Completed Services',
                    trailing:
                        '${history.length.toString().padLeft(2, '0')} SHOWN',
                  ),
                  const SizedBox(height: 10),
                  if (history.isEmpty)
                    const BauhausEmptyState(
                      title: 'No Services Found',
                      message: 'Completed services will appear here.',
                    )
                  else ...[
                    for (final service in history) ...[
                      _ServiceHistoryCard(
                        service: service,
                        clientId: widget.clientId,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canLoadMore) _buildLoadMoreFooter(context),
                  ],
                ],
              ),
            ),
    );
  }

  List<ServiceHistory> _applyFilter(List<ServiceHistory> history) {
    if (_filter == 'with_feedback') {
      return history
          .where(
            (item) =>
                item.rating > 0 || (item.feedback ?? '').trim().isNotEmpty,
          )
          .toList();
    }
    if (_filter == 'needs_feedback') {
      return history
          .where(
            (item) => item.rating == 0 && (item.feedback ?? '').trim().isEmpty,
          )
          .toList();
    }
    return history;
  }

  List<ServiceHistory> _applySearch(List<ServiceHistory> history) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return history;

    return history.where((item) {
      final serviceName = item.serviceName.toLowerCase();
      final workerName = _safeWorkerName(item.workerName).toLowerCase();
      final date = item.date.toLowerCase();
      final feedback = (item.feedback ?? '').toLowerCase();
      return serviceName.contains(query) ||
          workerName.contains(query) ||
          date.contains(query) ||
          feedback.contains(query);
    }).toList();
  }

  Widget _buildLoadMoreFooter(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space4),
      child: TerminalActionButton(
        label: _isLoadingMore ? 'LOADING...' : 'LOAD MORE RECORDS',
        icon: Icons.add,
        outlined: true,
        borderColor: t.line,
        foreground: t.text,
        isLoading: _isLoadingMore,
        onPressed: _isLoadingMore
            ? null
            : () async {
                setState(() {
                  _isLoadingMore = true;
                  _limit += _pageSize;
                });
                await ref
                    .read(clientPortalViewModelProvider.notifier)
                    .loadServiceHistory(
                      widget.clientId,
                      limit: _limit,
                      silent: true,
                    );
                if (!mounted) return;
                setState(() => _isLoadingMore = false);
              },
      ),
    );
  }
}

class _ServiceHistoryCard extends ConsumerWidget {
  final ServiceHistory service;
  final String clientId;

  const _ServiceHistoryCard({required this.service, required this.clientId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final rating = service.rating;
    final hasFeedback =
        rating > 0 || (service.feedback ?? '').trim().isNotEmpty;
    final stripeColor = hasFeedback ? t.lime : t.orange;
    final workerLabel = _safeWorkerName(service.workerName);
    final buttonLabel = hasFeedback ? 'UPDATE FEEDBACK →' : 'SUBMIT FEEDBACK →';

    return InkWell(
      onTap: () => _openFeedback(context, service, clientId, workerLabel),
      child: TerminalPanel(
        color: t.card,
        borderColor: t.line,
        borderWidth: 1,
        stripeColor: stripeColor,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_formatServiceDateHeader(service.date)} • ${service.startTime}-${service.endTime}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: hasFeedback ? 'CONFIRMED' : 'PENDING',
                  color: stripeColor,
                  filled: true,
                  fontSize: 9.5,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              service.serviceName,
              style: t.display(
                size: 16,
                weight: FontWeight.w800,
                color: t.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Worker: $workerLabel',
              style: t.mono(size: 11, weight: FontWeight.w600, color: t.muted),
            ),
            if ((service.feedback ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  service.feedback!,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var index = 0; index < 5; index++)
                  Icon(
                    index < rating ? Icons.star : Icons.star_border,
                    size: 15,
                    color: rating > 0 ? t.lime : t.muted,
                  ),
                const SizedBox(width: 8),
                Text(
                  rating > 0 ? rating.toDouble().toStringAsFixed(1) : '—',
                  style: t
                      .mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: rating > 0 ? t.text : t.muted,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    buttonLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openFeedback(
    BuildContext context,
    ServiceHistory service,
    String clientId,
    String workerLabel,
  ) {
    Navigator.pushNamed(
      context,
      Routes.serviceConfirmation,
      arguments: {
        'appointmentId': service.serviceId,
        'clientId': clientId,
        'workerId': 'worker_123',
        'workerName': workerLabel,
        'serviceName': service.serviceName,
      },
    );
  }
}
