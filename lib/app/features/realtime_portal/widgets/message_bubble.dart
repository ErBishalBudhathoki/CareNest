import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Dark Kinetic Terminal message bubble used across secure messaging and audit
/// transcript views.
///
/// Strictly `0px` sharp corners, high-contrast dual-mode surfaces, tabular
/// monospace timestamps, sender role labeling, and read-receipt check icons.
class MessageBubble extends StatelessWidget {
  final SecureMessage message;
  final bool isMe;
  final String? roleLabel;
  final Color? accentOverride;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.roleLabel,
    this.accentOverride,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final senderAccent = accentOverride ?? (isMe ? t.lime : t.cobalt);
    final bubbleBg = isMe ? t.primaryContainer : t.card;
    final bubbleBorder = isMe ? t.lime : t.line;
    final bodyInk = isMe ? t.onPrimaryContainer : t.text;
    final metaInk = isMe
        ? t.onPrimaryContainer.withValues(alpha: 0.78)
        : t.muted;
    final displaySender = message.senderName.trim().isNotEmpty
        ? message.senderName.trim().toUpperCase()
        : (roleLabel ?? (isMe ? 'YOU' : 'PARTICIPANT'));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.8,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: bubbleBg,
                  border: Border.all(color: bubbleBorder, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isMe || roleLabel != null) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (roleLabel != null) ...[
                            PortalStatusChip(
                              label: roleLabel!,
                              color: senderAccent,
                              filled: true,
                              fontSize: 9,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ] else ...[
                            Flexible(
                              child: Text(
                                displaySender,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: senderAccent,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Text(
                            _formatTime(message.timestamp),
                            style: t
                                .mono(
                                  size: 10,
                                  weight: FontWeight.w600,
                                  color: metaInk,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      message.message,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: bodyInk,
                        height: 1.38,
                      ),
                    ),
                    if (isMe && roleLabel == null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            _formatTime(message.timestamp),
                            style: t
                                .mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: metaInk,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            message.read ? Icons.done_all : Icons.done,
                            size: 14,
                            color: message.read
                                ? (t.isLight ? t.onPrimaryContainer : t.lime)
                                : metaInk,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(local.year, local.month, local.day);

    if (messageDate == today) {
      return DateFormat('HH:mm').format(local);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'YEST ${DateFormat('HH:mm').format(local)}';
    }
    return DateFormat('dd/MM HH:mm').format(local);
  }
}
