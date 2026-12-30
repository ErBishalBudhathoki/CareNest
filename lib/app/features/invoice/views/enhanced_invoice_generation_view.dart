import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/invoice_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/models/ndis_matcher.dart';
import 'package:carenest/app/features/invoice/utils/price_override_matching.dart';
import 'package:carenest/app/features/invoice/utils/registration_policy_ui.dart';
import 'package:carenest/app/features/invoice/viewmodels/enhanced_invoice_viewmodel.dart';
import 'package:carenest/app/features/invoice/views/price_override_view.dart'
    hide SourceBadge;
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/invoice/widgets/invoice_photo_attachment_widget.dart';
import 'package:carenest/app/features/invoice/widgets/source_badge.dart';
import 'package:carenest/app/features/pricing/views/ndis_pricing_management_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_configuration_view.dart';
import 'package:carenest/app/shared/utils/pdf/pdf_viewer.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/config/environment.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Enhanced Invoice Generation View
/// Task 5.6: Update invoice service with enhanced pricing integration.
/// Rebuilt on the Dark Kinetic Terminal 4-step wizard layout (dual-mode).
class EnhancedInvoiceGenerationView extends ConsumerStatefulWidget {
  final String email;
  final String genKey;
  final String? organizationName;
  final List<Map<String, dynamic>>? selectedEmployeesAndClients;

  const EnhancedInvoiceGenerationView({
    super.key,
    required this.email,
    required this.genKey,
    this.organizationName,
    this.selectedEmployeesAndClients,
  });

  @override
  ConsumerState<EnhancedInvoiceGenerationView> createState() =>
      _EnhancedInvoiceGenerationViewState();
}

class _EnhancedInvoiceGenerationViewState
    extends ConsumerState<EnhancedInvoiceGenerationView> {
  static final DateTime _ndisCycleEpoch = DateTime(2024, 7, 1); // Monday

  int _activeStep = 0; // 0: SCOPE, 1: ITEMS, 2: CAPS, 3: PREVIEW

  bool _showTax = true;
  bool _includeExpenses = true;
  bool _allowPriceOverride = true;
  // Unregistered-provider registration policy (blocked categories +
  // modifier clamps); off = pre-allow blocked supports without the dialog.
  bool _enforceRegistrationPolicy = true;
  bool _useAdminBankDetails = false; // Default to employee bank details
  double _taxRate = 0.00; // Default 0% GST
  final TextEditingController _taxRateController = TextEditingController();
  String? _invoiceType; // 'client' or 'employee' (mandatory)

  // Shared preferences helper for persisting user choices
  final SharedPreferencesUtils _prefs = SharedPreferencesUtils();

  // Photo attachment state
  List<File> _attachedPhotos = [];
  String? _photoDescription;

  // Additional file attachments state
  final List<File> _additionalAttachments = [];

  // Price override state (preserves both client & org overrides)
  Map<String, Map<String, dynamic>> _priceOverrides = {};

  // Base service rate preflight check state
  bool _isCheckingRates = false;
  bool _isValidatingPriceCaps = false;
  bool _hasMissingBaseRates = false;
  List<String> _missingRateItems = [];
  String _ratesCheckMessage = '';
  bool _strictClientGating = false;
  Map<String, List<Map<String, String>>> _missingClientRatesByItem = {};

  // Recurring Billing State
  bool _isRecurring = false;
  String _recurrenceFrequency = 'monthly';

  // Local state for NDIS invoice plan period date range selection
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;

  // Track pricing source per item number for UI annotations
  final Map<String, String> _itemPricingSource = {};
  // Track support item names per item number for clearer UI display
  final Map<String, String> _supportItemNames = {};

  @override
  void initState() {
    super.initState();
    _taxRateController.text = (_taxRate * 100).toStringAsFixed(1);
    _loadUseAdminPreference();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.selectedEmployeesAndClients?.isNotEmpty == true) {
        _preflightRateCheck();
      }
    });
  }

  @override
  void dispose() {
    _taxRateController.dispose();
    super.dispose();
  }

  String _safePersonName(String? raw, {required String fallback}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return fallback;
    if (value.contains('@')) return fallback;
    if (RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(value)) return fallback;
    return value;
  }

  DateTime _currentFortnightStart() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diffDays = today.difference(_ndisCycleEpoch).inDays;
    final cycleIndex = (diffDays / 14).floor();
    return _ndisCycleEpoch.add(Duration(days: cycleIndex * 14));
  }

  Future<void> _loadUseAdminPreference() async {
    try {
      await _prefs.init();
      final stored = _prefs.getBool(
        SharedPreferencesUtils.kUseAdminBankDetailsKey,
      );
      if (stored != null && mounted) {
        setState(() => _useAdminBankDetails = stored);
      }
    } catch (e) {
      debugPrint('Failed to load useAdminBankDetails preference: $e');
    }
  }

  Future<void> _persistUseAdminPreference(bool value) async {
    try {
      await _prefs.setBool(
        SharedPreferencesUtils.kUseAdminBankDetailsKey,
        value,
      );
    } catch (e) {
      debugPrint('Failed to persist useAdminBankDetails preference: $e');
    }
  }

  String _resolveOrganizationId() {
    String? organizationId;
    if (widget.selectedEmployeesAndClients?.isNotEmpty == true) {
      final firstEmployee = widget.selectedEmployeesAndClients!.first;
      organizationId =
          firstEmployee['employee']?['organizationId'] as String? ??
          firstEmployee['organizationId'] as String?;
    }
    organizationId ??= widget.genKey;
    return organizationId;
  }

  /// Preflight check for missing base service rates.
  /// Preserves bulk lookup, org fallback base rate, local price override
  /// boundary matching, and strict client-specific gating.
  Future<void> _preflightRateCheck({bool preserveExisting = false}) async {
    final l10n = AppLocalizations.of(context)!;
    if (widget.selectedEmployeesAndClients?.isNotEmpty != true) {
      if (!mounted) return;
      setState(() {
        _isCheckingRates = false;
        _hasMissingBaseRates = false;
        _missingRateItems = [];
        _ratesCheckMessage = '';
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isCheckingRates = true;
      if (!preserveExisting) {
        _hasMissingBaseRates = false;
        _missingRateItems = [];
        _missingClientRatesByItem = {};
        _ratesCheckMessage = '';
      } else {
        _ratesCheckMessage = _ratesCheckMessage.isNotEmpty
            ? _ratesCheckMessage
            : l10n.preflightRefreshing;
      }
    });

    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final organizationId = _resolveOrganizationId();
      final Set<String> supportItemNumbers = {};
      final Map<String, List<Map<String, String>>> clientsPerItem = {};

      for (final employee in widget.selectedEmployeesAndClients!) {
        final employeeEmail = employee['employee']?['email'] as String? ?? '';
        final selectedClients = employee['clients'] as List<dynamic>? ?? [];

        if (employeeEmail.isEmpty) continue;

        final assignmentsResponse = await apiMethod.getUserAssignments(
          employeeEmail,
        );
        if (assignmentsResponse['success'] == true &&
            assignmentsResponse['assignments'] is List) {
          final assignmentsList =
              assignmentsResponse['assignments'] as List<dynamic>;

          for (final client in selectedClients) {
            final clientEmail = client['email'] as String? ?? '';
            if (clientEmail.isEmpty) continue;

            for (final assignment in assignmentsList) {
              if (assignment is! Map<String, dynamic>) continue;
              final assignmentClientEmail =
                  assignment['clientEmail'] as String? ?? '';
              if (assignmentClientEmail != clientEmail) continue;

              final schedule = assignment['schedule'] as List<dynamic>? ?? [];
              for (final scheduleItem in schedule) {
                if (scheduleItem is! Map<String, dynamic>) continue;
                final ndisItem =
                    scheduleItem['ndisItem'] as Map<String, dynamic>?;
                final itemNumber = ndisItem?['itemNumber'] as String?;
                if (itemNumber != null && itemNumber.isNotEmpty) {
                  supportItemNumbers.add(itemNumber);
                  final clientId = assignment['clientId']?.toString() ?? '';
                  final cEmail = assignment['clientEmail']?.toString() ?? '';
                  final clientName =
                      assignment['clientName']?.toString() ?? cEmail;
                  final entry = {
                    'clientId': clientId,
                    'clientEmail': cEmail,
                    'clientName': clientName,
                  };
                  final list =
                      clientsPerItem[itemNumber] ?? <Map<String, String>>[];
                  if (!list.any((e) => e['clientId'] == clientId)) {
                    list.add(entry);
                    clientsPerItem[itemNumber] = list;
                  }
                }
              }
            }
          }
        }
      }

      if (supportItemNumbers.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isCheckingRates = false;
          _hasMissingBaseRates = false;
          _missingRateItems = [];
          _missingClientRatesByItem = {};
          _ratesCheckMessage = l10n.preflightNoNdisItems;
        });
        return;
      }

      final pricingMap = await apiMethod.getBulkPricingLookup(
        organizationId,
        supportItemNumbers.toList(),
      );
      final fallbackBaseRate = await apiMethod.getFallbackBaseRate(
        organizationId,
      );
      final hasOrgFallbackBaseRate = (fallbackBaseRate ?? 0) > 0;

      double extractResolvedPrice(Map<String, dynamic>? data) {
        if (data == null) return 0.0;
        final cp = data['customPrice'];
        final p = data['price'];
        if (cp != null && cp.toString().isNotEmpty && cp.toString() != 'null') {
          return double.tryParse(cp.toString()) ?? 0.0;
        }
        if (p != null && p.toString().isNotEmpty && p.toString() != 'null') {
          return double.tryParse(p.toString()) ?? 0.0;
        }
        return 0.0;
      }

      bool isClientSpecificSource(String? source) {
        final s = source?.toLowerCase().trim() ?? '';
        return s == 'client_specific' ||
            s == 'client-specific' ||
            s == 'client';
      }

      final List<String> missingItems = [];
      if (pricingMap != null) {
        for (final itemNumber in supportItemNumbers) {
          final data = pricingMap[itemNumber];
          try {
            final String? src = (data is Map<String, dynamic>)
                ? data['source']?.toString().toLowerCase().trim()
                : null;
            final resolvedPrice = extractResolvedPrice(
              data is Map<String, dynamic> ? data : null,
            );
            final hasConfiguredItemRateSource =
                src == 'organization' ||
                src == 'client_specific' ||
                src == 'client-specific' ||
                src == 'fallback-base-rate';
            final hasResolvedRate = resolvedPrice > 0;
            final hasUsableRate =
                hasConfiguredItemRateSource ||
                hasResolvedRate ||
                hasOrgFallbackBaseRate;

            if (!hasUsableRate) {
              missingItems.add(itemNumber);
            }

            _itemPricingSource[itemNumber] =
                hasOrgFallbackBaseRate &&
                    (src == null || src == 'ndis_default' || src == 'fallback')
                ? 'fallback-base-rate'
                : (src ?? 'missing');
          } catch (e) {
            debugPrint('Error evaluating pricing for $itemNumber: $e');
            missingItems.add(itemNumber);
          }
        }
      } else {
        missingItems.addAll(supportItemNumbers);
      }

      if (_priceOverrides.isNotEmpty && missingItems.isNotEmpty) {
        final overriddenItemNumbers = overriddenItemNumbersFor(
          supportItemNumbers,
          _priceOverrides,
        );
        if (overriddenItemNumbers.isNotEmpty) {
          missingItems.removeWhere(
            (item) => overriddenItemNumbers.contains(item),
          );
        }
      }

      final Map<String, List<Map<String, String>>> missingClientByItem = {};
      if (_strictClientGating) {
        for (final itemNumber in supportItemNumbers) {
          final clients = clientsPerItem[itemNumber] ?? const [];
          for (final client in clients) {
            final clientId = client['clientId'] ?? '';
            if (clientId.isEmpty) continue;
            try {
              final data = await apiMethod.getPricingLookup(
                organizationId,
                itemNumber,
                clientId: clientId,
              );
              final String? src = data != null
                  ? data['source']?.toString().toLowerCase().trim()
                  : null;
              final clientPrice = extractResolvedPrice(data);
              final hasClientSpecific = isClientSpecificSource(src);
              if (!hasClientSpecific || clientPrice <= 0) {
                final list =
                    missingClientByItem[itemNumber] ?? <Map<String, String>>[];
                list.add(client);
                missingClientByItem[itemNumber] = list;
              }
            } catch (e) {
              debugPrint(
                'Client-specific pricing check failed for $itemNumber (${client['clientEmail']}) : $e',
              );
              final list =
                  missingClientByItem[itemNumber] ?? <Map<String, String>>[];
              list.add(client);
              missingClientByItem[itemNumber] = list;
            }
          }
        }
      }

      final Map<String, String> namesMap = {};
      try {
        final Set<String> nameLookupItems = {
          ...missingItems,
          ...missingClientByItem.keys,
        };
        if (nameLookupItems.isNotEmpty) {
          final Map<String, String> bundledNames = {};
          try {
            final matcher = NDISMatcher(apiMethod: apiMethod);
            await matcher.loadItems();
            for (final bundled in matcher.items) {
              final number = bundled.itemNumber.trim();
              final name = bundled.itemName.trim();
              if (number.isNotEmpty && name.isNotEmpty) {
                bundledNames[number] = name;
              }
            }
          } catch (e) {
            debugPrint('Bundled NDIS names load failed: $e');
          }
          final lookups = nameLookupItems.map((item) async {
            try {
              final bulkEntry = pricingMap?[item];
              final bulkName = bulkEntry is Map
                  ? bulkEntry['supportItemName']?.toString().trim()
                  : null;
              if (bulkName != null && bulkName.isNotEmpty) {
                namesMap[item] = bulkName;
                return;
              }
            } catch (e) {
              debugPrint('Bulk support item name read failed for $item: $e');
            }
            final bundledName = bundledNames[item.trim()];
            if (bundledName != null && bundledName.isNotEmpty) {
              namesMap[item] = bundledName;
              return;
            }
            try {
              final details = await apiMethod.getSupportItemDetails(item);
              final name =
                  details?['supportItemName']?.toString() ??
                  details?['itemName']?.toString() ??
                  details?['description']?.toString();
              if (name != null && name.trim().isNotEmpty) {
                namesMap[item] = name.trim();
              }
            } catch (e) {
              debugPrint('Support item name lookup failed for $item: $e');
            }
          });
          await Future.wait(lookups);
        }
      } catch (e) {
        debugPrint('Support item names preflight lookup error: $e');
      }

      if (!mounted) return;
      setState(() {
        _isCheckingRates = false;
        _hasMissingBaseRates = missingItems.isNotEmpty;
        _missingRateItems = missingItems;
        _missingClientRatesByItem = missingClientByItem;
        _supportItemNames.addAll(namesMap);
        if (_strictClientGating && missingClientByItem.isNotEmpty) {
          _ratesCheckMessage =
              'Client-specific base rates missing for ${missingClientByItem.length} support item(s).';
        } else if (_hasMissingBaseRates) {
          final previewItems = missingItems.take(3).join(', ');
          _ratesCheckMessage = l10n.missingBaseRatesMessage(
            missingItems.length,
            '$previewItems${missingItems.length > 3 ? '…' : ''}',
          );
        } else {
          _ratesCheckMessage = l10n.preflightSuccess;
        }
      });
    } catch (e) {
      debugPrint('Preflight rate check error: $e');
      if (!mounted) return;
      setState(() {
        _isCheckingRates = false;
        if (!preserveExisting) {
          _hasMissingBaseRates = false;
          _missingRateItems = [];
          _missingClientRatesByItem = {};
        }
        _ratesCheckMessage = l10n.preflightError(e.toString());
      });
    }
  }

  int _totalClientsCount() {
    int total = 0;
    for (final emp in widget.selectedEmployeesAndClients ?? const []) {
      total += (emp['clients'] as List<dynamic>? ?? const []).length;
    }
    return total;
  }

  String _primaryBannerTitle() {
    final list = widget.selectedEmployeesAndClients ?? const [];
    if (list.isEmpty) return 'NO SELECTION';
    final totalEmployees = list.length;
    final totalClients = _totalClientsCount();
    if (totalClients == 1) {
      final clients = list.first['clients'] as List<dynamic>? ?? const [];
      if (clients.isNotEmpty && clients.first is Map) {
        return _safePersonName(
          clients.first['name']?.toString(),
          fallback: 'Participant',
        );
      }
    }
    return '$totalEmployees EMP · $totalClients CLIENT${totalClients == 1 ? '' : 'S'}';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final invoiceState = ref.watch(invoiceGenerationStateProvider);
    final errorMessage = ref.watch(invoiceGenerationErrorProvider);
    final generatedPdfs = _dedupePdfPaths(
      ref.watch(generatedInvoicePathsProvider),
    );
    final l10n = AppLocalizations.of(context)!;

    return Theme(
      data: _buildDualModeInputTheme(context, t),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: l10n.generateInvoiceTitle,
          subtitle: widget.organizationName ?? l10n.organizationFallback,
          centerTitle: false,
          actions: [
            if (_priceOverrides.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Align(
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: t.onPrimary,
                      border: Border.all(color: t.onPrimary, width: 1),
                    ),
                    child: Text(
                      '\$${_priceOverrides.length}',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.lime,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: t.onPrimary, width: 1),
                  ),
                  child: Text(
                    'WIZARD // INV',
                    style: t.mono(
                      size: 9,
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
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                children: [
                  _buildContextBanner(t, l10n),
                  const SizedBox(height: 10),
                  _buildSegmentedStepBar(t, generatedPdfs.length),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                child: _buildActiveStepBody(
                  t,
                  invoiceState,
                  errorMessage,
                  generatedPdfs,
                  l10n,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildStickyFooter(
          t,
          invoiceState,
          generatedPdfs,
          l10n,
        ),
      ),
    );
  }

  ThemeData _buildDualModeInputTheme(
    BuildContext context,
    TerminalThemeContext t,
  ) {
    final base = Theme.of(context);
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: color, width: width),
    );

    return base.copyWith(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.panel,
        labelStyle: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
        hintStyle: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: outline(t.line, 1),
        enabledBorder: outline(t.line, 1),
        focusedBorder: outline(t.lime, 1.5),
        errorBorder: outline(t.error, 1.5),
        focusedErrorBorder: outline(t.error, 1.5),
      ),
    );
  }

  /// Section 1 (Stitch2): Client & Period context banner with 4px lime stripe.
  Widget _buildContextBanner(TerminalThemeContext t, AppLocalizations l10n) {
    final hasRange = _selectedStartDate != null && _selectedEndDate != null;
    final totalEmployees = widget.selectedEmployeesAndClients?.length ?? 0;
    final totalClients = _totalClientsCount();
    final periodText = hasRange
        ? 'PERIOD: ${_formatDate(_selectedStartDate!)} – ${_formatDate(_selectedEndDate!)}'
        : 'PERIOD: ${l10n.noPeriodSelected.toUpperCase()}';
    final metaRight = hasRange
        ? '${_selectedEndDate!.difference(_selectedStartDate!).inDays + 1} DAYS // $totalClients CLT'
        : '$totalEmployees EMP // $totalClients CLT';

    return TerminalContextBanner(
      label: widget.organizationName ?? l10n.organizationFallback,
      title: _primaryBannerTitle(),
      accent: t.lime,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: t.bg,
          border: Border.all(
            color: _invoiceType != null ? t.lime : t.orange,
            width: 1,
          ),
        ),
        child: Text(
          _invoiceType?.toUpperCase() ?? 'NDIS',
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w800,
            color: _invoiceType != null ? t.lime : t.orange,
            letterSpacing: 0.7,
          ),
        ),
      ),
      footer: Row(
        children: [
          Expanded(
            child: Text(
              periodText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.text)
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            metaRight,
            style: t
                .mono(size: 9.5, weight: FontWeight.w700, color: t.muted)
                .copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }

  /// Section 2 (Stitch2): Flush 4-column segmented step bar.
  Widget _buildSegmentedStepBar(
    TerminalThemeContext t,
    int generatedPdfCount,
  ) {
    final labels = [
      '01 SCOPE',
      '02 ITEMS',
      '03 CAPS',
      generatedPdfCount > 0 ? '04 PDF($generatedPdfCount)' : '04 PREVIEW',
    ];

    return Container(
      decoration: BoxDecoration(border: Border.all(color: t.line, width: 1)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) Container(width: 1, height: 36, color: t.line),
            Expanded(
              child: Material(
                color: i == _activeStep ? t.lime : t.panel,
                child: InkWell(
                  onTap: () => setState(() => _activeStep = i),
                  child: Container(
                    height: 36,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: i == _activeStep
                            ? terminalInkOn(t.lime)
                            : (i < _activeStep ? t.lime : t.muted),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveStepBody(
    TerminalThemeContext t,
    InvoiceGenerationState invoiceState,
    String errorMessage,
    List<String> generatedPdfs,
    AppLocalizations l10n,
  ) {
    switch (_activeStep) {
      case 0:
        return _buildScopeStep(t, l10n);
      case 1:
        return _buildItemsStep(t, l10n);
      case 2:
        return _buildCapsStep(t, l10n);
      default:
        return _buildPreviewStep(t, invoiceState, errorMessage, generatedPdfs, l10n);
    }
  }

  // ==================== STEP 01: SCOPE ====================

  Widget _buildScopeStep(TerminalThemeContext t, AppLocalizations l10n) {
    final selections = widget.selectedEmployeesAndClients ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '01 // INVOICE TYPE & PERIOD',
          trailing: _invoiceType != null ? 'READY' : 'REQUIRED',
          accent: _invoiceType != null ? t.lime : t.orange,
        ),
        const SizedBox(height: 10),
        if (selections.isEmpty)
          TerminalNoticeBanner(
            message: l10n.noEmployeesSelected,
            isError: true,
            label: 'NO SCOPE',
          )
        else
          _buildSelectionLedgerPanel(t, selections),
        const SizedBox(height: 12),
        _buildInvoiceTypePanel(t, l10n),
        const SizedBox(height: 12),
        _buildPeriodSelectionPanel(t, l10n),
        const SizedBox(height: 12),
        _buildBankDetailsPanel(t, l10n),
      ],
    );
  }

  Widget _buildSelectionLedgerPanel(
    TerminalThemeContext t,
    List<Map<String, dynamic>> selections,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SELECTED ROSTER SCOPE',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                '${selections.length} EMP · ${_totalClientsCount()} CLT',
                style: t
                    .mono(size: 10, weight: FontWeight.w800, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...selections.asMap().entries.map((entry) {
            final idx = entry.key;
            final empMap = entry.value;
            final empData = empMap['employee'] is Map
                ? empMap['employee'] as Map
                : const {};
            final empName = _safePersonName(
              empData['name']?.toString(),
              fallback: 'Employee',
            );
            final clients = (empMap['clients'] as List<dynamic>? ?? const [])
                .map((c) {
                  final name = c is Map ? c['name']?.toString() : null;
                  return _safePersonName(name, fallback: 'Participant');
                })
                .toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: idx < selections.length - 1 ? 6 : 0,
              ),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  children: [
                    TerminalMonogramTile(
                      name: empName,
                      accent: t.lime,
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            empName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                          Text(
                            clients.isEmpty
                                ? '0 PARTICIPANTS'
                                : clients.join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInvoiceTypePanel(TerminalThemeContext t, AppLocalizations l10n) {
    return TerminalPanel(
      color: t.panel,
      borderColor: _invoiceType == null ? t.orange : t.line,
      stripeColor: _invoiceType == null ? t.orange : t.lime,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.invoiceTypeTitle.toUpperCase(),
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.invoiceTypeSubtitle,
            style: t.mono(size: 9.5, weight: FontWeight.w500, color: t.muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: l10n.invoiceTypeClient,
                  selected: _invoiceType == 'client',
                  onTap: () {
                    setState(() {
                      _invoiceType = 'client';
                      // Client invoices always bill to the organization.
                      _useAdminBankDetails = true;
                    });
                    _persistUseAdminPreference(true);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: l10n.invoiceTypeEmployee,
                  selected: _invoiceType == 'employee',
                  onTap: () => setState(() => _invoiceType = 'employee'),
                ),
              ),
            ],
          ),
          if (_invoiceType == null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.invoiceTypeWarning,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.orange,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPeriodSelectionPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final hasRange = _selectedStartDate != null && _selectedEndDate != null;
    final currentStart = _currentFortnightStart();
    final prevStart = currentStart.subtract(const Duration(days: 14));

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.invoicePeriodTitle.toUpperCase(),
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (hasRange)
                InkWell(
                  onTap: () => setState(() {
                    _selectedStartDate = null;
                    _selectedEndDate = null;
                  }),
                  child: Text(
                    l10n.clearButton.toUpperCase(),
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: t.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: 'CURRENT\n14 DAYS',
                  selected:
                      _selectedStartDate == currentStart &&
                      _selectedEndDate ==
                          currentStart.add(const Duration(days: 13)),
                  onTap: () => setState(() {
                    _selectedStartDate = currentStart;
                    _selectedEndDate = currentStart.add(
                      const Duration(days: 13),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: 'LAST\n14 DAYS',
                  selected:
                      _selectedStartDate == prevStart &&
                      _selectedEndDate ==
                          prevStart.add(const Duration(days: 13)),
                  onTap: () => setState(() {
                    _selectedStartDate = prevStart;
                    _selectedEndDate = prevStart.add(const Duration(days: 13));
                  }),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: l10n.selectPeriodButton,
                  selected: false,
                  onTap: () async {
                    final picked = await showBauhausDateRangePicker(
                      context: context,
                      initialStart: _selectedStartDate,
                      initialEnd: _selectedEndDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      setState(() {
                        _selectedStartDate = picked.start;
                        _selectedEndDate = picked.end;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_rounded, size: 14, color: t.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasRange
                        ? '${_formatDate(_selectedStartDate!)}  —  ${_formatDate(_selectedEndDate!)}'
                        : l10n.noPeriodSelected,
                    style: t
                        .mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: hasRange ? t.text : t.muted,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankDetailsPanel(TerminalThemeContext t, AppLocalizations l10n) {
    final bool lockToAdmin = _invoiceType == 'client';
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.bankDetailsTitle.toUpperCase(),
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.bankDetailsSubtitle,
            style: t.mono(size: 9.5, weight: FontWeight.w500, color: t.muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: l10n.bankDetailsEmployee,
                  selected: !_useAdminBankDetails,
                  enabled: !lockToAdmin,
                  onTap: lockToAdmin
                      ? null
                      : () {
                          setState(() => _useAdminBankDetails = false);
                          _persistUseAdminPreference(false);
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildChoiceSegment(
                  t: t,
                  label: "Organization's Bank Account",
                  selected: _useAdminBankDetails,
                  enabled: !lockToAdmin,
                  onTap: lockToAdmin
                      ? null
                      : () {
                          setState(() => _useAdminBankDetails = true);
                          _persistUseAdminPreference(true);
                        },
                ),
              ),
            ],
          ),
          if (lockToAdmin) ...[
            const SizedBox(height: 6),
            Text(
              'Client invoices always use Organization Bank Details.',
              style: t.mono(size: 9.5, weight: FontWeight.w600, color: t.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChoiceSegment({
    required TerminalThemeContext t,
    required String label,
    required bool selected,
    required VoidCallback? onTap,
    bool enabled = true,
  }) {
    final fill = selected ? t.primaryContainer : t.card;
    final fg = selected
        ? t.onPrimaryContainer
        : (enabled ? t.text : t.muted.withValues(alpha: 0.55));
    final border = selected ? t.lime : t.line;

    return Material(
      color: fill,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: selected ? t.lime : Colors.transparent,
                  border: Border.all(
                    color: selected ? t.onPrimaryContainer : t.muted,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: fg,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== STEP 02: ITEMS & CONFIG ====================

  Widget _buildItemsStep(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '02 // BILLING & ATTACHMENTS',
          trailing: _showTax ? 'GST ${(_taxRate * 100).toStringAsFixed(0)}%' : 'EX GST',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            children: [
              _buildSwitchRow(
                t: t,
                title: l10n.includeTaxTitle,
                subtitle: l10n.includeTaxSubtitle,
                value: _showTax,
                onChanged: (v) => setState(() => _showTax = v),
              ),
              if (_showTax) ...[
                Divider(color: t.line, height: 1, thickness: 1),
                Container(
                  color: t.card,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.taxRateLabel.toUpperCase(),
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.muted,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: BauhausTextField(
                          controller: _taxRateController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          hintText: l10n.taxRateHint,
                          onChanged: (value) {
                            final rate = double.tryParse(value);
                            if (rate != null && rate >= 0 && rate <= 100) {
                              setState(() => _taxRate = rate / 100);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Divider(color: t.line, height: 1, thickness: 1),
              _buildSwitchRow(
                t: t,
                title: l10n.includeExpensesTitle,
                subtitle: l10n.includeExpensesSubtitle,
                value: _includeExpenses,
                onChanged: (v) => setState(() => _includeExpenses = v),
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildSwitchRow(
                t: t,
                title: 'Enforce Unregistered-Provider Policy',
                subtitle:
                    'Block supports unregistered providers cannot invoice and clamp modifier categories to the unregistered maximum',
                value: _enforceRegistrationPolicy,
                onChanged: (v) =>
                    setState(() => _enforceRegistrationPolicy = v),
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildSwitchRow(
                t: t,
                title: l10n.enableRecurringBilling,
                subtitle: 'Schedule recurring invoice generation',
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),
              if (_isRecurring) ...[
                Divider(color: t.line, height: 1, thickness: 1),
                Container(
                  color: t.card,
                  padding: const EdgeInsets.all(12),
                  child: BauhausDropdownField<String>(
                    label: l10n.frequency,
                    initialValue: _recurrenceFrequency,
                    items: [
                      DropdownMenuItem(
                        value: 'weekly',
                        child: Text(l10n.invoiceFrequencyWeekly),
                      ),
                      DropdownMenuItem(
                        value: 'fortnightly',
                        child: Text(l10n.invoiceFrequencyFortnightly),
                      ),
                      DropdownMenuItem(
                        value: 'monthly',
                        child: Text(l10n.invoiceFrequencyMonthly),
                      ),
                      DropdownMenuItem(
                        value: 'quarterly',
                        child: Text(l10n.invoiceFrequencyQuarterly),
                      ),
                      DropdownMenuItem(
                        value: 'annually',
                        child: Text(l10n.invoiceFrequencyAnnually),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _recurrenceFrequency = val);
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (_includeExpenses
                        ? l10n.expenseAttachmentsTitle
                        : l10n.attachmentsTitle)
                    .toUpperCase(),
                style: t.display(
                  size: 13,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              InvoicePhotoAttachmentWidget(
                onPhotosSelected: (photos) =>
                    setState(() => _attachedPhotos = photos),
                initialPhotos: _attachedPhotos,
                photoDescription: _photoDescription,
                onDescriptionChanged: (desc) =>
                    setState(() => _photoDescription = desc),
                maxPhotos: 5,
              ),
              const SizedBox(height: 12),
              _buildAdditionalAttachments(t, l10n),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchRow({
    required TerminalThemeContext t,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool accentWarning = false,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Container(
        color: accentWarning
            ? t.orange.withValues(alpha: t.isLight ? 0.08 : 0.1)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 12.5,
                      weight: FontWeight.w800,
                      color: accentWarning ? t.orange : t.text,
                      letterSpacing: 0.35,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            BauhausSwitch(
              value: value,
              variant: BauhausSwitchVariant.primary,
              semanticLabel: title,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdditionalAttachments(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: _pickAdditionalFiles,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_upload_outlined, size: 26, color: t.lime),
                const SizedBox(height: 6),
                Text(
                  l10n.addFilesButton.toUpperCase(),
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.addFilesSubtitle,
                  textAlign: TextAlign.center,
                  style: t.mono(size: 9.5, color: t.muted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _buildFileTypeTag(t, l10n.fileTypePdf),
                    _buildFileTypeTag(t, l10n.fileTypeDoc),
                    _buildFileTypeTag(t, l10n.fileTypeImg),
                    _buildFileTypeTag(t, l10n.fileTypeTxt),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_additionalAttachments.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            l10n.attachedFilesCountLabel(_additionalAttachments.length).toUpperCase(),
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          ..._additionalAttachments.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            final fileName = file.path.split('/').last;
            final ext = fileName.split('.').last.toLowerCase();
            final extColor = _getFileTypeColor(t, ext);

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(_getFileTypeIcon(ext), color: extColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                          Text(
                            ext.toUpperCase(),
                            style: t.mono(size: 9, color: t.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        final removed = _additionalAttachments[index];
                        setState(() => _additionalAttachments.removeAt(index));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.attachmentRemoved),
                            action: SnackBarAction(
                              label: l10n.undo,
                              onPressed: () {
                                setState(() {
                                  _additionalAttachments.insert(
                                    index.clamp(
                                      0,
                                      _additionalAttachments.length,
                                    ),
                                    removed,
                                  );
                                });
                              },
                            ),
                          ),
                        );
                      },
                      icon: Icon(Icons.close, color: t.error, size: 16),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildFileTypeTag(TerminalThemeContext t, String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Text(
        type.toUpperCase(),
        style: t.mono(size: 9, weight: FontWeight.w700, color: t.muted),
      ),
    );
  }

  // ==================== STEP 03: CAPS & OVERRIDES ====================

  Widget _buildCapsStep(TerminalThemeContext t, AppLocalizations l10n) {
    final selectionPresent =
        widget.selectedEmployeesAndClients?.isNotEmpty == true;
    final hasClientIssues =
        _strictClientGating && _missingClientRatesByItem.isNotEmpty;
    final hasAnyIssue = _hasMissingBaseRates || hasClientIssues;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '03 // NDIS CAPS & OVERRIDES',
          trailing: hasAnyIssue
              ? '${_missingRateItems.length + _missingClientRatesByItem.length} MISSING'
              : 'WITHIN CAP',
          accent: hasAnyIssue ? t.orange : t.lime,
        ),
        const SizedBox(height: 10),
        // Allow price cap override toggle + strict client gating
        Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            children: [
              _buildSwitchRow(
                t: t,
                title: l10n.allowPriceOverrideTitle,
                subtitle: l10n.allowPriceOverrideSubtitle,
                value: _allowPriceOverride,
                onChanged: (v) => setState(() => _allowPriceOverride = v),
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildSwitchRow(
                t: t,
                title: l10n.useClientBaseRates,
                subtitle:
                    'Require client-specific rates rather than organization fallback',
                value: _strictClientGating,
                onChanged: (v) {
                  if (_isCheckingRates) return;
                  setState(() => _strictClientGating = v);
                  _preflightRateCheck();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Preflight summary panel
        TerminalPanel(
          color: t.panel,
          borderColor: hasAnyIssue ? t.orange : t.lime,
          borderWidth: 1.5,
          stripeColor: hasAnyIssue ? t.orange : t.lime,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TerminalStatusChip(
                    label: hasAnyIssue ? 'CAP WARNING' : 'VERIFIED',
                    color: hasAnyIssue ? t.orange : t.lime,
                    showLed: true,
                    fontSize: 9,
                  ),
                  const Spacer(),
                  if (_isCheckingRates)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: hasAnyIssue ? t.orange : t.lime,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                (hasAnyIssue
                        ? l10n.missingItemsDetected
                        : l10n.baseRatesVerified)
                    .toUpperCase(),
                style: t.display(
                  size: 14,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              if (_ratesCheckMessage.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _ratesCheckMessage,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TerminalActionButton(
                    label: l10n.recheckRates,
                    icon: Icons.refresh,
                    outlined: true,
                    expand: false,
                    height: 36,
                    onPressed: _isCheckingRates ? null : _preflightRateCheck,
                  ),
                  if (selectionPresent)
                    TerminalActionButton(
                      label: l10n.viewMissingItems,
                      icon: Icons.list_alt_rounded,
                      outlined: true,
                      expand: false,
                      height: 36,
                      onPressed: _showMissingRatesModal,
                    ),
                  TerminalActionButton(
                    label: l10n.openPricingManagement,
                    icon: Icons.settings_suggest_rounded,
                    outlined: true,
                    expand: false,
                    height: 36,
                    onPressed: _openOrganizationPricingManagement,
                  ),
                  TerminalActionButton(
                    label: l10n.setFallbackRate,
                    icon: Icons.tune_rounded,
                    outlined: true,
                    expand: false,
                    height: 36,
                    onPressed: _openPricingConfiguration,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Both Client & Org Price Overrides card
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.priceOverrideTitle.toUpperCase(),
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ),
                  if (_priceOverrides.isNotEmpty)
                    TerminalStatusChip(
                      label: '${_priceOverrides.length} ACTIVE',
                      color: t.lime,
                      fontSize: 9,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.priceOverrideSubtitle,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 10),
              TerminalActionButton(
                label: _priceOverrides.isEmpty
                    ? l10n.setPriceOverridesButton
                    : l10n.updatePriceOverridesButton,
                icon: Icons.price_change_rounded,
                background: t.primaryContainer,
                foreground: t.onPrimaryContainer,
                borderColor: t.lime,
                onPressed: selectionPresent ? _openPriceOverrideView : null,
              ),
            ],
          ),
        ),
        // Stitch2 Section 3: NDIS Line-Item Breakdown cards for missing items
        if (_missingRateItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          TerminalSectionBar(
            title: 'NDIS LINE ITEMS (${_missingRateItems.length})',
            trailing: 'MISSING RATES',
            accent: t.orange,
          ),
          const SizedBox(height: 8),
          ..._missingRateItems.map((itemNumber) {
            final name =
                _supportItemNames[itemNumber] ?? l10n.supportItemNameUnavailable;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TerminalPanel(
                color: t.card,
                borderColor: t.line,
                stripeColor: t.orange,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            itemNumber,
                            style: t
                                .mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        TerminalStatusChip(
                          label: 'RATE MISSING',
                          color: t.orange,
                          fontSize: 8.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SourceBadge(
                          source: _itemPricingSource[itemNumber] ?? 'fallback',
                          isSmall: true,
                          tooltip: l10n.pricingSourceTooltip,
                        ),
                        const Spacer(),
                        TerminalActionButton(
                          label: l10n.addOrgRateButton,
                          outlined: true,
                          expand: false,
                          height: 32,
                          borderColor: t.lime,
                          foreground: t.lime,
                          onPressed: () => _promptAddOrgBaseRate(itemNumber),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        // Active override breakdown cards
        if (_priceOverrides.isNotEmpty) ...[
          const SizedBox(height: 14),
          TerminalSectionBar(
            title: 'OVERRIDES (${_priceOverrides.length})',
            trailing: 'CUSTOM \$',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          ..._priceOverrides.entries.take(6).map((entry) {
            final data = entry.value;
            final itemNo =
                data['itemNumber']?.toString() ?? entry.key.split('_').first;
            final rawPrice =
                data['customPrice'] ?? data['overridePrice'] ?? data['price'];
            final priceNum = double.tryParse(rawPrice?.toString() ?? '');
            final scope = (data['clientId']?.toString().isNotEmpty == true)
                ? 'CLIENT'
                : 'ORG';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TerminalPanel(
                color: t.card,
                borderColor: t.line,
                stripeColor: t.lime,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            itemNo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          TerminalStatusChip(
                            label: '$scope OVERRIDE',
                            color: t.lime,
                            fontSize: 8.5,
                          ),
                        ],
                      ),
                    ),
                    if (priceNum != null)
                      Text(
                        '\$${priceNum.toStringAsFixed(2)}',
                        style: t
                            .mono(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.lime,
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
            );
          }),
        ],
      ],
    );
  }

  // ==================== STEP 04: PREVIEW & GENERATE ====================

  Widget _buildPreviewStep(
    TerminalThemeContext t,
    InvoiceGenerationState invoiceState,
    String errorMessage,
    List<String> generatedPdfs,
    AppLocalizations l10n,
  ) {
    final bool isLoading =
        invoiceState == InvoiceGenerationState.loading ||
        _isValidatingPriceCaps;
    final hasRange = _selectedStartDate != null && _selectedEndDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '04 // LEDGER PREVIEW',
          trailing: _hasMissingBaseRates ? 'BLOCKED' : 'READY',
          accent: _hasMissingBaseRates ? t.orange : t.lime,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: 'EMPLOYEES',
                value: '${widget.selectedEmployeesAndClients?.length ?? 0}',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'CLIENTS',
                value: '${_totalClientsCount()}',
                accent: t.cobalt,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'OVERRIDES',
                value: '${_priceOverrides.length}',
                accent: _priceOverrides.isNotEmpty ? t.lime : t.line,
                valueColor: _priceOverrides.isNotEmpty ? t.lime : t.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            children: [
              _buildLedgerRow(
                t,
                'INVOICE TYPE',
                _invoiceType?.toUpperCase() ?? 'NOT SELECTED',
                warn: _invoiceType == null,
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'PERIOD',
                hasRange
                    ? '${_formatDate(_selectedStartDate!)} – ${_formatDate(_selectedEndDate!)}'
                    : 'DEFAULT',
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'TAX / GST',
                _showTax
                    ? '${(_taxRate * 100).toStringAsFixed(1)}%'
                    : 'EXCLUDED',
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'BANK DETAILS',
                (_invoiceType == 'client' || _useAdminBankDetails)
                    ? 'ORGANIZATION'
                    : 'EMPLOYEE',
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'EXPENSES / ATTACHMENTS',
                '${_includeExpenses ? 'ON' : 'OFF'} · ${_attachedPhotos.length + _additionalAttachments.length} FILES',
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'NDIS REG POLICY',
                _enforceRegistrationPolicy ? 'ENFORCED' : 'BYPASSED',
                warn: !_enforceRegistrationPolicy,
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'CAP OVERRIDE',
                _allowPriceOverride ? 'ALLOWED' : 'BLOCKED',
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildLedgerRow(
                t,
                'RECURRING',
                _isRecurring ? _recurrenceFrequency.toUpperCase() : 'ONE-OFF',
              ),
            ],
          ),
        ),
        if (_invoiceType == null) ...[
          const SizedBox(height: 12),
          TerminalNoticeBanner(
            message: l10n.invoiceTypeWarning,
            isError: true,
            label: 'STEP 01',
          ),
        ],
        if (_hasMissingBaseRates) ...[
          const SizedBox(height: 12),
          TerminalNoticeBanner(
            message: _ratesCheckMessage.isNotEmpty
                ? _ratesCheckMessage
                : l10n.missingItemsDetected,
            isError: true,
            label: 'STEP 03',
          ),
        ],
        if (errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12),
          TerminalNoticeBanner(message: errorMessage, isError: true),
        ],
        if (isLoading) ...[
          const SizedBox(height: 12),
          TerminalPanel(
            color: t.panel,
            borderColor: t.lime,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: t.lime,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isValidatingPriceCaps
                        ? 'VALIDATING NDIS PRICE CAPS...'
                        : 'GENERATING INVOICES AND PDFS...',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (generatedPdfs.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildGeneratedPdfsSection(t, generatedPdfs, l10n),
        ],
      ],
    );
  }

  Widget _buildLedgerRow(
    TerminalThemeContext t,
    String keyLabel,
    String valueLabel, {
    bool warn = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              keyLabel,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              valueLabel,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: warn ? t.orange : t.text,
                  )
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedPdfsSection(
    TerminalThemeContext t,
    List<String> generatedPdfs,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.generatedInvoicesTitle,
          trailing: '${generatedPdfs.length} READY',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        ...generatedPdfs.asMap().entries.map((entry) {
          final index = entry.key;
          final pdfPath = entry.value;
          final fileName = pdfPath.split('/').last;

          return Padding(
            padding: EdgeInsets.only(
              bottom: index < generatedPdfs.length - 1 ? 8 : 0,
            ),
            child: Material(
              color: t.card,
              child: InkWell(
                onTap: () => _viewPdf(pdfPath),
                child: TerminalPanel(
                  color: t.card,
                  borderColor: t.line,
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf_rounded, color: t.lime, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: t.text,
                              ),
                            ),
                            Text(
                              l10n.tapToViewPdf,
                              style: t.mono(size: 9.5, color: t.muted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _viewPdf(pdfPath),
                        icon: Icon(Icons.visibility_rounded, color: t.cobalt, size: 20),
                        tooltip: l10n.viewPdfTooltip,
                      ),
                      IconButton(
                        onPressed: () => _sendInvoices(pdfPath),
                        icon: Icon(Icons.send_rounded, color: t.lime, size: 20),
                        tooltip: l10n.sendInvoiceTooltip,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Section 4 (Stitch2): Sticky Bottom Readout + CTA (no unconstrained Center).
  Widget _buildStickyFooter(
    TerminalThemeContext t,
    InvoiceGenerationState invoiceState,
    List<String> generatedPdfs,
    AppLocalizations l10n,
  ) {
    final bool selectionPresent =
        widget.selectedEmployeesAndClients?.isNotEmpty == true;
    final bool invoiceTypeSelected = _invoiceType != null;
    final bool canGenerate =
        selectionPresent && invoiceTypeSelected && !_hasMissingBaseRates;
    final bool isLoading =
        invoiceState == InvoiceGenerationState.loading ||
        _isValidatingPriceCaps;

    final String statusText;
    final Color statusColor;
    if (_hasMissingBaseRates) {
      statusText = '${_missingRateItems.length} MISSING RATES';
      statusColor = t.orange;
    } else if (!invoiceTypeSelected) {
      statusText = 'SELECT TYPE';
      statusColor = t.orange;
    } else if (_priceOverrides.isNotEmpty) {
      statusText = '${_priceOverrides.length} OVERRIDES';
      statusColor = t.lime;
    } else {
      statusText = 'WITHIN CAP';
      statusColor = t.lime;
    }

    return TerminalBottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_invoiceType?.toUpperCase() ?? 'NDIS'} · ${_showTax ? 'GST ${(_taxRate * 100).toStringAsFixed(0)}%' : 'EX GST'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.6,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                statusText,
                style: t
                    .mono(
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: statusColor,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_activeStep < 3)
            Row(
              children: [
                if (_activeStep > 0) ...[
                  TerminalActionButton(
                    label: '←',
                    outlined: true,
                    expand: false,
                    height: 46,
                    onPressed: () => setState(() => _activeStep--),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: TerminalActionButton(
                    label: 'NEXT →',
                    outlined: canGenerate,
                    borderColor: canGenerate ? t.line : t.lime,
                    foreground: canGenerate ? t.text : terminalInkOn(t.lime),
                    background: canGenerate ? null : t.lime,
                    onPressed: () => setState(() => _activeStep++),
                    height: 46,
                  ),
                ),
                if (canGenerate) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: isLoading ? 'RUNNING...' : 'CREATE →',
                      isLoading: isLoading,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      onPressed: isLoading ? null : _generateInvoices,
                      height: 46,
                    ),
                  ),
                ],
              ],
            )
          else
            Row(
              children: [
                TerminalActionButton(
                  label: '←',
                  outlined: true,
                  expand: false,
                  height: 46,
                  onPressed: () => setState(() => _activeStep--),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: isLoading
                        ? 'GENERATING PDF...'
                        : (!invoiceTypeSelected
                              ? 'GO TO 01 SCOPE →'
                              : (_hasMissingBaseRates
                                    ? 'GO TO 03 CAPS →'
                                    : 'CREATE INVOICE →')),
                    isLoading: isLoading,
                    background: canGenerate ? t.lime : t.orange,
                    foreground: terminalInkOn(canGenerate ? t.lime : t.orange),
                    onPressed: isLoading
                        ? null
                        : (!invoiceTypeSelected
                              ? () => setState(() => _activeStep = 0)
                              : (_hasMissingBaseRates
                                    ? () => setState(() => _activeStep = 2)
                                    : (selectionPresent
                                          ? _generateInvoices
                                          : null))),
                    height: 46,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  IconData _getFileTypeIcon(String extension) {
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'txt':
        return Icons.text_snippet_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _getFileTypeColor(TerminalThemeContext t, String extension) {
    switch (extension) {
      case 'pdf':
        return t.error;
      case 'doc':
      case 'docx':
        return t.lime;
      case 'txt':
        return t.cobalt;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return t.orange;
      default:
        return t.muted;
    }
  }

  Future<void> _pickAdditionalFiles() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'jpg', 'jpeg', 'png'],
      );

      if (result != null) {
        setState(() {
          _additionalAttachments.addAll(
            result.paths.map((path) => File(path!)).toList(),
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorPickingFiles(e.toString()))),
        );
      }
    }
  }

  /// Validates all invoice line items against NDIS price caps.
  /// Returns a list of items that exceed their NDIS price cap.
  Future<List<Map<String, dynamic>>> _validateNdisPriceCaps() async {
    final l10n = AppLocalizations.of(context)!;
    final List<Map<String, dynamic>> itemsExceedingCap = [];
    final apiMethod = ref.read(app_providers.apiMethodProvider);

    try {
      if (widget.selectedEmployeesAndClients?.isEmpty == true) {
        return itemsExceedingCap;
      }

      List<Map<String, dynamic>> clientAssignments = [];

      for (var employee in widget.selectedEmployeesAndClients!) {
        final employeeEmail = employee['employee']?['email'] as String? ?? '';
        final selectedClients = employee['clients'] as List<dynamic>? ?? [];

        if (employeeEmail.isNotEmpty) {
          final assignments = await apiMethod.getUserAssignments(employeeEmail);

          if (assignments['success'] == true &&
              assignments['assignments'] != null) {
            final assignmentsList = assignments['assignments'] as List<dynamic>;

            for (var client in selectedClients) {
              final clientEmail = client['email'] as String? ?? '';

              for (var assignment in assignmentsList) {
                if (assignment is Map<String, dynamic>) {
                  final assignmentClientEmail =
                      assignment['clientEmail'] as String? ?? '';
                  if (assignmentClientEmail == clientEmail) {
                    clientAssignments.add(assignment);
                    break;
                  }
                }
              }
            }
          }
        }
      }

      for (final assignment in clientAssignments) {
        final clientEmail =
            assignment['clientEmail'] as String? ?? l10n.unknownClient;
        final clientName = _safePersonName(
          assignment['clientName']?.toString(),
          fallback: 'Participant',
        );

        String clientState = assignment['clientState'] as String? ?? '';
        if (clientState.isEmpty &&
            clientEmail.isNotEmpty &&
            clientEmail != l10n.unknownClient) {
          try {
            final clientDetails = await apiMethod.getClientDetails(clientEmail);
            if (clientDetails != null && clientDetails['success'] == true) {
              clientState = clientDetails['clientState'] as String? ?? '';
            }
          } catch (e) {
            debugPrint('Error fetching client details for state: $e');
          }
        }
        if (clientState.isEmpty) {
          clientState = 'NSW';
        }

        final schedule = assignment['schedule'] as List<dynamic>? ?? [];

        for (final scheduleItem in schedule) {
          final ndisItem = scheduleItem['ndisItem'] as Map<String, dynamic>?;
          if (ndisItem == null) continue;

          final itemNumber = ndisItem['itemNumber'] as String?;
          final itemName = ndisItem['itemName'] as String?;
          if (itemNumber == null || itemName == null) continue;

          final organizationId = _resolveOrganizationId();
          final clientId = assignment['clientId']?.toString() ?? '';

          final pricingData = await apiMethod.getPricingLookup(
            organizationId,
            itemNumber,
            clientId: clientId.isNotEmpty ? clientId : null,
          );

          final supportItemDetails = await apiMethod.getSupportItemDetails(
            itemNumber,
          );

          double currentPrice = 0.0;
          if (pricingData != null) {
            final num? customPrice = pricingData['customPrice'] as num?;
            final num? price = pricingData['price'] as num?;
            final double? resolved = (customPrice ?? price)?.toDouble();
            if (resolved != null && resolved > 0) {
              currentPrice = double.parse(resolved.toStringAsFixed(2));
            }
          }

          double? ndisCapPrice;
          if (supportItemDetails != null &&
              supportItemDetails['priceCaps'] != null) {
            final priceCaps =
                supportItemDetails['priceCaps'] as Map<String, dynamic>;

            if (priceCaps['standard'] != null && priceCaps['standard'] is Map) {
              final standardCaps =
                  priceCaps['standard'] as Map<String, dynamic>;
              if (standardCaps[clientState] != null &&
                  standardCaps[clientState] is num) {
                ndisCapPrice = (standardCaps[clientState] as num).toDouble();
              }
            }

            if (ndisCapPrice == null &&
                priceCaps['highIntensity'] != null &&
                priceCaps['highIntensity'] is Map) {
              final highIntensityCaps =
                  priceCaps['highIntensity'] as Map<String, dynamic>;
              if (highIntensityCaps[clientState] != null &&
                  highIntensityCaps[clientState] is num) {
                ndisCapPrice = (highIntensityCaps[clientState] as num)
                    .toDouble();
              }
            }
          }

          if (ndisCapPrice != null &&
              ndisCapPrice > 0 &&
              currentPrice > ndisCapPrice) {
            itemsExceedingCap.add({
              'itemNumber': itemNumber,
              'itemName': itemName,
              'clientName': clientName,
              'clientEmail': clientEmail,
              'clientState': clientState,
              'currentPrice': currentPrice,
              'ndisCapPrice': ndisCapPrice,
              'excessAmount': currentPrice - ndisCapPrice,
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error validating NDIS price caps: $e');
    }

    return itemsExceedingCap;
  }

  /// Sharp BauhausDialog warning user about items exceeding NDIS price caps.
  Future<bool> _showNdisPriceCapWarningDialog(
    List<Map<String, dynamic>> itemsExceedingCap,
  ) async {
    bool shouldProceed = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        final l10n = AppLocalizations.of(context)!;

        return BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.warning_rounded,
          title: Text(l10n.ndisCapExceededTitle.toUpperCase()),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.ndisCapExceededMessage,
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: t.text,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              ...itemsExceedingCap.asMap().entries.map((entry) {
                return _buildExceedingCapItem(t, entry.value, entry.key, l10n);
              }),
              const SizedBox(height: 14),
              TerminalPanel(
                color: t.card,
                borderColor: t.cobalt,
                stripeColor: t.cobalt,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ndisCapActionTitle.toUpperCase(),
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.cobalt,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '← ${l10n.ndisCapActionGoBack}',
                      style: t.mono(size: 10.5, color: t.muted),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '→ ${l10n.ndisCapActionProceed}',
                      style: t.mono(size: 10.5, color: t.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.goBackButton,
              variant: BauhausActionVariant.neutral,
              isSmall: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            BauhausActionButton(
              text: l10n.proceedButton,
              variant: BauhausActionVariant.danger,
              isSmall: true,
              onPressed: () {
                shouldProceed = true;
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );

    return shouldProceed;
  }

  Widget _buildExceedingCapItem(
    TerminalThemeContext t,
    Map<String, dynamic> item,
    int index,
    AppLocalizations l10n,
  ) {
    final safeClientName = _safePersonName(
      item['clientName']?.toString(),
      fallback: 'Participant',
    );
    return Padding(
      padding: EdgeInsets.only(top: index > 0 ? 8 : 0),
      child: TerminalPanel(
        color: t.card,
        borderColor: t.error,
        stripeColor: t.error,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.itemInfoTemplate(
                item['itemName'] ?? '',
                item['itemNumber'] ?? '',
              ),
              style: t.display(size: 13, weight: FontWeight.w800, color: t.text),
            ),
            const SizedBox(height: 3),
            Text(
              l10n.clientInfoTemplate(safeClientName, item['clientState'] ?? ''),
              style: t.mono(size: 10, color: t.muted),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCapPriceColumn(
                  t,
                  l10n.currentPriceLabel,
                  l10n.priceDisplay(
                    l10n.currencySymbol,
                    (item['currentPrice'] as num).toStringAsFixed(2),
                  ),
                  t.error,
                ),
                _buildCapPriceColumn(
                  t,
                  l10n.ndisCapLabel,
                  l10n.priceDisplay(
                    l10n.currencySymbol,
                    (item['ndisCapPrice'] as num).toStringAsFixed(2),
                  ),
                  t.lime,
                ),
                _buildCapPriceColumn(
                  t,
                  l10n.excessLabel,
                  l10n.priceDisplay(
                    l10n.currencySymbol,
                    (item['excessAmount'] as num).toStringAsFixed(2),
                  ),
                  t.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCapPriceColumn(
    TerminalThemeContext t,
    String label,
    String amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: t.mono(size: 8.5, weight: FontWeight.w700, color: t.muted),
        ),
        Text(
          amount,
          style: t
              .mono(size: 12.5, weight: FontWeight.w800, color: color)
              .copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }

  Future<void> _generateInvoices() async {
    HapticFeedback.selectionClick();

    setState(() => _isValidatingPriceCaps = true);

    try {
      final itemsExceedingCap = await _validateNdisPriceCaps();

      if (mounted) {
        setState(() => _isValidatingPriceCaps = false);
      }

      if (itemsExceedingCap.isNotEmpty) {
        final shouldProceed = await _showNdisPriceCapWarningDialog(
          itemsExceedingCap,
        );
        if (!shouldProceed) {
          return;
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isValidatingPriceCaps = false);
      }
      debugPrint('Error during NDIS price cap validation: $e');
    }

    if (!mounted) return;

    final viewModel = ref.read(enhancedInvoiceViewModelProvider.notifier);
    try {
      final organizationId = _resolveOrganizationId();
      final effectiveUseAdminBankDetails = _invoiceType == 'client'
          ? true
          : _useAdminBankDetails;
      final l10n = AppLocalizations.of(context)!;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      showAppSnackBar(
        context,
        l10n.generatingInvoices,
        type: AppSnackType.warning,
        duration: const Duration(seconds: 10),
      );

      Future<List<String>> runGeneration({
        bool allowBlocked = false,
        String? reason,
      }) {
        return viewModel.generateInvoices(
          context,
          selectedEmployeesAndClients: widget.selectedEmployeesAndClients,
          organizationId: organizationId,
          validatePrices: true,
          allowPriceCapOverride: _allowPriceOverride,
          includeDetailedPricingInfo: true,
          applyTax: _showTax,
          taxRate: _taxRate,
          includeExpenses: _includeExpenses,
          attachedPhotos: _attachedPhotos,
          photoDescription: _photoDescription,
          additionalAttachments: _additionalAttachments,
          priceOverrides: _priceOverrides.isNotEmpty ? _priceOverrides : null,
          useAdminBankDetails: effectiveUseAdminBankDetails,
          startDate: _selectedStartDate,
          endDate: _selectedEndDate,
          invoiceType: _invoiceType,
          recurrence: _isRecurring
              ? {'isRecurring': true, 'frequency': _recurrenceFrequency}
              : null,
          allowBlockedItems: allowBlocked,
          blockedOverrideReason: reason,
        );
      }

      var generatedPaths = await runGeneration(
        allowBlocked: !_enforceRegistrationPolicy,
      );

      final notes = ref.read(enhancedInvoiceServiceProvider).registrationNotes;
      final clamped = notes.where((n) => n['clamped'] == true).toList();
      final blocked = notes.where((n) => n['blocked'] == true).toList();
      if (clamped.isNotEmpty && mounted) {
        messenger.hideCurrentSnackBar();
        showAppSnackBar(
          context,
          l10n.invoiceRegClampedNote(clamped.length),
          type: AppSnackType.warning,
        );
      }
      if (blocked.isNotEmpty && mounted) {
        final reason = await promptBlockedInclusion(context, blocked);
        if (reason != null && mounted) {
          generatedPaths = await runGeneration(
            allowBlocked: true,
            reason: reason,
          );
        } else if (mounted) {
          messenger.hideCurrentSnackBar();
          showAppSnackBar(
            context,
            l10n.invoiceRegBlockedExcluded(blocked.length),
            type: AppSnackType.warning,
          );
        }
      }

      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      if (generatedPaths.isNotEmpty) {
        HapticFeedback.lightImpact();
        setState(() => _activeStep = 3);
        showAppSnackBar(
          context,
          'Generated ${generatedPaths.length} invoice PDF(s).',
          type: AppSnackType.success,
        );
      } else {
        showAppSnackBar(
          context,
          l10n.noInvoicesGenerated,
          type: AppSnackType.warning,
        );
      }
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      final errorMsg = e.toString();
      if (errorMsg.contains('BANK_DETAILS_NOT_FOUND')) {
        showDialog(
          context: context,
          builder: (dialogContext) => BauhausDialog(
            tone: BauhausDialogTone.danger,
            icon: Icons.account_balance_outlined,
            title: Text(l10n.bankDetailsMissingTitle),
            content: Text(l10n.bankDetailsMissingMessage),
            actions: [
              BauhausActionButton(
                text: l10n.okButton,
                isSmall: true,
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ],
          ),
        );
      } else {
        showAppSnackBar(
          context,
          l10n.errorGeneratingInvoices(e.toString()),
          type: AppSnackType.error,
          duration: const Duration(seconds: 5),
        );
      }
    }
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

  String _formatDate(DateTime dt) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }
    return DateFormat.yMd(
      Localizations.localeOf(context).toString(),
    ).format(dt);
  }

  Future<void> _openPriceOverrideView() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      List<Map<String, dynamic>> clientAssignments = [];

      if (widget.selectedEmployeesAndClients != null) {
        for (var employee in widget.selectedEmployeesAndClients!) {
          final employeeEmail = employee['employee']?['email'] as String? ?? '';
          final selectedClients = employee['clients'] as List<dynamic>? ?? [];

          if (employeeEmail.isNotEmpty) {
            final apiMethod = ref.read(app_providers.apiMethodProvider);
            final assignments = await apiMethod.getUserAssignments(
              employeeEmail,
            );

            if (assignments['success'] == true &&
                assignments['assignments'] != null) {
              final assignmentsList =
                  assignments['assignments'] as List<dynamic>;

              for (var client in selectedClients) {
                final clientEmail = client['email'] as String? ?? '';

                for (var assignment in assignmentsList) {
                  if (assignment is Map<String, dynamic>) {
                    final assignmentClientEmail =
                        assignment['clientEmail'] as String? ?? '';
                    if (assignmentClientEmail == clientEmail) {
                      clientAssignments.add(assignment);
                      break;
                    }
                  }
                }
              }
            }
          }
        }
      }

      if (!mounted) return;

      final result = await Navigator.push<Map<String, Map<String, dynamic>>>(
        context,
        MaterialPageRoute(
          builder: (context) => PriceOverrideView(
            clientId: clientAssignments.isNotEmpty
                ? clientAssignments.first['clientId'] ?? ''
                : '',
            organizationId: clientAssignments.isNotEmpty
                ? clientAssignments.first['organizationId'] ?? widget.genKey
                : widget.genKey,
            clientAssignments: clientAssignments,
          ),
        ),
      );

      if (result != null && result.isNotEmpty) {
        setState(() => _priceOverrides = result);
        await _preflightRateCheck(preserveExisting: true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.priceOverrideApplied(result.length)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorLoadingAssignmentsError(e.toString())),
          ),
        );
      }
    }
  }

  void _openOrganizationPricingManagement() {
    final orgId = _resolveOrganizationId();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NdisPricingManagementView(
          organizationId: orgId,
          adminEmail: widget.email,
          organizationName: widget.organizationName,
        ),
      ),
    );
  }

  void _openPricingConfiguration() {
    final l10n = AppLocalizations.of(context)!;
    final orgId = _resolveOrganizationId();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PricingConfigurationView(
          organizationId: orgId,
          adminEmail: widget.email,
          organizationName:
              widget.organizationName ?? l10n.organizationFallback,
        ),
      ),
    );
  }

  /// Sharp Dark Kinetic Terminal modal listing missing org & client base rates.
  void _showMissingRatesModal() {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (context) {
        final t = TerminalTheme.forContext(context);
        final hasClientIssues =
            _strictClientGating && _missingClientRatesByItem.isNotEmpty;
        final hasAnyMissing = _missingRateItems.isNotEmpty || hasClientIssues;
        final int totalIssues =
            _missingRateItems.length + _missingClientRatesByItem.length;
        final accent = hasAnyMissing ? t.orange : t.lime;

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Container(
              decoration: BoxDecoration(
                color: t.panel,
                border: Border(
                  top: BorderSide(color: accent, width: 2),
                  left: BorderSide(color: t.line, width: 1),
                  right: BorderSide(color: t.line, width: 1),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border(
                        bottom: BorderSide(color: t.line, width: 1.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(width: 4, height: 20, color: accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            (hasAnyMissing
                                    ? l10n.missingBaseRatesTitle
                                    : l10n.missingItemsTitle)
                                .toUpperCase(),
                            style: t.display(
                              size: 15,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        if (_isCheckingRates)
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: accent,
                            ),
                          )
                        else
                          TerminalStatusChip(
                            label: hasAnyMissing
                                ? '$totalIssues MISSING'
                                : 'ALL CLEAR',
                            color: accent,
                            filled: true,
                            fontSize: 9,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: controller,
                      padding: const EdgeInsets.all(14),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.pricingManagement,
                                icon: Icons.settings_suggest_rounded,
                                outlined: true,
                                height: 40,
                                onPressed: _openOrganizationPricingManagement,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.setFallbackRate,
                                icon: Icons.tune_rounded,
                                outlined: true,
                                height: 40,
                                onPressed: () {
                                  Navigator.pop(context);
                                  _openPricingConfiguration();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (!hasAnyMissing)
                          TerminalNoticeBanner(
                            message: l10n.preflightSuccess,
                            isError: false,
                            label: 'READY',
                          ),
                        if (_missingRateItems.isNotEmpty) ...[
                          TerminalSectionBar(
                            title: 'ORG RATES',
                            trailing: '${_missingRateItems.length} MISSING',
                            accent: t.orange,
                          ),
                          const SizedBox(height: 8),
                          ..._missingRateItems.map((itemNumber) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TerminalPanel(
                                color: t.card,
                                borderColor: t.line,
                                stripeColor: t.orange,
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  itemNumber,
                                                  style: t.mono(
                                                    size: 12,
                                                    weight: FontWeight.w800,
                                                    color: t.text,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              SourceBadge(
                                                source:
                                                    _itemPricingSource[itemNumber] ??
                                                    'fallback',
                                                isSmall: true,
                                                tooltip:
                                                    l10n.pricingSourceTooltip,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _supportItemNames[itemNumber] ??
                                                l10n.supportItemNameUnavailable,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.mono(
                                              size: 10,
                                              color: t.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TerminalActionButton(
                                      label: l10n.addOrgRateButton,
                                      expand: false,
                                      height: 34,
                                      background: t.cobalt,
                                      foreground: terminalInkOn(t.cobalt),
                                      onPressed: () =>
                                          _promptAddOrgBaseRate(itemNumber),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                        if (hasClientIssues) ...[
                          const SizedBox(height: 12),
                          TerminalSectionBar(
                            title: 'CLIENT RATES',
                            trailing:
                                '${_missingClientRatesByItem.length} ITEMS',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 8),
                          ..._missingClientRatesByItem.entries.map((entry) {
                            final itemNumber = entry.key;
                            final clients = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: t.card,
                                  border: Border.all(color: t.line, width: 1),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: t.primaryContainer,
                                        border: Border(
                                          bottom: BorderSide(
                                            color: t.line,
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  itemNumber,
                                                  style: t.mono(
                                                    size: 12,
                                                    weight: FontWeight.w800,
                                                    color: t.onPrimaryContainer,
                                                  ),
                                                ),
                                                Text(
                                                  _supportItemNames[itemNumber] ??
                                                      l10n.supportItemNameUnavailable,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: t.mono(
                                                    size: 9.5,
                                                    color: t.onPrimaryContainer
                                                        .withValues(alpha: 0.8),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TerminalActionButton(
                                            label: l10n.addOrgRateButton,
                                            expand: false,
                                            height: 32,
                                            background: t.cobalt,
                                            foreground: terminalInkOn(t.cobalt),
                                            onPressed: () =>
                                                _promptAddOrgBaseRate(
                                                  itemNumber,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...clients.map((client) {
                                      final safeClientName = _safePersonName(
                                        client['clientName'],
                                        fallback: 'Participant',
                                      );
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              color: t.line,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            TerminalMonogramTile(
                                              name: safeClientName,
                                              accent: t.muted,
                                              size: 28,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                safeClientName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: t.mono(
                                                  size: 11,
                                                  weight: FontWeight.w700,
                                                  color: t.text,
                                                ),
                                              ),
                                            ),
                                            TerminalActionButton(
                                              label: l10n.addClientRateButton,
                                              expand: false,
                                              height: 30,
                                              outlined: true,
                                              borderColor: t.lime,
                                              foreground: t.lime,
                                              onPressed: () =>
                                                  _promptAddClientBaseRate(
                                                    itemNumber,
                                                    client,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                        const SizedBox(height: 16),
                        TerminalActionButton(
                          label: l10n.closeButton,
                          outlined: true,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Prompt for entering an organization-wide base rate and save it.
  Future<void> _promptAddOrgBaseRate(String itemNumber) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final orgId = _resolveOrganizationId();
    final prefs = SharedPreferencesUtils();
    await prefs.init();
    final userEmail = prefs.getUserEmail() ?? widget.email;

    if (!mounted) {
      controller.dispose();
      return;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.info,
          icon: Icons.price_change_rounded,
          title: Text(l10n.addOrgBaseRateTitle),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                itemNumber,
                style: TerminalTheme.forContext(dialogContext).mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: TerminalTheme.forContext(dialogContext).muted,
                ),
              ),
              const SizedBox(height: 10),
              BauhausTextField(
                controller: controller,
                label: l10n.priceFieldLabel,
                prefixIcon: const Icon(Icons.attach_money_rounded, size: 18),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancel,
              variant: BauhausActionVariant.neutral,
              isSmall: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            BauhausActionButton(
              text: l10n.saveButton,
              variant: BauhausActionVariant.primary,
              isSmall: true,
              onPressed: () async {
                final price = double.tryParse(controller.text.trim());
                if (price == null || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.invalidPriceError)),
                  );
                  return;
                }
                try {
                  final api = ref.read(app_providers.apiMethodProvider);
                  await api.saveAsCustomPricing(
                    orgId,
                    itemNumber,
                    price,
                    'fixed',
                    userEmail,
                  );
                  if (mounted) {
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.baseRateSaveSuccess)),
                    );
                    setState(() {
                      _itemPricingSource[itemNumber] = 'organization';
                      _missingRateItems.removeWhere((i) => i == itemNumber);
                      _missingClientRatesByItem.remove(itemNumber);
                      _hasMissingBaseRates =
                          _missingRateItems.isNotEmpty ||
                          _missingClientRatesByItem.isNotEmpty;
                    });
                    _preflightRateCheck(preserveExisting: true);
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.baseRateSaveError(e.toString())),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  /// Prompt for entering a client-specific base rate and save it.
  Future<void> _promptAddClientBaseRate(
    String itemNumber,
    Map<String, String> client,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final orgId = _resolveOrganizationId();
    final clientId = client['clientId'] ?? '';
    final clientName = _safePersonName(
      client['clientName'],
      fallback: 'Participant',
    );
    final prefs = SharedPreferencesUtils();
    await prefs.init();
    final userEmail = prefs.getUserEmail() ?? widget.email;

    if (!mounted) {
      controller.dispose();
      return;
    }

    if (clientId.isEmpty) {
      controller.dispose();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.missingClientIdError)));
      return;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.info,
          icon: Icons.person_outline,
          title: Text(l10n.addClientBaseRateTitle(clientName)),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                itemNumber,
                style: TerminalTheme.forContext(dialogContext).mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: TerminalTheme.forContext(dialogContext).muted,
                ),
              ),
              const SizedBox(height: 10),
              BauhausTextField(
                controller: controller,
                label: l10n.priceFieldLabel,
                prefixIcon: const Icon(Icons.attach_money_rounded, size: 18),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancel,
              variant: BauhausActionVariant.neutral,
              isSmall: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            BauhausActionButton(
              text: l10n.saveButton,
              variant: BauhausActionVariant.primary,
              isSmall: true,
              onPressed: () async {
                final price = double.tryParse(controller.text.trim());
                if (price == null || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.invalidPriceError)),
                  );
                  return;
                }
                try {
                  final api = ref.read(app_providers.apiMethodProvider);
                  await api.saveClientCustomPricing(
                    orgId,
                    clientId,
                    itemNumber,
                    price,
                    'fixed',
                    userEmail,
                  );
                  if (mounted) {
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.clientBaseRateSaveSuccess)),
                    );
                    setState(() {
                      _itemPricingSource[itemNumber] = 'client_specific';
                      final list = _missingClientRatesByItem[itemNumber];
                      if (list != null) {
                        list.removeWhere(
                          (e) => (e['clientId'] ?? '') == clientId,
                        );
                        if (list.isEmpty) {
                          _missingClientRatesByItem.remove(itemNumber);
                        } else {
                          _missingClientRatesByItem[itemNumber] = list;
                        }
                      }
                      _hasMissingBaseRates =
                          _missingRateItems.isNotEmpty ||
                          _missingClientRatesByItem.isNotEmpty;
                    });
                    _preflightRateCheck(preserveExisting: true);
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          l10n.clientBaseRateSaveError(e.toString()),
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  Future<void> _sendInvoices(String pdfPath) async {
    final viewModel = ref.read(enhancedInvoiceViewModelProvider.notifier);

    try {
      final result = await viewModel.sendInvoiceEmails(
        pdfPath,
        widget.email,
        widget.genKey,
      );

      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        showAppSnackBar(
          context,
          result ? l10n.invoicesSentSuccess : l10n.invoicesSentError,
          type: result ? AppSnackType.success : AppSnackType.error,
        );
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        showAppSnackBar(
          context,
          l10n.errorSendingInvoices(e.toString()),
          type: AppSnackType.error,
          duration: const Duration(seconds: 5),
        );
      }
    }
  }

  Future<void> _viewPdf(String pdfPath) async {
    try {
      final state = ref.read(enhancedInvoiceViewModelProvider);
      List<String> receiptUrls = [];

      final index = state.generatedPdfPaths.indexOf(pdfPath);
      if (index != -1 && index < state.invoices.length) {
        final invoiceData = state.invoices[index];

        try {
          final expenses = invoiceData['expenses'] as List<dynamic>?;
          if (expenses != null) {
            for (var expense in expenses) {
              if (expense is Map<String, dynamic>) {
                final receiptFiles = expense['receiptFiles'] as List?;
                final receiptPhotos = expense['receiptPhotos'] as List?;
                final receiptUrl = expense['receiptUrl'] as String?;

                String? resolveToDownloadUrl(String value) {
                  final resolved = AppConfig.resolveResourceUrl(value);
                  if (!(resolved.startsWith('http://') ||
                      resolved.startsWith('https://'))) {
                    return null;
                  }
                  try {
                    if (AppConfig.isPrivateR2StorageUrl(resolved)) {
                      return AppConfig.buildFilesProxyUrl(resolved);
                    }
                    return AppConfig.buildFilesDownloadUrl(resolved);
                  } catch (_) {
                    return resolved;
                  }
                }

                if (receiptFiles != null) {
                  for (var file in receiptFiles) {
                    if (file is String && file.trim().isNotEmpty) {
                      final fullUrl = resolveToDownloadUrl(file.trim());
                      if (fullUrl != null) receiptUrls.add(fullUrl);
                    }
                  }
                }

                if (receiptPhotos != null) {
                  for (var photo in receiptPhotos) {
                    if (photo is String && photo.trim().isNotEmpty) {
                      final fullUrl = resolveToDownloadUrl(photo.trim());
                      if (fullUrl != null) receiptUrls.add(fullUrl);
                    }
                  }
                }

                if (receiptUrl != null && receiptUrl.trim().isNotEmpty) {
                  final fullUrl = resolveToDownloadUrl(receiptUrl.trim());
                  if (fullUrl != null) receiptUrls.add(fullUrl);
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error extracting receipts in _viewPdf: $e');
        }
      }

      receiptUrls = receiptUrls.toSet().toList();

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              PdfViewPage(pdfPath: pdfPath, receiptUrls: receiptUrls),
        ),
      );
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorViewingPdf(e.toString()))),
        );
      }
    }
  }
}
