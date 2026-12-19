import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/invoice_providers.dart';
import 'package:carenest/app/features/invoice/services/enhanced_invoice_service.dart';
import 'package:carenest/app/features/invoice/viewmodels/automatic_invoice_viewmodel.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  final Map<String, Map<String, dynamic>> assignmentsByEmail;

  _FakeApiMethod({Map<String, Map<String, dynamic>>? assignmentsByEmail})
    : assignmentsByEmail = assignmentsByEmail ?? const {};

  @override
  Future<Map<String, dynamic>> getOrganizationEmployees(
    String organizationId,
  ) async {
    return {
      'success': true,
      'employees': [
        {'_id': 'u1', 'email': 'grace@example.com', 'firstName': 'Grace', 'lastName': 'Hopper'},
        {'_id': 'u2', 'email': 'alan@example.com', 'firstName': 'Alan', 'lastName': 'Turing'},
      ],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getClientsByOrganizationId(
    String organizationId,
  ) async {
    return [
      {'_id': 'c1', 'clientEmail': 'ada@example.com', 'clientName': 'Ada Nguyen'},
    ];
  }

  @override
  Future<Map<String, dynamic>> getUserAssignments(String email) async {
    return assignmentsByEmail[email] ??
        {'success': false, 'statusCode': '500', 'message': 'Assignments service error'};
  }
}

class _FakeEnhancedInvoiceService extends EnhancedInvoiceService {
  _FakeEnhancedInvoiceService(
    super.ref,
    super.apiMethod, {
    required this.pdfPaths,
    required List<Map<String, dynamic>> invoiceList,
  }) : _invoiceList = invoiceList;

  final List<String> pdfPaths;
  final List<Map<String, dynamic>> _invoiceList;

  @override
  List<Map<String, dynamic>> get invoices => _invoiceList;

  @override
  Future<List<String>> generateInvoicesWithPricing(
    BuildContext context, {
    List<Map<String, dynamic>>? selectedEmployeesAndClients,
    String? organizationId,
    bool validatePrices = true,
    bool allowPriceCapOverride = false,
    bool includeDetailedPricingInfo = true,
    bool applyTax = true,
    required double taxRate,
    bool includeExpenses = true,
    List<File>? attachedPhotos,
    String? photoDescription,
    List<File>? additionalAttachments,
    Map<String, Map<String, dynamic>>? priceOverrides,
    bool useAdminBankDetails = false,
    DateTime? startDate,
    DateTime? endDate,
    String? invoiceType,
    bool applyMinEngagement = true,
    Map<String, dynamic>? recurrence,
    bool allowBlockedItems = false,
    String? blockedOverrideReason,
  }) async {
    return pdfPaths;
  }
}

void main() {
  testWidgets('records skipped employees when assignment lookups fail', (
    tester,
  ) async {
    final api = _FakeApiMethod(
      assignmentsByEmail: {
        'grace@example.com': {
          'success': true,
          'assignments': [
            {'clientEmail': 'ada@example.com', 'clientId': 'c1'},
          ],
        },
      },
    );
    late BuildContext capturedContext;
    final container = ProviderContainer(
      overrides: [
        app_providers.apiMethodProvider.overrideWithValue(api),
        enhancedInvoiceServiceProvider.overrideWith(
          (ref) => _FakeEnhancedInvoiceService(
            ref,
            api,
            pdfPaths: ['/tmp/invoice_1.pdf'],
            invoiceList: [
              {'invoiceNumber': 'INV-1', 'clientName': 'Ada Nguyen'},
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final notifier = container.read(automaticInvoiceViewModelProvider.notifier);
    final pdfPaths = await notifier.generateAutomaticInvoices(
      capturedContext,
      organizationId: 'org1',
      invoiceType: 'client',
    );
    final state = container.read(automaticInvoiceViewModelProvider);
    expect(pdfPaths, ['/tmp/invoice_1.pdf']);
    expect(state.isCompleted, isTrue);
    expect(state.skippedEmployees, hasLength(1));
    expect(state.skippedEmployees.first['email'], 'alan@example.com');
    expect(
      state.skippedEmployees.first['reason'],
      contains('Could not load assignments'),
    );
  });

  testWidgets('reports an error when no invoices are generated', (
    tester,
  ) async {
    final api = _FakeApiMethod(
      assignmentsByEmail: {
        'grace@example.com': {
          'success': true,
          'assignments': [
            {'clientEmail': 'ada@example.com', 'clientId': 'c1'},
          ],
        },
      },
    );
    late BuildContext capturedContext;
    final container = ProviderContainer(
      overrides: [
        app_providers.apiMethodProvider.overrideWithValue(api),
        enhancedInvoiceServiceProvider.overrideWith(
          (ref) => _FakeEnhancedInvoiceService(
            ref,
            api,
            pdfPaths: const [],
            invoiceList: const [],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final notifier = container.read(automaticInvoiceViewModelProvider.notifier);
    final pdfPaths = await notifier.generateAutomaticInvoices(
      capturedContext,
      organizationId: 'org1',
      invoiceType: 'client',
    );
    final state = container.read(automaticInvoiceViewModelProvider);
    expect(pdfPaths, isEmpty);
    expect(state.isCompleted, isFalse);
    expect(state.errorMessage, contains('No invoices were generated'));
  });
}
