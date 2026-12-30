import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

class WorkerStatusCard extends StatelessWidget {
  final Map<String, dynamic>? activeTimer;

  const WorkerStatusCard({super.key, this.activeTimer});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bool isClockedIn = activeTimer != null;
    final accent = isClockedIn ? t.lime : t.muted;
    final startLabel = isClockedIn
        ? _formatTime(activeTimer!['startTime'])
        : '';

    return TerminalPanel(
      color: isClockedIn
          ? t.lime.withValues(alpha: t.isLight ? 0.1 : 0.06)
          : t.card,
      borderColor: isClockedIn ? t.lime : t.line,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalStatusChip(
                      label: isClockedIn ? 'ACTIVE SESSION' : 'STANDBY',
                      color: accent,
                      showLed: true,
                      fontSize: 9.5,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isClockedIn ? 'ON SHIFT' : 'OFF DUTY',
                      style: t.display(
                        size: 22,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                height: 44,
                width: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isClockedIn ? t.error : t.panel,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(
                  isClockedIn ? Icons.stop : Icons.play_arrow,
                  color: isClockedIn ? terminalInkOn(t.error) : t.muted,
                  size: 24,
                ),
              ),
            ],
          ),
          if (isClockedIn && startLabel.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                children: [
                  Container(width: 6, height: 6, color: t.lime),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'STARTED',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Text(
                    'Started at $startLabel',
                    style: t
                        .mono(size: 12, weight: FontWeight.w800, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(dynamic startTime) {
    if (startTime == null) return '';
    final dt = DateTime.tryParse(startTime.toString())?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
