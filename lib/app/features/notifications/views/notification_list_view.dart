import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notifications/models/notification_model.dart';
import 'package:carenest/app/features/notifications/providers/notification_provider.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationListView extends StatelessWidget {
  const NotificationListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _NotificationListViewBody(),
    );
  }
}

class _NotificationListViewBody extends ConsumerStatefulWidget {
  const _NotificationListViewBody();

  @override
  ConsumerState<_NotificationListViewBody> createState() =>
      _NotificationListViewBodyState();
}

class _NotificationListViewBodyState
    extends ConsumerState<_NotificationListViewBody> {
  int _filterIndex = 0;

  bool _isAlertType(String? type) {
    final normalized = (type ?? '').toLowerCase();
    return normalized == 'warning' ||
        normalized == 'error' ||
        normalized == 'alert' ||
        normalized == 'incident' ||
        normalized == 'compliance';
  }

  List<NotificationModel> _filteredNotifications(
    List<NotificationModel> items,
  ) {
    switch (_filterIndex) {
      case 1:
        return items.where((n) => !n.isRead).toList();
      case 2:
        return items.where((n) => _isAlertType(n.type)).toList();
      default:
        return items;
    }
  }

  Color _typeAccent(TerminalThemeContext t, String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'timer':
      case 'success':
      case 'milestone':
        return t.lime;
      case 'message':
      case 'roster':
      case 'schedule':
        return t.cobalt;
      case 'warning':
      case 'alert':
      case 'incident':
      case 'compliance':
        return t.orange;
      case 'error':
        return t.error;
      default:
        return t.cobalt;
    }
  }

  IconData _typeIcon(String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'timer':
        return Icons.timer_outlined;
      case 'message':
        return Icons.message_outlined;
      case 'warning':
      case 'alert':
      case 'incident':
        return Icons.warning_amber_rounded;
      case 'error':
        return Icons.error_outline_rounded;
      case 'roster':
      case 'schedule':
        return Icons.swap_horiz_rounded;
      case 'compliance':
      case 'milestone':
        return Icons.verified_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final notificationState = ref.watch(notificationProvider);
    final notificationNotifier = ref.read(notificationProvider.notifier);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.notificationsTitle,
        subtitle: notificationState.unreadCount > 0
            ? l10n.notificationsUnreadCount(notificationState.unreadCount)
            : null,
        centerTitle: false,
        actions: [
          if (notificationState.notifications.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: InkWell(
                onTap: notificationState.hasUnreadNotifications
                    ? () => notificationNotifier.markAllAsRead()
                    : null,
                child: Tooltip(
                  message: l10n.markAllRead,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: notificationState.hasUnreadNotifications
                          ? Colors.transparent
                          : t.onPrimary.withValues(alpha: 0.08),
                      border: Border.all(
                        color: notificationState.hasUnreadNotifications
                            ? t.onPrimary
                            : t.onPrimary.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      'MARK READ',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: notificationState.hasUnreadNotifications
                            ? t.onPrimary
                            : t.onPrimary.withValues(alpha: 0.45),
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: () =>
                  _showClearAllDialog(context, notificationNotifier),
              tooltip: l10n.clearAll,
              icon: Icon(
                Icons.delete_sweep_outlined,
                color: t.onPrimary,
                size: 20,
              ),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: TerminalFilterBar(
              labels: const ['ALL', 'UNREAD', 'ALERTS'],
              selectedIndex: _filterIndex,
              onSelected: (index) => setState(() => _filterIndex = index),
            ),
          ),
          Expanded(
            child: _buildBody(
              context,
              t,
              l10n,
              notificationState,
              notificationNotifier,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    NotificationState state,
    NotificationNotifier notifier,
  ) {
    if (state.isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: TerminalPanel(
            stripeColor: t.lime,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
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
                const SizedBox(width: 14),
                Flexible(
                  child: Text(
                    l10n.notificationsLoading.toUpperCase(),
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.text,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TerminalNoticeBanner(
                label: l10n.notificationsLoadError,
                message: l10n.errorGenericMessage,
                isError: true,
              ),
              const SizedBox(height: 12),
              TerminalActionButton(
                label: l10n.retry,
                icon: Icons.refresh,
                onPressed: () => notifier.refresh(),
              ),
            ],
          ),
        ),
      );
    }

    if (state.notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            stripeColor: t.line,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1.5),
                  ),
                  child: Icon(
                    Icons.notifications_off_outlined,
                    size: 24,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.notificationsEmptyTitle.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.notificationsEmptyMessage,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final filtered = _filteredNotifications(state.notifications);
    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            stripeColor: t.cobalt,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.filter_list_off, size: 28, color: t.muted),
                const SizedBox(height: 10),
                Text(
                  _filterIndex == 1
                      ? 'NO UNREAD NOTIFICATIONS'
                      : 'NO ACTIVE ALERTS',
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 12),
                TerminalActionButton(
                  label: 'SHOW ALL',
                  outlined: true,
                  expand: false,
                  height: 36,
                  onPressed: () => setState(() => _filterIndex = 0),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => notifier.refresh(),
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final notification = filtered[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildNotificationCard(
              context,
              t,
              l10n,
              notification,
              notifier,
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    NotificationModel notification,
    NotificationNotifier notifier,
  ) {
    final accent = _typeAccent(t, notification.type);
    final icon = _typeIcon(notification.type);
    final isUnread = !notification.isRead;
    final contentLabel =
        '${notification.title}. ${notification.body}. '
        '${isUnread ? l10n.notificationsUnreadCount(1) : l10n.notificationsRead}. '
        '${notification.timeAgo}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isUnread) {
            notifier.markAsRead(notification.id);
          }
        },
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          borderWidth: 1,
          stripeColor: accent,
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: t.isLight ? 0.12 : 0.1),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(icon, color: accent, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  container: true,
                  label: contentLabel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                notification.title.toUpperCase(),
                                style: t.display(
                                  size: 14,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.3,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  notification.timeAgo.toUpperCase(),
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                if (isUnread) ...[
                                  const SizedBox(width: 6),
                                  Container(width: 6, height: 6, color: accent),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      ExcludeSemantics(
                        child: Text(
                          notification.body,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w500,
                            color: t.muted,
                            height: 1.38,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (isUnread)
                            TerminalStatusChip(
                              label: 'UNREAD',
                              color: accent,
                              fontSize: 8.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                            )
                          else
                            TerminalStatusChip(
                              label: l10n.notificationsRead,
                              color: t.muted,
                              fontSize: 8.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                            ),
                          const Spacer(),
                          SizedBox(
                            height: 24,
                            width: 28,
                            child: PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).showMenuTooltip,
                              icon: Icon(
                                Icons.more_horiz,
                                color: t.muted,
                                size: 18,
                              ),
                              color: t.panel,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero,
                                side: BorderSide(color: t.line, width: 1.5),
                              ),
                              onSelected: (value) {
                                if (value == 'read' && isUnread) {
                                  notifier.markAsRead(notification.id);
                                }
                                if (value == 'delete') {
                                  notifier.deleteNotification(notification.id);
                                }
                              },
                              itemBuilder: (context) => [
                                if (isUnread)
                                  PopupMenuItem(
                                    value: 'read',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.check,
                                          color: t.lime,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          l10n.notificationsMarkAsRead,
                                          style: t.mono(
                                            size: 11,
                                            weight: FontWeight.w700,
                                            color: t.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        color: t.error,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        l10n.notificationsDelete,
                                        style: t.mono(
                                          size: 11,
                                          weight: FontWeight.w700,
                                          color: t.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showClearAllDialog(
    BuildContext context,
    NotificationNotifier notifier,
  ) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.error,
          borderWidth: 1.5,
          stripeColor: t.error,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.clearAllNotifications.toUpperCase(),
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.clearAllNotificationsConfirm,
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.cancel,
                      outlined: true,
                      height: 40,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.clearAll,
                      background: t.error,
                      height: 40,
                      onPressed: () {
                        notifier.clearAllNotifications();
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
