import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/invoice_providers.dart';
import 'package:carenest/app/features/admin/utils/employee_invoice_payload.dart';
import 'package:carenest/app/features/admin/utils/employee_invoice_validation.dart';
import 'package:carenest/app/features/admin/viewmodels/bank_details_viewmodel.dart';
import 'package:carenest/app/features/admin/views/bank_details_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/utils/registration_policy_ui.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/utils/pdf/pdf_viewer_io.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/config/environment.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class EmployeeInvoiceGenerationView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String? organizationName;

  const EmployeeInvoiceGenerationView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    this.organizationName,
  });

  @override
  ConsumerState<EmployeeInvoiceGenerationView> createState() =>
      _EmployeeInvoiceGenerationViewState();
}

class _EmployeeInvoiceEmployeeState {
  final String email;
  final String id;
  final String name;
  final bool allClientsMode;
  final String selectedClientEmail;
  final List<Map<String, dynamic>> clients;
  final bool isLoadingClients;
  final bool isLoadingBankDetails;
  final Map<String, dynamic>? bankDetails;
  final String bankDetailsError;

  const _EmployeeInvoiceEmployeeState({
    required this.email,
    required this.id,
    required this.name,
    required this.allClientsMode,
    required this.selectedClientEmail,
    required this.clients,
    required this.isLoadingClients,
    required this.isLoadingBankDetails,
    required this.bankDetails,
    required this.bankDetailsError,
  });

  _EmployeeInvoiceEmployeeState copyWith({
    String? email,
    String? id,
    String? name,
    bool? allClientsMode,
    String? selectedClientEmail,
    List<Map<String, dynamic>>? clients,
    bool? isLoadingClients,
    bool? isLoadingBankDetails,
    Map<String, dynamic>? bankDetails,
    String? bankDetailsError,
  }) {
    return _EmployeeInvoiceEmployeeState(
      email: email ?? this.email,
      id: id ?? this.id,
      name: name ?? this.name,
      allClientsMode: allClientsMode ?? this.allClientsMode,
      selectedClientEmail: selectedClientEmail ?? this.selectedClientEmail,
      clients: clients ?? this.clients,
      isLoadingClients: isLoadingClients ?? this.isLoadingClients,
      isLoadingBankDetails: isLoadingBankDetails ?? this.isLoadingBankDetails,
      bankDetails: bankDetails ?? this.bankDetails,
      bankDetailsError: bankDetailsError ?? this.bankDetailsError,
    );
  }

  bool get bankDetailsComplete {
    final data = bankDetails ?? const <String, dynamic>{};
    final bankName = data['bankName']?.toString() ?? '';
    final accountName = data['accountName']?.toString() ?? '';
    final bsb = data['bsb']?.toString() ?? '';
    final accountNumber = data['accountNumber']?.toString() ?? '';
    return bankDetailsError.isEmpty &&
        bankName.isNotEmpty &&
        accountName.isNotEmpty &&
        bsb.isNotEmpty &&
        accountNumber.isNotEmpty;
  }

  String get selectedClientDisplayName {
    if (allClientsMode) return 'All participants';
    if (selectedClientEmail.isEmpty) return 'No participant selected';
    for (final client in clients) {
      if ((client['clientEmail']?.toString() ?? '') == selectedClientEmail) {
        return _displayPersonName(
          client['clientName'],
          fallback: 'Participant',
        );
      }
    }
    return 'Participant';
  }
}

class _GeneratedPdfResult {
  final String pdfPath;
  final List<String> receiptUrls;

  const _GeneratedPdfResult({required this.pdfPath, required this.receiptUrls});
}

class _EmployeeInvoiceGenerationViewState
    extends ConsumerState<EmployeeInvoiceGenerationView> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  late final ApiMethod _api;
  late final TextEditingController _taxRateController;

  Map<String, _EmployeeInvoiceEmployeeState> _selectedEmployeesByEmail = {};

  bool _isLoadingEmployees = true;
  bool _isGenerating = false;

  String? _loadError;
  String? _generateError;

  List<Map<String, dynamic>> _employees = [];

  bool _includeExpenses = false;
  // Unregistered-provider registration policy (blocked categories +
  // modifier clamps). Toggle off to pre-allow blocked supports without
  // the per-generation include-anyway dialog.
  bool _enforceRegistrationPolicy = true;
  bool _includeTax = false;
  bool _applyMinEngagement = true; // Default to true (SCHADS standard)
  double _taxRate = 0.10;

  DateTimeRange? _dateRange;

  List<_GeneratedPdfResult> _generatedResults = [];

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
    _taxRateController = TextEditingController(
      text: (_taxRate * 100).toStringAsFixed(1),
    );
    final now = DateTime.now();
    _dateRange = DateTimeRange(
      start: DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 30)),
      end: DateTime(now.year, now.month, now.day),
    );
    _fetchEmployees();
  }

  @override
  void dispose() {
    _taxRateController.dispose();
    super.dispose();
  }

  Future<void> _fetchEmployees() async {
    setState(() {
      _isLoadingEmployees = true;
      _loadError = null;
      _employees = [];
    });

    try {
      final resp = await _api.getOrganizationEmployees(widget.organizationId);
      if (resp['success'] == true && resp['employees'] is List) {
        final list = (resp['employees'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
        setState(() {
          _employees = list;
          _isLoadingEmployees = false;
        });
        return;
      }
      setState(() {
        _isLoadingEmployees = false;
        _loadError = resp['message']?.toString() ?? 'Failed to load employees';
      });
    } catch (e) {
      setState(() {
        _isLoadingEmployees = false;
        _loadError = 'Error loading employees: $e';
      });
    }
  }

  void _updateSelectedEmployee(
    String email,
    _EmployeeInvoiceEmployeeState Function(_EmployeeInvoiceEmployeeState)
    update,
  ) {
    final current = _selectedEmployeesByEmail[email];
    if (current == null) return;
    setState(() {
      _selectedEmployeesByEmail = {
        ..._selectedEmployeesByEmail,
        email: update(current),
      };
    });
  }

  Future<void> _toggleEmployee(Map<String, dynamic> employee) async {
    final email = employee['email']?.toString() ?? '';
    final first = employee['firstName']?.toString() ?? '';
    final last = employee['lastName']?.toString() ?? '';
    final rawName = ('$first $last').trim().isNotEmpty
        ? ('$first $last').trim()
        : (employee['name']?.toString() ?? '');
    final name = _displayPersonName(rawName, fallback: 'Employee');
    final id = employee['_id']?.toString() ?? '';

    if (email.isEmpty) return;

    if (_selectedEmployeesByEmail.containsKey(email)) {
      setState(() {
        final next = {..._selectedEmployeesByEmail};
        next.remove(email);
        _selectedEmployeesByEmail = next;
        _generateError = null;
        _generatedResults = [];
      });
      return;
    }

    setState(() {
      _selectedEmployeesByEmail = {
        ..._selectedEmployeesByEmail,
        email: _EmployeeInvoiceEmployeeState(
          email: email,
          id: id,
          name: name,
          allClientsMode: true,
          selectedClientEmail: '',
          clients: const [],
          isLoadingClients: true,
          isLoadingBankDetails: true,
          bankDetails: null,
          bankDetailsError: '',
        ),
      };
      _generateError = null;
      _generatedResults = [];
    });

    await Future.wait([
      _fetchClientsForEmployee(email),
      _fetchEmployeeBankDetails(email),
    ]);
  }

  Future<void> _fetchClientsForEmployee(String employeeEmail) async {
    if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;
    _updateSelectedEmployee(
      employeeEmail,
      (e) => e.copyWith(isLoadingClients: true, clients: const []),
    );

    try {
      final resp = await _api.getUserAssignments(employeeEmail);
      if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;

      if (resp['success'] == true && resp['assignments'] is List) {
        final list = (resp['assignments'] as List)
            .whereType<Map<String, dynamic>>()
            .map(
              (a) => {
                'clientId': a['clientId']?.toString() ?? '',
                'clientEmail': a['clientEmail']?.toString() ?? '',
                'clientName': _displayPersonName(
                  a['clientName'],
                  fallback: 'Participant',
                ),
              },
            )
            .where((c) => (c['clientEmail'] ?? '').toString().isNotEmpty)
            .toList();

        _updateSelectedEmployee(employeeEmail, (e) {
          final selectedEmail = e.selectedClientEmail;
          final validSelected =
              selectedEmail.isEmpty ||
              list.any(
                (c) => (c['clientEmail']?.toString() ?? '') == selectedEmail,
              );
          return e.copyWith(
            clients: list,
            isLoadingClients: false,
            selectedClientEmail: validSelected ? selectedEmail : '',
          );
        });
        return;
      }

      _updateSelectedEmployee(
        employeeEmail,
        (e) => e.copyWith(isLoadingClients: false, clients: const []),
      );
    } catch (_) {
      if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;
      _updateSelectedEmployee(
        employeeEmail,
        (e) => e.copyWith(isLoadingClients: false, clients: const []),
      );
    }
  }

  Future<void> _fetchEmployeeBankDetails(String employeeEmail) async {
    if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;
    _updateSelectedEmployee(
      employeeEmail,
      (e) => e.copyWith(
        isLoadingBankDetails: true,
        bankDetails: null,
        bankDetailsError: '',
      ),
    );

    try {
      final resp = await _api.getBankDetailsForUserEmail(
        employeeEmail,
        widget.organizationId,
      );
      if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;

      if (resp['success'] == true && resp['data'] is Map<String, dynamic>) {
        final data = resp['data'] as Map<String, dynamic>;
        final bankName = data['bankName']?.toString() ?? '';
        final accountName = data['accountName']?.toString() ?? '';
        final bsb = data['bsb']?.toString() ?? '';
        final accountNumber = data['accountNumber']?.toString() ?? '';

        final error =
            (bankName.isEmpty ||
                accountName.isEmpty ||
                bsb.isEmpty ||
                accountNumber.isEmpty)
            ? 'Employee bank details are incomplete. Please update them before generating.'
            : '';

        _updateSelectedEmployee(
          employeeEmail,
          (e) => e.copyWith(
            bankDetails: data,
            bankDetailsError: error,
            isLoadingBankDetails: false,
          ),
        );
        return;
      }

      _updateSelectedEmployee(
        employeeEmail,
        (e) => e.copyWith(
          isLoadingBankDetails: false,
          bankDetailsError: _friendlyBankDetailsError(
            resp['message']?.toString(),
            employeeName: _displayPersonName(e.name, fallback: 'Employee'),
          ),
        ),
      );
    } catch (e) {
      if (!_selectedEmployeesByEmail.containsKey(employeeEmail)) return;
      _updateSelectedEmployee(
        employeeEmail,
        (s) => s.copyWith(
          isLoadingBankDetails: false,
          bankDetailsError: _friendlyBankDetailsError(
            e.toString(),
            employeeName: _displayPersonName(s.name, fallback: 'Employee'),
          ),
        ),
      );
    }
  }

  EmployeeInvoiceValidationResult get _validationResult {
    final selections = _selectedEmployeesByEmail.values
        .map(
          (e) => EmployeeInvoiceEmployeeSelection(
            employeeEmail: e.email,
            employeeName: e.name.isNotEmpty ? e.name : 'Employee',
            allClientsMode: e.allClientsMode,
            selectedClientEmail: e.selectedClientEmail,
            hasClients: e.clients.isNotEmpty,
            bankDetailsComplete: e.bankDetailsComplete,
          ),
        )
        .toList();

    return validateMultiEmployeeInvoiceConfig(
      employees: selections,
      dateRange: _dateRange,
      includeTax: _includeTax,
      taxRate: _taxRate,
    );
  }

  Future<void> _pickDateRange() async {
    final initial =
        _dateRange ??
        DateTimeRange(
          start: DateTime.now().subtract(const Duration(days: 30)),
          end: DateTime.now(),
        );

    final picked = await showBauhausDateRangePicker(
      context: context,
      initialStart: initial.start,
      initialEnd: initial.end,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 1),
    );

    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
    }
  }

  List<String> _extractReceiptUrlsFromInvoice(Map<String, dynamic> invoice) {
    final List<String> urls = [];
    String mapToDownloadUrl(String value) {
      final resolved = AppConfig.resolveResourceUrl(value);
      if (AppConfig.isPrivateR2StorageUrl(resolved)) {
        return AppConfig.buildFilesProxyUrl(resolved);
      }
      return AppConfig.buildFilesDownloadUrl(resolved);
    }

    final expenses = invoice['expenses'] as List<dynamic>? ?? [];
    for (final exp in expenses) {
      if (exp is! Map<String, dynamic>) continue;
      final direct = exp['receiptUrl']?.toString() ?? '';
      if (direct.isNotEmpty) {
        urls.add(mapToDownloadUrl(direct));
      }
      final files = exp['receiptFiles'] as List<dynamic>? ?? [];
      for (final f in files) {
        final u = f?.toString() ?? '';
        if (u.isNotEmpty) {
          urls.add(mapToDownloadUrl(u));
        }
      }
      final photos = exp['receiptPhotos'] as List<dynamic>? ?? [];
      for (final p in photos) {
        final u = p?.toString() ?? '';
        if (u.isNotEmpty) {
          urls.add(mapToDownloadUrl(u));
        }
      }
    }
    final seen = <String>{};
    return urls.where((u) => seen.add(u)).toList();
  }

  Future<void> _generate() async {
    HapticFeedback.selectionClick();

    final validation = _validationResult;
    if (!validation.isValid) {
      _showSnackBar(validation.message, isError: true);
      return;
    }

    final inputs = _selectedEmployeesByEmail.values
        .map(
          (e) => EmployeeInvoiceEmployeePayloadInput(
            employeeEmail: e.email,
            employeeName: e.name.isNotEmpty ? e.name : 'Employee',
            employeeId: e.id,
            allClientsMode: e.allClientsMode,
            selectedClientEmail: e.selectedClientEmail,
            clients: e.clients,
          ),
        )
        .toList();

    final selectionPayload = buildEmployeeInvoiceSelectionsPayload(
      organizationId: widget.organizationId,
      employees: inputs,
    );

    _showSnackBar('Generating invoice PDFs...');

    setState(() {
      _isGenerating = true;
      _generateError = null;
      _generatedResults = [];
    });

    try {
      final service = ref.read(enhancedInvoiceServiceProvider);
      final start = _dateRange!.start;
      final end = _dateRange!.end;

      Future<List<String>> runGeneration({
        bool allowBlocked = false,
        String? reason,
      }) {
        return service.generateInvoicesWithPricing(
          context,
          selectedEmployeesAndClients: selectionPayload,
          organizationId: widget.organizationId,
          validatePrices: false,
          includeDetailedPricingInfo: false,
          applyTax: _includeTax,
          taxRate: _includeTax ? _taxRate : 0.0,
          includeExpenses: _includeExpenses,
          useAdminBankDetails: false,
          startDate: start,
          endDate: end,
          invoiceType: 'employee',
          applyMinEngagement: _applyMinEngagement,
          allowBlockedItems: allowBlocked,
          blockedOverrideReason: reason,
        );
      }

      void applyResults(List<String> generatedPaths) {
        final unique = _dedupePdfPaths(generatedPaths);
        final invoices = service.invoices;
        final results = <_GeneratedPdfResult>[];
        for (int i = 0; i < unique.length; i++) {
          final dynamic rawInvoice = i < invoices.length ? invoices[i] : null;
          final invoice = rawInvoice is Map
              ? Map<String, dynamic>.from(rawInvoice)
              : <String, dynamic>{};
          final List<String> receipts = _includeExpenses
              ? _extractReceiptUrlsFromInvoice(invoice)
              : const <String>[];
          results.add(
            _GeneratedPdfResult(pdfPath: unique[i], receiptUrls: receipts),
          );
        }
        setState(() {
          _generatedResults = results;
          _isGenerating = false;
        });
      }

      var paths = await runGeneration(
        allowBlocked: !_enforceRegistrationPolicy,
      );
      applyResults(paths);

      // Registration policy: report clamped quotes and blocked-category
      // exclusions; offer the documented include-anyway override.
      final l10nGen = AppLocalizations.of(context)!;
      final notes = service.registrationNotes;
      final clamped = notes.where((n) => n['clamped'] == true).toList();
      final blocked = notes.where((n) => n['blocked'] == true).toList();

      if (clamped.isNotEmpty) {
        _showSnackBar(l10nGen.invoiceRegClampedNote(clamped.length));
      }

      if (blocked.isNotEmpty && mounted) {
        final reason = await promptBlockedInclusion(context, blocked);
        if (reason != null && mounted) {
          setState(() => _isGenerating = true);
          paths = await runGeneration(allowBlocked: true, reason: reason);
          applyResults(paths);
        } else if (mounted) {
          _showSnackBar(l10nGen.invoiceRegBlockedExcluded(blocked.length));
        }
      }

      if (paths.isEmpty) {
        _showSnackBar('Invoice generation returned no PDFs.', isError: true);
        return;
      }

      HapticFeedback.lightImpact();
      _showSnackBar(
        'Generated ${_dedupePdfPaths(paths).length} invoice PDF(s).',
      );
    } catch (e) {
      final errorText = _friendlyGenerateError(e);
      setState(() {
        _isGenerating = false;
        _generateError = errorText;
      });
      _showSnackBar(errorText, isError: true);
    }
  }

  bool _isBankDetailsMissingMessage(String text) {
    final lower = text.toLowerCase();
    return lower.contains('bank details not found') ||
        lower.contains('bank details are not set') ||
        lower.contains('bank_details_not_set') ||
        (lower.contains('route not found') && lower.contains('getbankdetails'));
  }

  String _friendlyBankDetailsError(
    String? raw, {
    required String employeeName,
  }) {
    final original = (raw ?? '').trim();
    final fallback =
        '$employeeName bank details are not set yet. Set now to continue, or choose later.';
    if (original.isEmpty) return fallback;

    if (_isBankDetailsMissingMessage(original)) return fallback;

    final lower = original.toLowerCase();
    if (lower.contains('/api/') || lower.contains('route not found')) {
      return fallback;
    }
    if (lower.contains('failed to load bank details')) {
      return fallback;
    }
    return original;
  }

  String _friendlyGenerateError(Object error) {
    final message = error.toString();
    final lower = message.toLowerCase();

    if (message.contains('BANK_DETAILS_NOT_FOUND') ||
        message.contains('BANK_DETAILS_REQUIRED') ||
        _isBankDetailsMissingMessage(message)) {
      return 'Bank details are missing. Set bank details first, then generate invoices again.';
    }

    if (lower.contains('/api/') && lower.contains('route not found')) {
      return 'A required service route was unavailable. Please try again.';
    }

    return 'Failed to generate invoices: $message';
  }

  Future<void> _openBankDetailsAndReturn(String employeeEmail) async {
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => const BankDetailsView(scope: BankDetailsScope.personal),
      ),
    );
    if (!mounted) return;

    await _fetchEmployeeBankDetails(employeeEmail);
    final refreshed = _selectedEmployeesByEmail[employeeEmail];
    final stillMissing =
        refreshed != null && refreshed.bankDetailsError.isNotEmpty;

    _showSnackBar(
      stillMissing
          ? 'Bank details are still missing for this employee.'
          : 'Bank details updated. Continue invoice generation.',
      isError: stillMissing,
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final bg = isError ? t.error : t.lime;
    final fg = terminalInkOn(bg);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(size: 11.5, weight: FontWeight.w700, color: fg),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.line, width: 1.5),
        ),
        margin: const EdgeInsets.all(14),
      ),
    );
  }

  List<String> _dedupePdfPaths(List<String> paths) {
    final seen = <String>{};
    final deduped = <String>[];
    for (final path in paths) {
      final normalized = path.trim();
      if (normalized.isEmpty) continue;
      if (seen.add(normalized)) {
        deduped.add(normalized);
      }
    }
    return deduped;
  }

  String _maskAccountNumber(String raw) {
    final clean = raw.trim();
    if (clean.length < 4) return '****';
    return '${'*' * (clean.length - 4)}${clean.substring(clean.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final showBottomBar =
        !_isLoadingEmployees && !(_loadError != null && _employees.isEmpty);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'WORKER INVOICE',
        subtitle: widget.organizationName,
      ),
      body: _isLoadingEmployees
          ? _buildCenteredLoader('LOADING EMPLOYEES...')
          : (_loadError != null && _employees.isEmpty)
          ? _buildErrorState(_loadError!)
          : _buildContent(),
      bottomNavigationBar: showBottomBar
          ? TerminalBottomActionBar(
              child: TerminalActionButton(
                label: _isGenerating ? 'GENERATING PDF...' : 'GENERATE →',
                isLoading: _isGenerating,
                onPressed:
                    (_selectedEmployeesByEmail.isNotEmpty && !_isGenerating)
                    ? _generate
                    : null,
              ),
            )
          : null,
    );
  }

  Widget _buildCenteredLoader(String label) {
    return Center(
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(color: t.lime, strokeWidth: 3),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: BauhausErrorState(
          title: 'Unable to Load Employees',
          message: message,
          onRetry: _fetchEmployees,
        ),
      ),
    );
  }

  Widget _buildContent() {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final selected = _selectedEmployeesByEmail.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final readyCount = selected.where((e) {
      final hasClient = e.allClientsMode || e.selectedClientEmail.isNotEmpty;
      return hasClient &&
          e.bankDetailsComplete &&
          !e.isLoadingBankDetails &&
          !e.isLoadingClients;
    }).length;
    final allReady = selected.isNotEmpty && readyCount == selected.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        _buildHeroBanner(selected: selected, allReady: allReady),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: 'WORKERS',
                value: selected.length.toString().padLeft(2, '0'),
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'READY',
                value: readyCount.toString().padLeft(2, '0'),
                accent: allReady ? t.lime : t.orange,
                valueColor: selected.isEmpty
                    ? t.text
                    : (allReady ? t.lime : t.orange),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'TAX',
                value: _includeTax
                    ? '${(_taxRate * 100).toStringAsFixed(0)}%'
                    : 'OFF',
                accent: _includeTax ? t.cobalt : t.line,
                valueColor: _includeTax ? t.lime : t.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildSelectionColumn(selected)),
              const SizedBox(width: 14),
              Expanded(child: _buildConfigurationColumn(selected)),
            ],
          )
        else ...[
          _buildSelectionColumn(selected),
          const SizedBox(height: 16),
          _buildConfigurationColumn(selected),
        ],
      ],
    );
  }

  Widget _buildHeroBanner({
    required List<_EmployeeInvoiceEmployeeState> selected,
    required bool allReady,
  }) {
    final df = DateFormat('dd MMM yyyy');
    final range = _dateRange;
    final rangeText = range != null
        ? '${df.format(range.start).toUpperCase()} – ${df.format(range.end).toUpperCase()}'
        : 'SELECT PAY PERIOD';

    final title = selected.isEmpty
        ? 'SELECT SUPPORT WORKER'
        : selected.length == 1
        ? selected.first.name
        : '${selected.length} WORKERS SELECTED';

    final chipLabel = selected.isEmpty
        ? 'IDLE'
        : allReady
        ? 'READY'
        : 'ACTION REQ';
    final chipColor = selected.isEmpty
        ? t.muted
        : allReady
        ? t.lime
        : t.orange;

    return TerminalContextBanner(
      label: 'SUPPORT WORKER // BILLING',
      title: title,
      subtitle: widget.organizationName?.isNotEmpty == true
          ? widget.organizationName
          : 'Employee payout invoice generator',
      accent: allReady ? t.lime : t.cobalt,
      trailing: TerminalStatusChip(
        label: chipLabel,
        color: chipColor,
        filled: false,
        fontSize: 9.5,
      ),
      footer: InkWell(
        onTap: _pickDateRange,
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 15, color: t.lime),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'PAY PERIOD: $rangeText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down, size: 18, color: t.muted),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionColumn(List<_EmployeeInvoiceEmployeeState> selected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '01 // SELECT WORKERS',
          trailing: '${_employees.length} STAFF',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        _buildEmployeesList(),
        const SizedBox(height: 16),
        TerminalSectionBar(
          title: '02 // WORKER CONFIG',
          trailing: '${selected.length} SELECTED',
          accent: selected.isEmpty ? t.line : t.cobalt,
        ),
        const SizedBox(height: 8),
        if (selected.isEmpty)
          _hintBox('Select one or more employees above to configure clients.')
        else
          for (var i = 0; i < selected.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildEmployeeConfigCard(selected[i]),
          ],
      ],
    );
  }

  Widget _buildConfigurationColumn(
    List<_EmployeeInvoiceEmployeeState> selected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '03 // INVOICE OPTIONS',
          trailing: 'NDIS LINE ITEMS',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        _buildOptionsPanel(),
        const SizedBox(height: 16),
        TerminalSectionBar(
          title: '04 // BANK DETAILS',
          trailing: 'WORKER PAYOUT',
          subtitle: 'Admin bank details will not be used.',
          accent: t.cobalt,
        ),
        const SizedBox(height: 8),
        _buildBankSummaryPanel(selected),
        if ((_generateError ?? '').isNotEmpty) ...[
          const SizedBox(height: 12),
          TerminalNoticeBanner(
            label: 'ERROR',
            message: _generateError!,
            isError: true,
          ),
        ],
        if (_generatedResults.isNotEmpty) ...[
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: '05 // GENERATED PDFS',
            trailing: '${_generatedResults.length} FILES',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          _buildGeneratedPdfsPanel(),
        ],
      ],
    );
  }

  Widget _buildEmployeesList() {
    if (_employees.isEmpty) {
      return _hintBox('No employees found for this organisation.');
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 264),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _employees.length,
        separatorBuilder: (_, _) =>
            Divider(height: 1, thickness: 1, color: t.line),
        itemBuilder: (context, index) {
          final e = _employees[index];
          final email = e['email']?.toString() ?? '';
          final first = e['firstName']?.toString() ?? '';
          final last = e['lastName']?.toString() ?? '';
          final rawName = ('$first $last').trim().isNotEmpty
              ? ('$first $last').trim()
              : (e['name']?.toString() ?? '');
          final name = _displayPersonName(rawName, fallback: 'Employee');
          final isSelected =
              email.isNotEmpty && _selectedEmployeesByEmail.containsKey(email);

          return InkWell(
            onTap: () => _toggleEmployee(e),
            child: Container(
              color: isSelected
                  ? t.primaryContainer.withValues(alpha: t.isLight ? 0.5 : 0.45)
                  : Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  TerminalMonogramTile(
                    name: name,
                    accent: isSelected ? t.lime : t.cobalt,
                    filled: isSelected,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 14,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSelected ? 'SELECTED' : 'SUPPORT WORKER',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: isSelected ? t.lime : t.muted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isSelected ? t.lime : t.card,
                      border: Border.all(
                        color: isSelected ? t.lime : t.line,
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? Icon(Icons.check, size: 15, color: t.onPrimary)
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmployeeConfigCard(_EmployeeInvoiceEmployeeState employee) {
    final hasClientSelectionError =
        !employee.allClientsMode && employee.selectedClientEmail.isEmpty;
    final hasBankError = employee.bankDetailsError.isNotEmpty;
    final isLoading =
        employee.isLoadingClients || employee.isLoadingBankDetails;
    final isValid = !hasClientSelectionError && !hasBankError && !isLoading;
    final accent = isLoading ? t.cobalt : (isValid ? t.lime : t.orange);

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          collapsedIconColor: t.muted,
          iconColor: t.lime,
          leading: TerminalMonogramTile(
            name: employee.name,
            accent: accent,
            size: 36,
          ),
          title: Text(
            employee.name.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.display(size: 14, weight: FontWeight.w800, color: t.text),
          ),
          subtitle: Text(
            employee.selectedClientDisplayName.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.5,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: t.cobalt,
                  ),
                )
              else
                TerminalStatusChip(
                  label: isValid ? 'OK' : (hasBankError ? 'BANK' : 'CLIENT'),
                  color: accent,
                  filled: !isValid,
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                ),
              const SizedBox(width: 6),
              Icon(Icons.expand_more, size: 20, color: t.muted),
            ],
          ),
          children: [
            Divider(color: t.line, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TerminalFilterBar(
                    labels: const ['ALL CLIENTS', 'SPECIFIC CLIENT'],
                    selectedIndex: employee.allClientsMode ? 0 : 1,
                    onSelected: (index) {
                      if (index == 0) {
                        _updateSelectedEmployee(
                          employee.email,
                          (e) => e.copyWith(
                            allClientsMode: true,
                            selectedClientEmail: '',
                          ),
                        );
                      } else {
                        _updateSelectedEmployee(
                          employee.email,
                          (e) => e.copyWith(allClientsMode: false),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildEmployeeClientsList(employee),
                  if (hasClientSelectionError) ...[
                    const SizedBox(height: 10),
                    TerminalNoticeBanner(
                      label: 'CLIENT',
                      message:
                          'Select a participant for ${employee.name} (specific-client mode).',
                      isError: true,
                    ),
                  ],
                  if (hasBankError) ...[
                    const SizedBox(height: 10),
                    _buildBankDetailsErrorBox(employee),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployeeClientsList(_EmployeeInvoiceEmployeeState employee) {
    if (employee.isLoadingClients) {
      return _hintBox('Loading participants...');
    }
    if (employee.clients.isEmpty) {
      return _hintBox('No participants assigned.');
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 196),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: employee.clients.length,
        separatorBuilder: (_, _) =>
            Divider(height: 1, thickness: 1, color: t.line),
        itemBuilder: (context, index) {
          final c = employee.clients[index];
          final email = c['clientEmail']?.toString() ?? '';
          final name = _displayPersonName(
            c['clientName'],
            fallback: 'Participant',
          );
          final isSelected =
              !employee.allClientsMode && email == employee.selectedClientEmail;
          final isDisabled = employee.allClientsMode;

          return InkWell(
            onTap: isDisabled
                ? null
                : () => _updateSelectedEmployee(
                    employee.email,
                    (e) => e.copyWith(selectedClientEmail: email),
                  ),
            child: Container(
              color: isSelected
                  ? t.primaryContainer.withValues(alpha: 0.45)
                  : Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    color: isSelected
                        ? t.lime
                        : (isDisabled ? t.line : t.muted),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 12.5,
                        weight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isDisabled ? t.muted : t.text,
                      ),
                    ),
                  ),
                  if (isSelected) Icon(Icons.check, size: 15, color: t.lime),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBankDetailsErrorBox(_EmployeeInvoiceEmployeeState employee) {
    final text = employee.bankDetailsError;
    final showActions = _isBankDetailsMissingMessage(text);

    if (!showActions) {
      return TerminalNoticeBanner(label: 'BANK', message: text, isError: true);
    }

    return TerminalPanel(
      color: t.error.withValues(alpha: t.isLight ? 0.1 : 0.12),
      borderColor: t.error,
      borderWidth: 1.5,
      stripeColor: t.error,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w600,
              color: t.text,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'SET NOW',
                  height: 36,
                  background: t.lime,
                  foreground: t.onPrimary,
                  onPressed: () => _openBankDetailsAndReturn(employee.email),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'LATER',
                  outlined: true,
                  height: 36,
                  borderColor: t.line,
                  foreground: t.text,
                  onPressed: () => _showSnackBar(
                    'You can set bank details later from Bank Details.',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsPanel() {
    final enabled = _selectedEmployeesByEmail.isNotEmpty;
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildSwitchRow(
            title: 'Apply Minimum Engagement (2h)',
            subtitle: 'Adjust short shifts (< 2h) to 2 hours.',
            value: _applyMinEngagement,
            enabled: enabled,
            onChanged: (v) => setState(() => _applyMinEngagement = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSwitchRow(
            title: 'Include Approved Expenses',
            subtitle: 'Attach eligible receipt URLs to PDFs.',
            value: _includeExpenses,
            enabled: enabled,
            onChanged: (v) => setState(() => _includeExpenses = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSwitchRow(
            title: 'Enforce Unregistered-Provider Policy',
            subtitle:
                'Block non-invoicable supports and clamp modifiers to unregistered caps.',
            value: _enforceRegistrationPolicy,
            enabled: enabled,
            onChanged: (v) => setState(() => _enforceRegistrationPolicy = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSwitchRow(
            title: 'Include Tax',
            subtitle: 'Apply GST / tax percentage to line items.',
            value: _includeTax,
            enabled: enabled,
            onChanged: (v) => setState(() => _includeTax = v),
          ),
          if (_includeTax) ...[
            Divider(color: t.line, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'TAX RATE (%)',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 116,
                    child: BauhausTextField(
                      controller: _taxRateController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            '%',
                            style: t.mono(
                              size: 12,
                              weight: FontWeight.w800,
                              color: t.lime,
                            ),
                          ),
                        ),
                      ),
                      onChanged: (v) {
                        final parsed = double.tryParse(v);
                        if (parsed == null) return;
                        setState(() => _taxRate = parsed / 100.0);
                      },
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

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: enabled ? t.text : t.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          BauhausSwitch(
            value: value,
            enabled: enabled,
            variant: BauhausSwitchVariant.primary,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildBankSummaryPanel(List<_EmployeeInvoiceEmployeeState> selected) {
    if (selected.isEmpty) {
      return _hintBox('Select a worker to preview payout bank details.');
    }

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < selected.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            Builder(
              builder: (_) {
                final e = selected[i];
                final bank = e.bankDetails;
                final hasBank = bank != null && e.bankDetailsComplete;
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 13.5,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              hasBank
                                  ? '${bank['bankName']} • BSB ${bank['bsb']} • ${_maskAccountNumber(bank['accountNumber']?.toString() ?? '')}'
                                  : 'Bank details missing or incomplete',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t
                                  .mono(
                                    size: 10.5,
                                    weight: FontWeight.w600,
                                    color: hasBank ? t.muted : t.error,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: hasBank ? 'VERIFIED' : 'MISSING',
                        color: hasBank ? t.lime : t.error,
                        filled: !hasBank,
                        fontSize: 9,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGeneratedPdfsPanel() {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: t.lime,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < _generatedResults.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            Builder(
              builder: (_) {
                final item = _generatedResults[i];
                final path = item.pdfPath;
                final name = path.split('/').last;
                final sizeStr = _fileSizeLabel(path);
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.picture_as_pdf_outlined,
                        size: 20,
                        color: t.lime,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.receiptUrls.isNotEmpty
                                  ? '$sizeStr • ${item.receiptUrls.length} RECEIPTS'
                                  : sizeStr,
                              style: t
                                  .mono(
                                    size: 10,
                                    weight: FontWeight.w600,
                                    color: t.muted,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      TerminalActionButton(
                        label: 'OPEN PDF',
                        expand: false,
                        height: 36,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PdfViewPage(
                                pdfPath: path,
                                receiptUrls: item.receiptUrls,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  String _fileSizeLabel(String path) {
    try {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        if (bytes >= 1024 * 1024) {
          return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
        }
        return '${(bytes / 1024).toStringAsFixed(1)} KB';
      }
    } catch (_) {}
    return '0.0 KB';
  }

  Widget _hintBox(String text) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: t.mono(size: 11, weight: FontWeight.w600, color: t.muted),
      ),
    );
  }
}

final _invoiceObjectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

String _displayPersonName(dynamic raw, {required String fallback}) {
  final text = (raw ?? '').toString().trim();
  if (text.isEmpty ||
      text.contains('@') ||
      _invoiceObjectIdPattern.hasMatch(text)) {
    return fallback;
  }
  return text;
}
