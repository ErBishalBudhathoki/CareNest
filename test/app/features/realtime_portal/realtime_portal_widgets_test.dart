import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/widgets/message_bubble.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {required ThemeData theme}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  for (final entry in {
    'dark': TerminalTheme.themeData,
    'light': TerminalTheme.lightThemeData,
  }.entries) {
    final mode = entry.key;
    final theme = entry.value;

    testWidgets('Portal widgets render cleanly in $mode mode at 390px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var switched = false;
      var selectedFilter = 0;
      var tappedButton = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            appBar: const PortalAppBar(
              title: 'Realtime Portal',
              subtitle: 'Live Ops',
            ),
            body: StatefulBuilder(
              builder: (context, setState) {
                final t = TerminalTheme.forContext(context);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PortalContextStrip(
                        label: 'Insights Client',
                        title: 'Maya Patel',
                        subtitle: 'maya.patel@example.com',
                        onSwitch: () => switched = true,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Active',
                              value: '2',
                              accent: t.cobalt,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Verified',
                              value: '6',
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        children: [
                          PortalStatusChip(
                            label: 'LIVE',
                            color: t.lime,
                            showLed: true,
                          ),
                          PortalStatusChip(
                            label: 'PENDING',
                            color: t.orange,
                            filled: true,
                          ),
                          PortalMonogramTile(
                            name: 'Liam Chen',
                            accent: t.cobalt,
                            filled: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const PortalSectionBar(
                        title: 'Module Control',
                        trailing: '5 WORKFLOWS',
                      ),
                      const SizedBox(height: 12),
                      PortalFilterChipBar(
                        labels: const ['ALL', 'ACTIVE', 'COMPLETED'],
                        selectedIndex: selectedFilter,
                        onSelected: (idx) =>
                            setState(() => selectedFilter = idx),
                      ),
                      const SizedBox(height: 12),
                      const PortalNoticeBanner(message: 'Sync notice'),
                      const SizedBox(height: 12),
                      PortalButton(
                        label: 'Execute Sign-Off',
                        icon: Icons.verified_outlined,
                        onPressed: () => tappedButton = true,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('REALTIME PORTAL'), findsOneWidget);
      expect(find.text('MAYA PATEL'), findsOneWidget);
      expect(find.text('LC'), findsOneWidget);

      await tester.tap(find.text('SWITCH'));
      await tester.tap(
        find.descendant(
          of: find.byType(PortalFilterChipBar),
          matching: find.text('ACTIVE'),
        ),
      );
      await tester.tap(find.text('EXECUTE SIGN-OFF'));
      await tester.pump();

      expect(switched, isTrue);
      expect(selectedFilter, 1);
      expect(tappedButton, isTrue);
    });

    testWidgets(
      'MessageBubble renders standard and audit modes in $mode mode',
      (tester) async {
        final incoming = SecureMessage(
          id: 'm1',
          conversationId: 'c1',
          senderId: 'w1',
          senderType: 'worker',
          senderName: 'Liam Chen',
          recipientId: 'u1',
          message: 'Arriving in 10 minutes.',
          timestamp: DateTime(2026, 12, 30, 14, 2),
          read: false,
        );
        final outgoing = SecureMessage(
          id: 'm2',
          conversationId: 'c1',
          senderId: 'u1',
          senderType: 'client',
          senderName: 'Maya Patel',
          recipientId: 'w1',
          message: 'Confirmed, thanks Liam.',
          timestamp: DateTime(2026, 12, 30, 14, 3),
          read: true,
        );

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  MessageBubble(message: incoming, isMe: false),
                  MessageBubble(message: outgoing, isMe: true),
                  MessageBubble(
                    message: incoming,
                    isMe: true,
                    roleLabel: 'WORKER',
                  ),
                ],
              ),
            ),
            theme: theme,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('LIAM CHEN'), findsOneWidget);
        expect(find.text('WORKER'), findsOneWidget);
        expect(find.byIcon(Icons.done_all), findsOneWidget);
      },
    );
  }
}
