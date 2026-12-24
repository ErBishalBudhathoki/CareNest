import 'package:carenest/app/features/notifications/models/notification_model.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class BauhausNotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback? onMarkRead;
  final VoidCallback? onDelete;

  const BauhausNotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
    this.onMarkRead,
    this.onDelete,
  });

  Color _getTypeColor(String? type) {
    switch (type) {
      case 'timer':
        return TerminalTheme.success;
      case 'message':
        return TerminalTheme.secondary;
      case 'warning':
        return TerminalTheme.warning;
      case 'error':
        return TerminalTheme.error;
      default:
        return TerminalTheme.secondary; // Default blueish
    }
  }

  IconData _getTypeIcon(String? type) {
    switch (type) {
      case 'timer':
        return Icons.timer_outlined;
      case 'message':
        return Icons.message_outlined;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'error':
        return Icons.error_outline_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final themeColor = _getTypeColor(notification.type);
    final icon = _getTypeIcon(notification.type);
    final isUnread = !notification.isRead;

    // Read the whole message as one announcement: title, body, read state and
    // how long ago it arrived. Without this the dot communicates unread state
    // by colour alone and the pieces are read as disconnected fragments.
    final contentLabel =
        '${notification.title}. ${notification.body}. '
        '${isUnread ? l10n.notificationsUnreadCount(1) : l10n.notificationsRead}. '
        '${notification.timeAgo}';

    return BauhausCard(
      onTap: onTap,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      margin: const EdgeInsets.only(bottom: BauhausDesign.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon Box
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                border: Border.all(color: themeColor, width: 2),
              ),
              child: Icon(icon, color: themeColor, size: 24),
            ),
          ),
          const SizedBox(width: BauhausDesign.space4),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  label: contentLabel,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                notification.title,
                                style: TerminalTheme.textTheme(context)
                                    .bodyLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                            ),
                            if (isUnread) ...[
                              const SizedBox(width: BauhausDesign.space2),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: TerminalTheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: BauhausDesign.space2),
                        Text(
                          notification.body,
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: BauhausDesign.space3),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      notification.timeAgo,
                      style: TerminalTheme.textTheme(context).labelSmall
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    // Context Menu / Options
                    if (onMarkRead != null || onDelete != null)
                      _buildOptionsMenu(context),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsMenu(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      height: 24,
      width: 24,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        icon: Icon(
          Icons.more_horiz_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 20,
        ),
        color: Theme.of(context).colorScheme.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1,
          ),
        ),
        onSelected: (value) {
          if (value == 'read' && onMarkRead != null) onMarkRead!();
          if (value == 'delete' && onDelete != null) onDelete!();
        },
        itemBuilder: (context) => [
          if (!notification.isRead && onMarkRead != null)
            PopupMenuItem(
              value: 'read',
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: TerminalTheme.success,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.notificationsMarkAsRead,
                    style: TerminalTheme.textTheme(
                      context,
                    ).bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          if (onDelete != null)
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  const Icon(
                    Icons.delete_outline,
                    color: TerminalTheme.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.notificationsDelete,
                    style: TerminalTheme.textTheme(
                      context,
                    ).bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
