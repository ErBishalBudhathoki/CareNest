import 'dart:async';

import 'package:carenest/app/core/services/offline/offline_cache.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

/// Offline Mode: shows what is queued on this device while the worker had poor
/// or no connectivity, and syncs it one action at a time when back online.
class _OfflineSyncDashboardBody extends StatefulWidget {
  final String? userId;
  final OfflineOutbox? outbox;

  const _OfflineSyncDashboardBody({this.userId, this.outbox});

  @override
  State<_OfflineSyncDashboardBody> createState() =>
      _OfflineSyncDashboardState();
}

class _OfflineSyncDashboardState extends State<_OfflineSyncDashboardBody> {
  OfflineOutbox get _outbox => widget.outbox ?? OfflineOutbox.instance;

  bool _isOnline = true;
  bool _isSyncing = false;
  bool _isLoading = true;
  List<OfflineOutboxItem> _items = [];
  DateTime? _lastSync;
  String? _syncMessage;
  StreamSubscription<void>? _changesSub;
  StreamSubscription<bool>? _syncingSub;
  StreamSubscription<List<ConnectivityResult>>? _connectSub;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    try {
      _connectSub = Connectivity().onConnectivityChanged.listen((results) {
        if (!mounted) return;
        setState(() {
          _isOnline = results.any((r) => r != ConnectivityResult.none);
        });
      });
    } catch (_) {
      // Connectivity stream unavailable (e.g. tests) — keep the last state.
    }
    _changesSub = _outbox.changes.listen((_) => _loadData());
    _syncingSub = _outbox.syncingStream.listen((syncing) {
      if (!mounted) return;
      setState(() => _isSyncing = syncing);
      if (!syncing) _loadData();
    });
    _isSyncing = _outbox.isSyncing;
    _loadData();
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    _syncingSub?.cancel();
    _connectSub?.cancel();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!mounted) return;
      setState(() {
        _isOnline = results.any((r) => r != ConnectivityResult.none);
      });
    } catch (_) {
      // Platform channel unavailable — assume online.
    }
  }

  Future<void> _loadData() async {
    final items = await _outbox.list();
    final lastSync = await OfflineCache.lastSync();
    if (!mounted) return;
    setState(() {
      _items = items;
      _lastSync = lastSync;
      _isLoading = false;
    });
  }

  String _formatTime(DateTime? when) {
    if (when == null) return 'Never';
    final now = DateTime.now();
    final sameDay =
        now.year == when.year && now.month == when.month && now.day == when.day;
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(when.hour)}:${two(when.minute)}';
    if (sameDay) return 'Today $time';
    return '${two(when.day)}/${two(when.month)} $time';
  }

  Future<void> _syncNow() async {
    setState(() {
      _syncMessage = null;
    });
    final report = await _outbox.sync(includeFailed: true);
    if (!mounted) return;
    final parts = <String>[];
    if (report.synced > 0) parts.add('${report.synced} synced');
    if (report.failed > 0) parts.add('${report.failed} need attention');
    if (report.stoppedOffline) {
      parts.add('still offline — will retry automatically');
    } else if (report.lastError != null &&
        report.synced == 0 &&
        report.failed == 0) {
      parts.add('sync paused: ${report.lastError}');
    }
    setState(() {
      _syncMessage = parts.isNotEmpty
          ? parts.join(' · ')
          : _outbox.isSyncing
          ? 'Sync already in progress…'
          : 'Everything is up to date';
    });
    await _loadData();
  }

  Future<void> _retry(OfflineOutboxItem item) async {
    await _outbox.retry(item.id);
    await _loadData();
  }

  Future<void> _discard(OfflineOutboxItem item) async {
    await _outbox.discard(item.id);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final pendingCount = _items.where((i) => i.status != 'failed').length;
    final failedCount = _items.where((i) => i.status == 'failed').length;
    final totalCount = pendingCount + failedCount;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: _isOnline ? 'OFFLINE SYNC' : 'OFFLINE MODE',
        showBack: Navigator.canPop(context),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // SYNC',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: TerminalPanel(
                stripeColor: t.lime,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LOADING QUEUE...',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: t.lime,
              backgroundColor: t.panel,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  _buildStatusBanner(
                    t,
                    pendingCount: pendingCount,
                    failedCount: failedCount,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Pending',
                          value: '$pendingCount',
                          accent: t.cobalt,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Attention',
                          value: '$failedCount',
                          accent: failedCount > 0 ? t.error : t.lime,
                          valueColor: failedCount > 0 ? t.error : t.lime,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Last Sync',
                          value: _formatTime(_lastSync),
                          accent: t.line,
                        ),
                      ),
                    ],
                  ),
                  if (_syncMessage != null) ...[
                    const SizedBox(height: 12),
                    TerminalNoticeBanner(
                      label: 'SYNC',
                      message: _syncMessage!,
                      isError: false,
                    ),
                  ],
                  const SizedBox(height: 18),
                  TerminalSectionBar(
                    title: 'PENDING ON THIS DEVICE',
                    trailing:
                        '$totalCount ${totalCount == 1 ? 'ITEM' : 'ITEMS'}',
                    accent: failedCount > 0 ? t.error : t.lime,
                  ),
                  const SizedBox(height: 10),
                  if (_items.isEmpty)
                    _buildEmptyQueue(t)
                  else
                    ..._items.map((item) => _buildQueueItem(t, item)),
                  const SizedBox(height: 14),
                  _buildInfoCard(t),
                ],
              ),
            ),
      bottomNavigationBar: _isLoading
          ? null
          : TerminalBottomActionBar(
              child: TerminalActionButton(
                label: _isSyncing
                    ? 'SYNCING…'
                    : !_isOnline
                    ? 'WAITING FOR CONNECTION'
                    : totalCount == 0
                    ? 'ALL SYNCED'
                    : 'SYNC NOW ($totalCount)',
                icon: _isSyncing ? null : Icons.sync,
                isLoading: _isSyncing,
                onPressed: (_isOnline && totalCount > 0 && !_isSyncing)
                    ? _syncNow
                    : null,
              ),
            ),
    );
  }

  Widget _buildStatusBanner(
    TerminalThemeContext t, {
    required int pendingCount,
    required int failedCount,
  }) {
    final statusColor = !_isOnline
        ? t.orange
        : failedCount > 0
        ? t.error
        : t.lime;
    final headline = !_isOnline
        ? 'OFFLINE // LOCAL QUEUE'
        : failedCount > 0
        ? 'ONLINE // ATTENTION REQUIRED'
        : pendingCount > 0
        ? 'ONLINE // $pendingCount QUEUED'
        : 'ONLINE // QUEUE CLEAR';
    final subtitle = _isOnline
        ? 'Connected — queued actions sync automatically · Last sync ${_formatTime(_lastSync)}'
        : 'No connection — logging still works and is saved on this device';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: t.isLight ? 0.14 : 0.16),
        border: Border.all(color: statusColor, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Container(width: 9, height: 9, color: statusColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.isLight ? t.text : statusColor,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.isLight ? t.text : t.text.withValues(alpha: 0.85),
                    letterSpacing: 0.3,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyQueue(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.lime,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime.withValues(alpha: 0.12),
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Icon(Icons.cloud_done_outlined, size: 22, color: t.lime),
          ),
          const SizedBox(height: 10),
          Text(
            'Nothing waiting to sync',
            style: t.display(size: 15, weight: FontWeight.w800, color: t.text),
          ),
          const SizedBox(height: 4),
          Text(
            'All your changes have been synced.',
            textAlign: TextAlign.center,
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueItem(TerminalThemeContext t, OfflineOutboxItem item) {
    final failed = item.status == 'failed';
    final statusColor = failed ? t.error : t.cobalt;

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: statusColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: t.isLight ? 0.12 : 0.16),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
                child: Icon(_kindIcon(item.kind), size: 17, color: statusColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_kindLabel(item.kind)} · ${_formatTime(item.createdAt)}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: failed ? 'FAILED' : 'QUEUED',
                color: statusColor,
                fontSize: 9,
              ),
            ],
          ),
          if (failed && (item.lastError ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: t.error.withValues(alpha: 0.1),
                border: Border.all(color: t.error, width: 1),
              ),
              child: Text(
                item.lastError!,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: t.text,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          if (failed || item.files.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (failed) ...[
                  TerminalActionButton(
                    label: 'Retry',
                    icon: Icons.refresh,
                    uppercase: false,
                    outlined: true,
                    expand: false,
                    height: 34,
                    borderColor: t.lime,
                    foreground: t.text,
                    onPressed: _isSyncing ? null : () => _retry(item),
                  ),
                  const SizedBox(width: 8),
                ],
                TerminalActionButton(
                  label: 'Discard',
                  icon: Icons.delete_outline,
                  uppercase: false,
                  outlined: true,
                  expand: false,
                  height: 34,
                  borderColor: t.error,
                  foreground: t.error,
                  onPressed: _isSyncing ? null : () => _discard(item),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(TerminalThemeContext t) {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: t.cobalt,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 17, color: t.cobalt),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Clock in and out, worked time (with sleepover disturbances), progress notes, '
              'expenses with receipts, and mileage trips are saved on this device when you have '
              'poor reception. They sync one at a time, in order, when you are back online — and '
              'each action is only applied once even if the connection drops mid-sync.',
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
    );
  }

  IconData _kindIcon(String kind) {
    switch (kind) {
      case 'worked_time':
        return Icons.timer_outlined;
      case 'clock_in':
        return Icons.login_rounded;
      case 'clock_out':
        return Icons.logout_rounded;
      case 'progress_note':
        return Icons.edit_note_rounded;
      case 'expense':
        return Icons.receipt_long_outlined;
      case 'trip':
        return Icons.route_outlined;
      default:
        return Icons.cloud_upload_outlined;
    }
  }

  String _kindLabel(String kind) {
    switch (kind) {
      case 'worked_time':
        return 'Worked time';
      case 'clock_in':
        return 'Clock in';
      case 'clock_out':
        return 'Clock out';
      case 'progress_note':
        return 'Progress note';
      case 'expense':
        return 'Expense';
      case 'trip':
        return 'Mileage trip';
      default:
        return 'Action';
    }
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [OfflineSyncDashboard] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class OfflineSyncDashboard extends StatelessWidget {
  final String? userId;
  final OfflineOutbox? outbox;

  const OfflineSyncDashboard({super.key, this.userId, this.outbox});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _OfflineSyncDashboardBody(userId: userId, outbox: outbox),
    );
  }
}
