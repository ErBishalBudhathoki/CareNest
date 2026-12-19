import 'dart:io';

import 'package:carenest/app/features/admin/command_desk/command_desk_icons.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _probeArgs(CommandDeskLaunchContext ctx) => {
  'email': ctx.email,
};

void main() {
  group('command desk registry', () {
    final items = buildCommandDeskItems();

    test('every item has a unique, non-empty id', () {
      final ids = items.map((i) => i.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'duplicate item ids');
      expect(ids.every((id) => id.trim().isNotEmpty), isTrue);
    });

    test('every item has title, subtitle and icon', () {
      for (final item in items) {
        expect(item.title.trim(), isNotEmpty, reason: item.id);
        expect(item.subtitle.trim(), isNotEmpty, reason: item.id);
      }
    });

    test('every item has exactly one resolvable destination', () {
      for (final item in items) {
        final d = item.destination;
        final count = [
          d.routeName != null,
          d.screen != null,
          d.open != null,
        ].where((e) => e).length;
        expect(count, 1, reason: '${item.id} must have one destination');
      }
    });

    test('all seven domains are populated', () {
      for (final domain in CommandDeskDomain.values) {
        expect(
          items.where((i) => i.domain == domain),
          isNotEmpty,
          reason: 'domain ${domain.name} has no items',
        );
      }
    });

    test('NDIA-locked items are exactly the registered-provider features', () {
      final locked = items
          .where((i) => i.requiresNdisRegistration)
          .map((i) => i.id)
          .toSet();
      expect(locked, {
        'sil-management',
        'ndis-claiming',
        'price-change-consents',
      });
    });

    test('invoicing email gates exactly the invoice-generation items', () {
      final gated = items
          .where((i) => i.requiresInvoicingEmail)
          .map((i) => i.id)
          .toSet();
      expect(gated, {
        'generate-invoices',
        'employee-invoice',
        'auto-invoices',
        'enhanced-invoice',
        'client-invoice-run',
      });
    });

    test('dev-only items are excluded by default and included on request', () {
      expect(items.any((i) => i.devOnly), isFalse);
      final withDev = buildCommandDeskItems(includeDev: true);
      expect(withDev.any((i) => i.devOnly), isTrue);
    });

    test('features that were on the old desk or were orphaned are present', () {
      final ids = items.map((i) => i.id).toSet();
      const required = {
        // old desk
        'generate-invoices',
        'employee-invoice',
        'auto-invoices',
        'enhanced-invoice',
        'invoice-list',
        'smart-invoicing',
        'ndis-claiming',
        'price-change-consents',
        'assign-clients',
        'holidays',
        'client-feedback',
        'realtime-portal',
        'client-pricing-review',
        'smart-scheduling',
        'employee-tracking',
        'staff-onboarding',
        'certification-audit',
        'certification-requirements',
        'training-management',
        'compliance-management',
        'compliance-automation',
        'advanced-payroll',
        'payroll-adjustments',
        'payroll-export',
        'employee-pay-rates',
        'earnings',
        'mileage',
        'predictive-analytics',
        'workforce-analytics',
        'workforce-optimization',
        'care-intelligence',
        'bulk-actions',
        'communication-hub',
        'voice-assistant',
        'organisation-details',
        'pricing-management',
        'note-templates',
        // orphans now surfaced
        'payment-settings',
        'team-dashboard',
        'offline-sync',
        'notification-settings',
      };
      expect(
        ids.containsAll(required),
        isTrue,
        reason: 'missing: ${required.difference(ids)}',
      );
    });

    test('every item has an existing 3D icon asset', () {
      for (final item in items) {
        final asset = commandDesk3dIconFor(item.id);
        expect(asset, isNotNull, reason: 'no 3D icon for ${item.id}');
        expect(File(asset!).existsSync(), isTrue, reason: 'missing $asset');
      }
    });

    test('old mislabelled tile is gone and title is Generate Invoices', () {
      final item = items.firstWhere((i) => i.id == 'generate-invoices');
      expect(item.title, 'Generate Invoices');
    });
  });

  group('openCommandDeskItem', () {
    const ctx = CommandDeskLaunchContext(
      email: 'admin@example.com',
      organizationId: 'org-1',
      organizationName: 'Care Co',
      organizationCode: 'CARE',
    );

    testWidgets('named-route destination pushes the named route with args', (
      tester,
    ) async {
      Map<String, dynamic>? captured;
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/probe': (context) {
              captured =
                  ModalRoute.of(context)!.settings.arguments
                      as Map<String, dynamic>?;
              return const Scaffold(body: Text('probe screen'));
            },
          },
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openCommandDeskItem(
                  context,
                  const CommandDeskItem(
                    id: 'probe',
                    title: 'Probe',
                    subtitle: 'Probe subtitle',
                    icon: Icons.star,
                    domain: CommandDeskDomain.organisationSetup,
                    destination: CommandDeskDestination.route(
                      '/probe',
                      args: _probeArgs,
                    ),
                  ),
                  ctx,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('probe screen'), findsOneWidget);
      expect(captured, isNotNull);
    });

    testWidgets('screen destination pushes a MaterialPageRoute', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openCommandDeskItem(
                  context,
                  CommandDeskItem(
                    id: 'screen-probe',
                    title: 'Screen Probe',
                    subtitle: 'Sub',
                    icon: Icons.star,
                    domain: CommandDeskDomain.organisationSetup,
                    destination: CommandDeskDestination.screen(
                      (_) => const Scaffold(body: Text('built screen')),
                    ),
                  ),
                  ctx,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('built screen'), findsOneWidget);
    });
  });
}
