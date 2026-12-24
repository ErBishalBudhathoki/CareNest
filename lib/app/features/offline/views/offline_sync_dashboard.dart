import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:carenest/app/core/services/offline/offline_cache.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

/// Offline Mode: shows what is queued on this device while the worker had poor
/// or no connectivity, and syncs it one action at a time when back online.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _OfflineSyncDashboardBody extends StatefulWidget {
  final String? userId;
  final OfflineOutbox? outbox;

  const _OfflineSyncDashboardBody({this.userId, this.outbox});

  @override
  State<_OfflineSyncDashboardBody> createState() => _OfflineSyncDashboardState();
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
    } else if (report.lastError != null && report.synced == 0 && report.failed == 0) {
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
    final scheme = Theme.of(context).colorScheme;
    final pendingCount = _items.where((i) => i.status != 'failed').length;
    final failedCount = _items.where((i) => i.status == 'failed').length;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          _isOnline ? 'OFFLINE MODE · SYNC STATUS' : 'OFFLINE MODE',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: scheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(Icons.arrow_back, color: scheme.onPrimary, size: 24),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: _isLoading
          ? const Center(child: BauhausLoadingState())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _buildStatusCard(
                    context,
                    pendingCount: pendingCount,
                    failedCount: failedCount,
                  ),
                  const SizedBox(height: 16),
                  _buildSyncButton(context, pendingCount + failedCount),
                  if (_syncMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _syncMessage!,
                      style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'PENDING ON THIS DEVICE',
                    style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_items.isEmpty)
                    _buildEmptyQueue(context)
                  else
                    ..._items.map((item) => _buildQueueItem(context, item)),
                  const SizedBox(height: 20),
                  _buildInfoCard(context),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard(
    BuildContext context, {
    required int pendingCount,
    required int failedCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = _isOnline ? TerminalTheme.success : TerminalTheme.warning;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.35), offset: const Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: statusColor,
                  border: Border.all(color: scheme.outline, width: 2),
                ),
                child: Icon(
                  _isOnline ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  color: scheme.onPrimary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isOnline ? 'ONLINE' : 'OFFLINE',
                      style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      _isOnline
                          ? 'Connected — queued actions sync automatically'
                          : 'No connection — logging still works and is saved on this device',
                      style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatPill(
                  label: 'Queued',
                  value: '$pendingCount',
                  color: TerminalTheme.info,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatPill(
                  label: 'Needs attention',
                  value: '$failedCount',
                  color: failedCount > 0 ? TerminalTheme.error : TerminalTheme.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatPill(
                  label: 'Last sync',
                  value: _formatTime(_lastSync),
                  color: TerminalTheme.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSyncButton(BuildContext context, int count) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = _isOnline && count > 0 && !_isSyncing;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: TerminalTheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurfaceVariant,
          shape: const RoundedRectangleBorder(),
          side: BorderSide(color: scheme.outline, width: 2),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: enabled ? _syncNow : null,
        icon: _isSyncing
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
              )
            : Icon(Icons.sync, color: enabled ? scheme.onPrimary : scheme.onSurfaceVariant),
        label: Text(
          _isSyncing
              ? 'SYNCING…'
              : !_isOnline
                  ? 'WAITING FOR CONNECTION'
                  : count == 0
                      ? 'ALL SYNCED'
                      : 'SYNC NOW ($count)',
          style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: enabled ? scheme.onPrimary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyQueue(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_done_outlined, size: 36, color: scheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            'Nothing waiting to sync',
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'All your changes have been synced.',
            textAlign: TextAlign.center,
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueItem(BuildContext context, OfflineOutboxItem item) {
    final scheme = Theme.of(context).colorScheme;
    final failed = item.status == 'failed';
    final statusColor = failed ? TerminalTheme.error : TerminalTheme.info;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.25), offset: const Offset(3, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  border: Border.all(color: scheme.outline, width: 1.5),
                ),
                child: Icon(_kindIcon(item.kind), size: 18, color: statusColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_kindLabel(item.kind)} · ${_formatTime(item.createdAt)}',
                      style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor,
                  border: Border.all(color: scheme.outline, width: 1),
                ),
                child: Text(
                  failed ? 'FAILED' : 'QUEUED',
                  style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (failed && (item.lastError ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: TerminalTheme.error.withValues(alpha: 0.1),
                border: Border.all(color: TerminalTheme.error, width: 1),
              ),
              child: Text(
                item.lastError!,
                style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                  color: scheme.onSurface,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          if (failed || item.files.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (failed)
                  TextButton.icon(
                    onPressed: _isSyncing ? null : () => _retry(item),
                    icon: Icon(Icons.refresh, size: 16, color: scheme.onSurface),
                    label: Text(
                      'Retry',
                      style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                TextButton.icon(
                  onPressed: _isSyncing ? null : () => _discard(item),
                  icon: Icon(Icons.delete_outline, size: 16, color: TerminalTheme.error),
                  label: Text(
                    'Discard',
                    style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
                      color: TerminalTheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TerminalTheme.primary.withValues(alpha: 0.14),
        border: Border.all(color: scheme.outline, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: scheme.onSurface),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Clock in and out, worked time (with sleepover disturbances), progress notes, '
              'expenses with receipts, and mileage trips are saved on this device when you have '
              'poor reception. They sync one at a time, in order, when you are back online — and '
              'each action is only applied once even if the connection drops mid-sync.',
              style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                color: scheme.onSurface,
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

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatPill({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border.all(color: scheme.outline, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 18, height: 5, color: color),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TerminalTheme.textTheme(context).titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          Text(
            label,
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 9,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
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
