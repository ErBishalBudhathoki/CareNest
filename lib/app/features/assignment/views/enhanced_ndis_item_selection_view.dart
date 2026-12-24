import 'dart:async';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/models/ndis_matcher.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/logging.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/features/pricing/viewmodels/scoped_pricing_editor.dart';
import 'package:carenest/app/features/pricing/widgets/regional_price_editor.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class EnhancedNdisItemSelectionResult {
  final NDISItem ndisItem;
  final double? customPrice;
  final String pricingType; // 'standard', 'high_intensity', 'custom'
  final bool isCustomPriceSet;
  final Map<String, dynamic>? customPricing;

  EnhancedNdisItemSelectionResult({
    required this.ndisItem,
    this.customPrice,
    required this.pricingType,
    required this.isCustomPriceSet,
    this.customPricing,
  });
}

class EnhancedNdisItemSelectionView extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? clientId;
  final bool highIntensity;
  final String? userState; // Australian state for pricing

  const EnhancedNdisItemSelectionView({
    super.key,
    this.organizationId,
    this.clientId,
    this.highIntensity = false,
    this.userState,
  });

  @override
  ConsumerState<EnhancedNdisItemSelectionView> createState() =>
      _EnhancedNdisItemSelectionViewState();
}

class _EnhancedNdisItemSelectionViewState
    extends ConsumerState<EnhancedNdisItemSelectionView> {
  static const int _pricingChunkSize = 160;
  static const double _prefetchTriggerPx = 600;
  static const Duration _searchDebounceDelay = Duration(milliseconds: 250);
  static const String _scopeOrganization = 'organization';
  static const String _scopeClient = 'client';

  late final NDISMatcher _ndisMatcher;
  late final ApiMethod _apiMethod;
  final SharedPreferencesUtils _sharedPrefs = SharedPreferencesUtils();
  final ScrollController _listScrollController = ScrollController();

  List<NDISItem> _allNdisItems = [];
  List<NDISItem> _filteredNdisItems = [];
  final Map<String, Map<String, dynamic>> _pricingData = {};
  final Set<String> _loadedPricingItems = <String>{};
  final Set<String> _pricingItemsInFlight = <String>{};
  bool _isLoading = true;
  bool _isLoadingCustomPrices = false; // Track loading of custom prices
  bool _queueAnotherPricingPass = false;
  String _searchQuery = '';
  bool _showLegacyItems = false;
  String? _resolvedOrganizationId;
  double? _fallbackBaseRate; // Cached organization fallback base rate
  Timer? _searchDebounce;

  // Price override controls
  final Map<String, TextEditingController> _priceControllers = {};
  final Map<String, bool> _showPriceOverride = {};
  final Map<String, bool> _isCustomPriceEnabled = {};
  final Map<String, String> _selectedPricingScope = {};
  final Map<String, bool> _isSavingCustomPrice = {}; // Track saving status
  final Map<String, Map<String, PricingDraft>> _pricingDrafts = {};

  PricingDraft _draftFor(String itemNumber, {String? scope}) {
    final selectedScope = scope ?? _getSelectedScope(itemNumber);
    return (_pricingDrafts[itemNumber] ??= {}).putIfAbsent(
      selectedScope,
      () => PricingDraft(
        _getCustomPricingForScope(itemNumber, scope: selectedScope),
        _toPositiveDouble(_fallbackBaseRate) ?? 50,
      ),
    );
  }

  Map<String, dynamic>? _effectiveCustomPricing(String itemNumber) {
    final data = _pricingData[itemNumber];
    final client = data?['clientCustomPricing'] as Map<String, dynamic>?;
    final organization = data?['orgCustomPricing'] as Map<String, dynamic>?;
    return (_hasClientScope ? client : null) ?? organization;
  }

  Map<String, dynamic>? _priceCaps(NDISItem item) {
    final caps = _pricingData[item.itemNumber]?['supportItem']?['priceCaps'];
    return caps is Map ? Map<String, dynamic>.from(caps) : null;
  }

  String _formatRegionalCaps(NDISItem item) {
    final caps = _priceCaps(item);
    String part(String label, PriceRegion region) {
      final value = regionalPricingCap(item, region, caps: caps);
      final text = value != null ? '\$${value.toStringAsFixed(2)}' : 'N/A';
      return '$label $text';
    }

    return '${part('NAT', PriceRegion.national)} · '
        '${part('REM', PriceRegion.remote)} · '
        '${part('V-REM', PriceRegion.veryRemote)}';
  }

  bool _hasUnsavedPricing(String itemNumber) =>
      _pricingDrafts[itemNumber]?.values.any((draft) => draft.isDirty) ?? false;

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _ndisMatcher = NDISMatcher(apiMethod: _apiMethod);
    _listScrollController.addListener(_onListScroll);
    _initializeUserState();
    _loadNdisItems();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _listScrollController.dispose();

    // Dispose all price controllers
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onListScroll() {
    if (_isLoading ||
        _isLoadingCustomPrices ||
        !_listScrollController.hasClients) {
      return;
    }

    final position = _listScrollController.position;
    if (position.maxScrollExtent - position.pixels <= _prefetchTriggerPx) {
      unawaited(_loadPricingData());
    }
  }

  void _applyFilters() {
    final lowerQuery = _searchQuery.trim().toLowerCase();
    final searchFiltered = lowerQuery.isEmpty
        ? _allNdisItems
        : _allNdisItems.where((item) {
            return item.itemNumber.toLowerCase().contains(lowerQuery) ||
                item.itemName.toLowerCase().contains(lowerQuery);
          }).toList();

    // Legacy catalogue items are hidden unless the user opts in.
    final visibleItems = _showLegacyItems
        ? searchFiltered
        : searchFiltered.where((item) => !item.isLegacy).toList();

    if (widget.highIntensity) {
      _filteredNdisItems = visibleItems
          .where(isHighIntensityPricingItem)
          .toList();
      return;
    }

    _filteredNdisItems = visibleItems;
  }

  Future<String?> _resolveOrganizationId() async {
    if (widget.organizationId != null) return widget.organizationId;
    if (_resolvedOrganizationId != null) return _resolvedOrganizationId;

    await _sharedPrefs.init();
    _resolvedOrganizationId = _sharedPrefs.getString('organizationId');
    return _resolvedOrganizationId;
  }

  List<NDISItem> _getItemsForPricingLoad() {
    final sourceItems = widget.highIntensity
        ? _allNdisItems
        : (_searchQuery.trim().isNotEmpty ? _filteredNdisItems : _allNdisItems);

    final itemsToLoad = <NDISItem>[];
    for (final item in sourceItems) {
      final itemNumber = item.itemNumber;
      if (_loadedPricingItems.contains(itemNumber) ||
          _pricingItemsInFlight.contains(itemNumber)) {
        continue;
      }
      itemsToLoad.add(item);
      if (itemsToLoad.length >= _pricingChunkSize) break;
    }
    return itemsToLoad;
  }

  bool _hasPendingPricingItems() {
    final sourceItems = widget.highIntensity
        ? _allNdisItems
        : (_searchQuery.trim().isNotEmpty ? _filteredNdisItems : _allNdisItems);
    for (final item in sourceItems) {
      final itemNumber = item.itemNumber;
      if (!_loadedPricingItems.contains(itemNumber) &&
          !_pricingItemsInFlight.contains(itemNumber)) {
        return true;
      }
    }
    return false;
  }

  bool get _hasClientScope =>
      widget.clientId != null && widget.clientId!.trim().isNotEmpty;

  String _getSelectedScope(String itemNumber) {
    final selected = _selectedPricingScope[itemNumber];
    if (selected == _scopeClient && _hasClientScope) return _scopeClient;
    if (selected == _scopeOrganization) return _scopeOrganization;

    final existingData = _pricingData[itemNumber];
    final existingCustomPricing =
        existingData?['customPricing'] as Map<String, dynamic>?;
    if (existingCustomPricing != null) {
      if (existingCustomPricing['clientSpecific'] == true && _hasClientScope) {
        return _scopeClient;
      }
      if (existingCustomPricing['clientSpecific'] == false) {
        return _scopeOrganization;
      }
    }

    return _hasClientScope ? _scopeClient : _scopeOrganization;
  }

  bool _isClientScopeSelected(String itemNumber) {
    return _getSelectedScope(itemNumber) == _scopeClient;
  }

  Map<String, dynamic>? _getCustomPricingForScope(
    String itemNumber, {
    String? scope,
    Map<String, dynamic>? itemData,
  }) {
    final data = itemData ?? _pricingData[itemNumber];
    if (data == null) return null;

    final selectedScope = scope ?? _getSelectedScope(itemNumber);
    final clientCustom = data['clientCustomPricing'] as Map<String, dynamic>?;
    final orgCustom = data['orgCustomPricing'] as Map<String, dynamic>?;
    return selectedScope == _scopeClient ? clientCustom : orgCustom;
  }

  double? _getSavedCustomPriceForScope(String itemNumber, {String? scope}) {
    final customPricing = _getCustomPricingForScope(itemNumber, scope: scope);
    return _toPositiveDouble(customPricing?['customPrice']) ??
        _toPositiveDouble(customPricing?['price']) ??
        _toPositiveDouble(customPricing?['fixedPrice']);
  }

  Map<String, dynamic>? _resolveScopedCustomPricingForItem(
    String itemNumber, {
    Map<String, dynamic>? clientCustomPricing,
    Map<String, dynamic>? orgCustomPricing,
    Map<String, dynamic>? fallbackCustomPricing,
  }) {
    return (_hasClientScope ? clientCustomPricing : null) ?? orgCustomPricing;
  }

  void _setSelectedScope(String itemNumber, String scope, {NDISItem? item}) {
    if (scope == _scopeClient && !_hasClientScope) return;
    if (scope != _scopeClient && scope != _scopeOrganization) return;
    if (_isSavingCustomPrice[itemNumber] == true) return;
    setState(() {
      _selectedPricingScope[itemNumber] = scope;
      _priceControllers[itemNumber]?.text = _draftFor(itemNumber).priceText;
    });
  }

  double? _toPositiveDouble(dynamic value) {
    return positivePricingValue(value);
  }

  Map<String, dynamic> _buildStandardPriceCapsFromItem(NDISItem item) {
    // NDIS publishes National / Remote / Very Remote caps only (2026-27).
    final national = item.regionalPrices[PriceRegion.national];
    final remote = item.regionalPrices[PriceRegion.remote];
    final veryRemote = item.regionalPrices[PriceRegion.veryRemote];

    final caps = <String, dynamic>{};
    if (national != null && national > 0) caps['national'] = national;
    if (remote != null && remote > 0) caps['remote'] = remote;
    if (veryRemote != null && veryRemote > 0) caps['veryRemote'] = veryRemote;

    if (caps.isEmpty) return const <String, dynamic>{};
    return caps;
  }

  Map<String, dynamic>? _buildSupportItemFromLookup(
    NDISItem item,
    Map<String, dynamic>? pricingLookup,
  ) {
    final rawPriceCaps = pricingLookup?['priceCaps'];
    Map<String, dynamic>? normalizedPriceCaps;

    if (rawPriceCaps is Map<String, dynamic>) {
      normalizedPriceCaps = Map<String, dynamic>.from(rawPriceCaps);
    } else if (rawPriceCaps is Map) {
      normalizedPriceCaps = Map<String, dynamic>.from(rawPriceCaps);
    }

    normalizedPriceCaps ??= _buildStandardPriceCapsFromItem(item);
    if (normalizedPriceCaps.isEmpty) return null;

    return <String, dynamic>{
      'supportItemNumber': item.itemNumber,
      'supportItemName': pricingLookup?['supportItemName'] ?? item.itemName,
      'priceCaps': normalizedPriceCaps,
    };
  }

  Map<String, dynamic>? _buildCustomPricingFromLookup(
    Map<String, dynamic>? pricingLookup,
  ) {
    if (pricingLookup == null) return null;

    final source = pricingLookup['source']?.toString().toLowerCase().trim();
    final isCustomSource =
        source == 'client_specific' ||
        source == 'client-specific' ||
        source == 'organization' ||
        source == 'organization_specific' ||
        source == 'organization-specific';
    if (!isCustomSource &&
        (pricingLookup['_id'] == null ||
            const {
              'ndis_default',
              'fallback',
              'base_rate',
              'fallback_base_rate',
            }.contains(source))) {
      return null;
    }

    final resolvedPrice =
        _toPositiveDouble(pricingLookup['customPrice']) ??
        _toPositiveDouble(pricingLookup['price']) ??
        _toPositiveDouble(pricingLookup['fixedPrice']);
    if (resolvedPrice == null) return null;

    final isClientSpecific =
        pricingLookup['clientSpecific'] == true ||
        source == 'client_specific' ||
        source == 'client-specific';
    final pricingClientId = pricingLookup['clientId'];
    if (isClientSpecific &&
        (!_hasClientScope ||
            (pricingClientId != null &&
                pricingClientId.toString() != widget.clientId?.trim()))) {
      return null;
    }

    return <String, dynamic>{
      ...pricingLookup,
      'price': resolvedPrice,
      'customPrice': resolvedPrice,
      'fixedPrice': resolvedPrice,
      'clientSpecific': isClientSpecific,
      'clientId': pricingClientId,
      'source': isClientSpecific
          ? 'Client Custom Price'
          : 'Organization Custom Price',
    };
  }

  Map<String, dynamic> _buildPricingEntry(
    NDISItem item, {
    Map<String, dynamic>? clientAwareLookup,
    Map<String, dynamic>? organizationLookup,
  }) {
    final clientAwareCustom = _buildCustomPricingFromLookup(clientAwareLookup);
    final organizationCustom = _buildCustomPricingFromLookup(
      organizationLookup,
    );

    Map<String, dynamic>? clientCustomPricing;
    if (clientAwareCustom != null &&
        clientAwareCustom['clientSpecific'] == true) {
      clientCustomPricing = clientAwareCustom;
    }

    Map<String, dynamic>? orgCustomPricing;
    if (organizationCustom != null &&
        organizationCustom['clientSpecific'] == false) {
      orgCustomPricing = organizationCustom;
    } else if (clientAwareCustom != null &&
        clientAwareCustom['clientSpecific'] == false) {
      orgCustomPricing = clientAwareCustom;
    }

    final customPricingData = _resolveScopedCustomPricingForItem(
      item.itemNumber,
      clientCustomPricing: clientCustomPricing,
      orgCustomPricing: orgCustomPricing,
      fallbackCustomPricing: clientAwareCustom ?? organizationCustom,
    );
    final supportItem =
        _buildSupportItemFromLookup(item, clientAwareLookup) ??
        _buildSupportItemFromLookup(item, organizationLookup);

    final hasHighIntensityPricing = isHighIntensityPricingItem(item);

    return <String, dynamic>{
      'clientCustomPricing': clientCustomPricing,
      'orgCustomPricing': orgCustomPricing,
      'customPricing': customPricingData,
      'supportItem': supportItem,
      'hasHighIntensityPricing': hasHighIntensityPricing,
    };
  }

  Future<void> _initializeUserState() async {
    // NDIS caps are national-only (2026-27); no per-state resolution.
    // Kept to ensure shared prefs are initialised early.
    await _sharedPrefs.init();
  }

  Future<void> _loadNdisItems() async {
    try {
      await _ndisMatcher.loadItems();
      if (!mounted) return;
      setState(() {
        _allNdisItems = _ndisMatcher.items;
        _applyFilters();
        _isLoading = false;
      });
      unawaited(_loadPricingData());
    } catch (e, s) {
      log.severe(
        "Failed to load NDIS items in EnhancedNdisItemSelectionView",
        e,
        s,
      );
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.failedToLoadNdisItems),
          ),
        );
      }
    }
  }

  /// Load pricing data for all currently filtered NDIS items.
  ///
  /// - Fetches custom pricing and support item details in batches.
  /// - Caches organization fallback base rate and uses it in `_getCappedPrice`
  ///   when no cap/state price exists.
  /// - Applies high-intensity filtering after pricing data loads.
  Future<void> _loadPricingData() async {
    if (_isLoading || _isLoadingCustomPrices) {
      _queueAnotherPricingPass = true;
      return;
    }

    final organizationId = await _resolveOrganizationId();
    if (organizationId == null) return;

    final itemsToLoad = _getItemsForPricingLoad();
    if (itemsToLoad.isEmpty) return;

    if (!mounted) return;
    setState(() {
      _isLoadingCustomPrices = true;
      _pricingItemsInFlight.addAll(
        itemsToLoad.map((item) => item.itemNumber).toList(),
      );
    });

    final loadedItemNumbers = <String>{};
    try {
      final itemNumbers = itemsToLoad.map((item) => item.itemNumber).toList();

      final responses = await Future.wait<Map<String, dynamic>?>([
        _apiMethod.getBulkPricingLookupResponse(
          organizationId,
          itemNumbers,
          clientId: widget.clientId,
        ),
        if (_hasClientScope)
          _apiMethod.getBulkPricingLookupResponse(organizationId, itemNumbers),
      ]);
      final bulkResponse = responses.first;
      final organizationOnlyResponse = _hasClientScope && responses.length > 1
          ? responses[1]
          : null;

      final bulkPricingData = bulkResponse?['data'] is Map
          ? Map<String, dynamic>.from(bulkResponse!['data'] as Map)
          : <String, dynamic>{};
      final organizationOnlyPricingData =
          organizationOnlyResponse?['data'] is Map
          ? Map<String, dynamic>.from(organizationOnlyResponse!['data'] as Map)
          : <String, dynamic>{};
      final metadata = bulkResponse?['metadata'] is Map
          ? Map<String, dynamic>.from(bulkResponse!['metadata'] as Map)
          : <String, dynamic>{};

      if (_fallbackBaseRate == null) {
        final fallbackFromMetadata = _toPositiveDouble(
          metadata['fallbackBaseRate'],
        );
        if (fallbackFromMetadata != null) {
          _fallbackBaseRate = double.parse(
            fallbackFromMetadata.toStringAsFixed(2),
          );
        } else {
          final fallbackFromApi = await _apiMethod.getFallbackBaseRate(
            organizationId,
          );
          if (fallbackFromApi != null && fallbackFromApi > 0) {
            _fallbackBaseRate = double.parse(
              fallbackFromApi.toStringAsFixed(2),
            );
          }
        }
      }

      final updates = <String, Map<String, dynamic>>{};
      for (final item in itemsToLoad) {
        final lookup = bulkPricingData[item.itemNumber];
        final lookupMap = lookup is Map<String, dynamic>
            ? lookup
            : (lookup is Map ? Map<String, dynamic>.from(lookup) : null);
        final orgLookup = organizationOnlyPricingData[item.itemNumber];
        final orgLookupMap = orgLookup is Map<String, dynamic>
            ? orgLookup
            : (orgLookup is Map ? Map<String, dynamic>.from(orgLookup) : null);
        updates[item.itemNumber] = _buildPricingEntry(
          item,
          clientAwareLookup: lookupMap,
          organizationLookup: orgLookupMap,
        );
        loadedItemNumbers.add(item.itemNumber);
      }

      if (mounted) {
        setState(() {
          updates.forEach((itemNumber, newData) {
            _pricingData[itemNumber] = newData;
          });
          _applyFilters();
          if (_fallbackBaseRate != null && _fallbackBaseRate! > 0) {
            _fallbackBaseRate = double.parse(
              _fallbackBaseRate!.toStringAsFixed(2),
            );
          }
        });
      } else {
        if (_fallbackBaseRate != null && _fallbackBaseRate! > 0) {
          _fallbackBaseRate = double.parse(
            _fallbackBaseRate!.toStringAsFixed(2),
          );
        }
      }
    } catch (e) {
      log.warning('Failed to load pricing data: $e');
    } finally {
      final itemNumbers = itemsToLoad.map((item) => item.itemNumber).toList();
      _pricingItemsInFlight.removeAll(itemNumbers);
      _loadedPricingItems.addAll(loadedItemNumbers);

      if (mounted) {
        setState(() {
          _isLoadingCustomPrices = false;
          _applyFilters();
        });
      } else {
        _isLoadingCustomPrices = false;
      }
    }

    final shouldContinue =
        _queueAnotherPricingPass ||
        (widget.highIntensity && _hasPendingPricingItems());
    _queueAnotherPricingPass = false;
    if (shouldContinue) {
      unawaited(_loadPricingData());
    }
  }

  Future<void> _refreshPricingForItem(String itemNumber) async {
    final organizationId = await _resolveOrganizationId();
    if (organizationId == null) return;

    try {
      final item = _allNdisItems.firstWhere(
        (entry) => entry.itemNumber == itemNumber,
        orElse: () => NDISItem(
          itemNumber: itemNumber,
          itemName: '',
          supportCategoryNumber: '',
          supportCategoryName: '',
          registrationGroupNumber: '',
          registrationGroupName: '',
          unit: '',
          type: 'Unknown',
          isQuotable: false,
          regionalPrices: const <PriceRegion, double?>{},
          supportPurposeId: '0',
          generalCategory: 'Unknown',
        ),
      );

      final responses = await Future.wait<Map<String, dynamic>?>([
        _apiMethod.getBulkPricingLookupResponse(organizationId, [
          itemNumber,
        ], clientId: widget.clientId),
        if (_hasClientScope)
          _apiMethod.getBulkPricingLookupResponse(organizationId, [itemNumber]),
      ]);
      final response = responses.first;
      final organizationOnlyResponse = _hasClientScope && responses.length > 1
          ? responses[1]
          : null;

      final data = response?['data'] is Map
          ? Map<String, dynamic>.from(response!['data'] as Map)
          : const <String, dynamic>{};
      final organizationOnlyData = organizationOnlyResponse?['data'] is Map
          ? Map<String, dynamic>.from(organizationOnlyResponse!['data'] as Map)
          : const <String, dynamic>{};
      final lookup = data[itemNumber];
      final lookupMap = lookup is Map<String, dynamic>
          ? lookup
          : (lookup is Map ? Map<String, dynamic>.from(lookup) : null);
      final orgLookup = organizationOnlyData[itemNumber];
      final orgLookupMap = orgLookup is Map<String, dynamic>
          ? orgLookup
          : (orgLookup is Map ? Map<String, dynamic>.from(orgLookup) : null);

      final newData = _buildPricingEntry(
        item,
        clientAwareLookup: lookupMap,
        organizationLookup: orgLookupMap,
      );

      if (!mounted) return;
      setState(() {
        _pricingData[itemNumber] = newData;
        _loadedPricingItems.add(itemNumber);
        _applyFilters();
      });
    } catch (e) {
      log.warning('Failed to refresh pricing for item $itemNumber: $e');
    }
  }

  void _filterNdisItems(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchDebounceDelay, () {
      if (!mounted) return;
      setState(() {
        _searchQuery = query;
        _applyFilters();
      });
      unawaited(_loadPricingData());
    });
  }

  double? _getCappedPrice(NDISItem item, {PriceRegion? region}) {
    return regionalPricingCap(
      item,
      region ??
          pricingRegion(_effectiveCustomPricing(item.itemNumber)?['region']),
      caps: _priceCaps(item),
    );
  }

  double _getCurrentPrice(NDISItem item) {
    final customPricing = _effectiveCustomPricing(item.itemNumber);

    if (customPricing != null) {
      final customPrice =
          customPricing['customPrice'] ??
          customPricing['price'] ??
          customPricing['fixedPrice'];

      if (customPrice is num) {
        return customPrice.toDouble();
      }
    }

    return _toPositiveDouble(_fallbackBaseRate) ?? 50;
  }

  String _getPricingSource(NDISItem item) {
    final customPricing = _effectiveCustomPricing(item.itemNumber);

    if (customPricing != null) {
      final hasCustomPrice =
          customPricing['customPrice'] != null ||
          customPricing['price'] != null ||
          customPricing['fixedPrice'] != null;

      if (hasCustomPrice) {
        final isClientSpecific = customPricing['clientSpecific'] == true;
        return customPricing['source'] as String? ??
            (isClientSpecific
                ? 'Client Custom Price'
                : 'Organization Custom Price');
      }
    }

    return AppLocalizations.of(context)!.pricingBaseRate;
  }

  void _togglePriceOverride(String itemNumber) {
    if (_isSavingCustomPrice[itemNumber] == true) return;
    if (!_loadedPricingItems.contains(itemNumber)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pricingLoadFailed),
        ),
      );
      unawaited(_loadPricingData());
      return;
    }
    setState(() {
      _showPriceOverride[itemNumber] =
          !(_showPriceOverride[itemNumber] ?? false);
      if (_showPriceOverride[itemNumber] == true) {
        _selectedPricingScope[itemNumber] = _getSelectedScope(itemNumber);
        _priceControllers[itemNumber]?.dispose();
        _priceControllers[itemNumber] = TextEditingController(
          text: _draftFor(itemNumber).priceText,
        );
      } else {
        // Dispose controller
        _priceControllers[itemNumber]?.dispose();
        _priceControllers.remove(itemNumber);
        _pricingDrafts.remove(itemNumber);
        _isCustomPriceEnabled[itemNumber] = false;
      }
    });
  }

  void _selectItem(NDISItem item) {
    final l10n = AppLocalizations.of(context)!;
    final editing = _isCustomPriceEnabled[item.itemNumber] == true;
    if (_isSavingCustomPrice[item.itemNumber] == true ||
        _hasUnsavedPricing(item.itemNumber) ||
        (editing &&
            !_draftFor(item.itemNumber).validFor(item, _priceCaps(item)))) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.pricingSaveDraftFirst)));
      return;
    }
    if (!_loadedPricingItems.contains(item.itemNumber)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.pricingLoadFailed)));
      unawaited(_loadPricingData());
      return;
    }
    final saved = _effectiveCustomPricing(item.itemNumber);
    final result = EnhancedNdisItemSelectionResult(
      ndisItem: item,
      customPrice: _getCurrentPrice(item),
      pricingType: saved != null
          ? 'custom'
          : widget.highIntensity
          ? 'high_intensity'
          : 'standard',
      isCustomPriceSet: saved != null,
      customPricing: saved == null
          ? null
          : {
              ...saved,
              'price': _getCurrentPrice(item),
              'pricingType': 'fixed',
              'isCustom': true,
            },
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Select NDIS Item',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  onChanged: _filterNdisItems,
                  decoration: BauhausDesign.inputDecorationFor(context)
                      .copyWith(
                        labelText: 'Search by Item Number or Description',
                        prefixIcon: const Icon(Icons.search),
                      ),
                ),
                const SizedBox(height: BauhausDesign.space2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Show legacy catalogue items',
                        style: TerminalTheme.textTheme(context).labelSmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    // Bauhaus switch: zero radius, 2px borders, hard shadow,
                    // themed track/thumb — unlike Material's rounded `Switch`.
                    BauhausSwitch(
                      value: _showLegacyItems,
                      onChanged: (value) {
                        setState(() {
                          _showLegacyItems = value;
                          _applyFilters();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space2),
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space4),
                  decoration: BoxDecoration(
                    color: TerminalTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                    border: Border.all(
                      color: TerminalTheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: TerminalTheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: BauhausDesign.space3),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)!.pricingCapsNotice,
                          style: TerminalTheme.textTheme(context).labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                      if (_isLoadingCustomPrices) ...[
                        const SizedBox(width: BauhausDesign.space3),
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              TerminalTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: BauhausDesign.space2),
                        Text(
                          'Loading...',
                          style: TerminalTheme.textTheme(
                            context,
                          ).labelSmall?.copyWith(color: TerminalTheme.primary),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          _isLoading
              ? const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              : Expanded(
                  child: _filteredNdisItems.isEmpty && _searchQuery.isNotEmpty
                      ? Center(
                          child: Text(
                            AppLocalizations.of(context)!.noMatchingNdisItems,
                          ),
                        )
                      : ListView.builder(
                          controller: _listScrollController,
                          cacheExtent: 1200,
                          itemCount: _filteredNdisItems.length,
                          itemBuilder: (context, index) {
                            final item = _filteredNdisItems[index];
                            return _buildNdisItemCard(item);
                          },
                        ),
                ),
        ],
      ),
    );
  }

  /// Legacy catalogue badge with the item's expiry date.
  Widget _buildLegacyBadge(NDISItem item) {
    final end = item.endDate;
    final expired =
        end != null &&
        end.year < 9999 &&
        DateTime.now().isAfter(end.add(const Duration(days: 1)));
    final dateText = end == null || end.year >= 9999
        ? 'NO EXPIRY SET'
        : '${end.day.toString().padLeft(2, '0')}/'
              '${end.month.toString().padLeft(2, '0')}/${end.year}';
    return Semantics(
      label: expired
          ? 'Legacy item, expired $dateText'
          : 'Legacy item, expires $dateText',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausDesign.space2,
          vertical: BauhausDesign.space1,
        ),
        decoration: BoxDecoration(
          color: expired ? TerminalTheme.error : TerminalTheme.warning,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
        ),
        child: Text(
          expired ? 'LEGACY — EXPIRED $dateText' : 'LEGACY — EXPIRES $dateText',
          style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
            color: expired
                ? Theme.of(context).colorScheme.surface
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: 10,
          ),
        ),
      ),
    );
  }

  Widget _buildNdisItemCard(NDISItem item) {
    final currentPrice = _getCurrentPrice(item);
    final cappedPrice = _getCappedPrice(item);
    final exceedsCap = cappedPrice != null && currentPrice != cappedPrice;
    final pricingSource = _getPricingSource(item);
    final showOverride = _showPriceOverride[item.itemNumber] ?? false;

    return BauhausCard(
      margin: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space4,
        vertical: BauhausDesign.space2,
      ),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _selectItem(item),
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
              child: Padding(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.itemName,
                            style: TerminalTheme.textTheme(
                              context,
                            ).bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: BauhausDesign.space1),
                          Text(
                            item.itemNumber,
                            style: TerminalTheme.textTheme(context)
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          if (item.isLegacy) ...[
                            const SizedBox(height: BauhausDesign.space1),
                            _buildLegacyBadge(item),
                          ],
                          const SizedBox(height: BauhausDesign.space2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BauhausDesign.space2,
                                  vertical: BauhausDesign.space1,
                                ),
                                decoration: BoxDecoration(
                                  color: exceedsCap
                                      ? TerminalTheme.warning.withValues(
                                          alpha: 0.1,
                                        )
                                      : TerminalTheme.success.withValues(
                                          alpha: 0.1,
                                        ),
                                  borderRadius: BorderRadius.circular(
                                    BauhausDesign.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  '\$${currentPrice.toStringAsFixed(2)}/hr',
                                  style: TerminalTheme.textTheme(context)
                                      .labelSmall
                                      ?.copyWith(
                                        color: exceedsCap
                                            ? TerminalTheme.warning
                                            : TerminalTheme.success,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              const SizedBox(width: BauhausDesign.space2),
                              Text(
                                pricingSource,
                                style: TerminalTheme.textTheme(context)
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      fontSize: 10,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: BauhausDesign.space1),
                          Text(
                            _formatRegionalCaps(item),
                            style: TerminalTheme.textTheme(context)
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontSize: 10,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        IconButton(
                          icon: Icon(
                            showOverride
                                ? Icons.expand_less
                                : Icons.attach_money,
                            color: showOverride
                                ? TerminalTheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () =>
                              _togglePriceOverride(item.itemNumber),
                          tooltip: 'Set custom price',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space4),
                        IconButton(
                          icon: Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () => _selectItem(item),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showOverride) _buildPriceOverrideSection(item),
        ],
      ),
    );
  }

  Widget _buildPriceOverrideSection(NDISItem item) {
    final draft = _draftFor(item.itemNumber);
    final cappedPrice = _getCappedPrice(item, region: draft.region);
    final currentPrice = _getCurrentPrice(item);
    final controller = _priceControllers[item.itemNumber];
    final isCustomEnabled = _isCustomPriceEnabled[item.itemNumber] ?? false;
    final bool isSaving = _isSavingCustomPrice[item.itemNumber] ?? false;
    final hasClientScope = _hasClientScope;
    final isClientScopeSelected = _isClientScopeSelected(item.itemNumber);
    final scopeLabel = isClientScopeSelected ? 'CLIENT-SPECIFIC' : 'ORG-WIDE';
    final scopeColor = isClientScopeSelected
        ? TerminalTheme.secondary
        : TerminalTheme.warning;
    final scopeTextColor = isClientScopeSelected
        ? Theme.of(context).colorScheme.surface
        : Theme.of(context).colorScheme.onSurface;
    // Enabled state uses the primary yellow with a luminance-picked glyph so
    // the active row reads clearly in both themes. `onSurface` inverted to a
    // near-white block in dark mode, and `surface` text then vanished on the
    // light-theme plane.
    final toggleBackground = isCustomEnabled
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.surface;
    final toggleTextColor = isCustomEnabled
        ? BauhausDesign.readableOnColor(Theme.of(context).colorScheme.primary)
        : Theme.of(context).colorScheme.onSurface;
    final toggleIconColor = isCustomEnabled
        ? BauhausDesign.readableOnColor(Theme.of(context).colorScheme.primary)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final orgSavedPrice = _getSavedCustomPriceForScope(
      item.itemNumber,
      scope: _scopeOrganization,
    );
    final clientSavedPrice = _getSavedCustomPriceForScope(
      item.itemNumber,
      scope: _scopeClient,
    );

    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space2,
                  vertical: BauhausDesign.space1,
                ),
                decoration: BoxDecoration(
                  color: scopeColor,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 2,
                  ),
                ),
                child: Text(
                  scopeLabel,
                  style: TerminalTheme.neoMonoStyle(
                    context,
                    fontSize: 11,
                    color: scopeTextColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: Text(
                  'CUSTOM PRICE OVERRIDE',
                  style: TerminalTheme.neoMonoStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(BauhausDesign.space2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CAP RATE',
                        style: TerminalTheme.neoMonoStyle(
                          context,
                          fontSize: 10,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        cappedPrice == null
                            ? AppLocalizations.of(context)!.naLabel
                            : '\$${cappedPrice.toStringAsFixed(2)}/hr',
                        style: TerminalTheme.textTheme(context).labelLarge
                            ?.copyWith(
                              color: TerminalTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(BauhausDesign.space2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CURRENT',
                        style: TerminalTheme.neoMonoStyle(
                          context,
                          fontSize: 10,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        '\$${currentPrice.toStringAsFixed(2)}/hr',
                        style: TerminalTheme.textTheme(context).labelLarge
                            ?.copyWith(
                              color: TerminalTheme.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (hasClientScope) ...[
            const SizedBox(height: BauhausDesign.space3),
            Row(
              children: [
                Expanded(
                  child: _buildScopeButton(
                    label: 'ORG PRICE',
                    scope: _scopeOrganization,
                    selectedScope: _getSelectedScope(item.itemNumber),
                    onTap: () => _setSelectedScope(
                      item.itemNumber,
                      _scopeOrganization,
                      item: item,
                    ),
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Expanded(
                  child: _buildScopeButton(
                    label: 'CLIENT PRICE',
                    scope: _scopeClient,
                    selectedScope: _getSelectedScope(item.itemNumber),
                    onTap: () => _setSelectedScope(
                      item.itemNumber,
                      _scopeClient,
                      item: item,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: BauhausDesign.space2),
            Row(
              children: [
                Expanded(
                  child: _buildSavedPriceTile(
                    label: 'ORG SAVED',
                    price: orgSavedPrice,
                    accent: TerminalTheme.warning,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Expanded(
                  child: _buildSavedPriceTile(
                    label: 'CLIENT SAVED',
                    price: clientSavedPrice,
                    accent: TerminalTheme.secondary,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: BauhausDesign.space3),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isSaving
                  ? null
                  : () {
                      setState(() {
                        final nextValue = !isCustomEnabled;
                        _isCustomPriceEnabled[item.itemNumber] = nextValue;
                        if (!nextValue) {
                          _pricingDrafts[item.itemNumber]?.clear();
                          controller?.text = draft.priceText;
                        }
                      });
                    },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: BoxDecoration(
                  color: toggleBackground,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isCustomEnabled
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: toggleIconColor,
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: Text(
                        'Enable custom price for this support item',
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              color: toggleTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isCustomEnabled) ...[
            const SizedBox(height: BauhausDesign.space3),
            _buildRegionPicker(item),
            const SizedBox(height: BauhausDesign.space3),
            TextFormField(
              controller: controller,
              enabled: !isSaving,
              onChanged: (value) => setState(() => draft.priceText = value),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: BauhausDesign.inputDecorationFor(context).copyWith(
                labelText: 'Custom Price (\$/hour)',
                errorText: cappedPrice == null
                    ? AppLocalizations.of(context)!.pricingCapUnavailable
                    : !draft.validFor(item, _priceCaps(item))
                    ? AppLocalizations.of(context)!.priceExceedsCap
                    : null,
                helperText: isClientScopeSelected
                    ? 'This will override pricing only for this client.'
                    : 'This will apply across the organization.',
                prefixIcon: const Icon(Icons.attach_money),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                labelStyle: TerminalTheme.textTheme(context).bodyMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                floatingLabelStyle: TerminalTheme.textTheme(context)
                    .bodyMedium
                    ?.copyWith(
                      color: TerminalTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                hintStyle: TerminalTheme.textTheme(context).bodyMedium
                    ?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.96),
                    ),
                helperStyle: TerminalTheme.textTheme(context).labelMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                prefixIconColor: Theme.of(context).colorScheme.onSurface,
              ),
              style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: BauhausDesign.space2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BauhausDesign.space2),
              decoration: BoxDecoration(
                color: TerminalTheme.warning.withValues(alpha: 0.12),
                border: Border.all(color: TerminalTheme.warning, width: 2),
              ),
              child: Text(
                isClientScopeSelected
                    ? 'Saved as CLIENT-SPECIFIC pricing for this organization.'
                    : 'Saved as ORGANIZATION-WIDE pricing.',
                style: TerminalTheme.textTheme(context).labelMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(height: BauhausDesign.space3),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving || !draft.validFor(item, _priceCaps(item))
                    ? null
                    : () async {
                        final price = _toPositiveDouble(controller?.text);
                        if (price == null || price <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(
                                  context,
                                )!.pleaseEnterValidPrice,
                              ),
                            ),
                          );
                          return;
                        }

                        if (cappedPrice == null || price > cappedPrice) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Price cannot exceed the max capped price',
                              ),
                            ),
                          );
                          return;
                        }
                        final savingScope = _getSelectedScope(item.itemNumber);
                        final selectedRegion = draft.region;

                        setState(() {
                          _isSavingCustomPrice[item.itemNumber] = true;
                        });

                        try {
                          await _sharedPrefs.init();
                          final userEmail = _sharedPrefs.getString('userEmail');
                          final orgId = await _resolveOrganizationId();

                          if (orgId == null ||
                              orgId.trim().isEmpty ||
                              userEmail == null ||
                              userEmail.trim().isEmpty) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Missing organization ID or user email',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          final targetClient = isClientScopeSelected
                              ? widget.clientId!.trim()
                              : null;
                          final lookup = await _apiMethod.getPricingLookup(
                            orgId,
                            item.itemNumber,
                            clientId: targetClient,
                          );
                          if (lookup == null) {
                            throw StateError('Pricing lookup unavailable');
                          }
                          final existing = scopedPricing(
                            lookup,
                            clientId: targetClient,
                          );
                          final pricingId = existing?['_id']?.toString();
                          final region = draft.regionTouched || existing == null
                              ? selectedRegion.name
                              : existing['region']?.toString();
                          final Map<String, dynamic> result;
                          if (pricingId != null && pricingId.isNotEmpty) {
                            result = await _apiMethod.updateCustomPricing(
                              pricingId: pricingId,
                              price: price,
                              userEmail: userEmail.trim(),
                              supportItemName: item.itemName,
                              clientSpecific: isClientScopeSelected,
                              clientId: targetClient,
                              region: region,
                            );
                          } else if (isClientScopeSelected && hasClientScope) {
                            result = await _apiMethod.saveClientCustomPricing(
                              orgId,
                              widget.clientId!.trim(),
                              item.itemNumber,
                              price,
                              'fixed',
                              userEmail.trim(),
                              supportItemName: item.itemName,
                              region: region,
                            );
                          } else {
                            result = await _apiMethod.saveAsCustomPricing(
                              orgId,
                              item.itemNumber,
                              price,
                              'fixed',
                              userEmail.trim(),
                              supportItemName: item.itemName,
                              region: region,
                            );
                          }

                          if (result['success'] == true) {
                            final confirmed = scopedPricing(
                              await _apiMethod.getPricingLookup(
                                orgId,
                                item.itemNumber,
                                clientId: targetClient,
                              ),
                              clientId: targetClient,
                            );
                            if (confirmed == null ||
                                confirmed['_id'] == null ||
                                confirmed['region'] != region ||
                                (_toPositiveDouble(confirmed['price'])! - price)
                                        .abs() >
                                    0.001) {
                              throw StateError(
                                'Pricing persistence confirmation failed',
                              );
                            }
                            if (mounted) {
                              setState(() {
                                final customPricingData = {
                                  'price': price,
                                  'customPrice': price,
                                  'fixedPrice': price,
                                  'clientSpecific': isClientScopeSelected,
                                  'clientId': isClientScopeSelected
                                      ? widget.clientId?.trim()
                                      : null,
                                  'source': isClientScopeSelected
                                      ? 'Client Custom Price'
                                      : 'Organization Custom Price',
                                  'updatedAt': DateTime.now().toIso8601String(),
                                  'region': ?region,
                                };
                                final existingEntry =
                                    _pricingData[item.itemNumber] ??
                                    <String, dynamic>{};
                                final existingClientCustom =
                                    existingEntry['clientCustomPricing']
                                        as Map<String, dynamic>?;
                                final existingOrgCustom =
                                    existingEntry['orgCustomPricing']
                                        as Map<String, dynamic>?;
                                final updatedClientCustom =
                                    isClientScopeSelected
                                    ? customPricingData
                                    : existingClientCustom;
                                final updatedOrgCustom = isClientScopeSelected
                                    ? existingOrgCustom
                                    : customPricingData;
                                final scopedCustom =
                                    _resolveScopedCustomPricingForItem(
                                      item.itemNumber,
                                      clientCustomPricing: updatedClientCustom,
                                      orgCustomPricing: updatedOrgCustom,
                                      fallbackCustomPricing: customPricingData,
                                    );

                                _pricingData[item.itemNumber] = {
                                  ...existingEntry,
                                  'clientCustomPricing': updatedClientCustom,
                                  'orgCustomPricing': updatedOrgCustom,
                                  'customPricing': scopedCustom,
                                };
                                _showPriceOverride[item.itemNumber] = false;
                                _isCustomPriceEnabled[item.itemNumber] = true;
                                _pricingDrafts[item.itemNumber]?.clear();
                              });
                            }

                            await _refreshPricingForItem(item.itemNumber);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isClientScopeSelected
                                        ? 'Client-specific custom price saved'
                                        : 'Organization custom price saved',
                                  ),
                                ),
                              );
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to save custom price: ${result['message']}',
                                  ),
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error saving custom price: $e'),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() {
                              _isSavingCustomPrice[item.itemNumber] = false;
                            });
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: TerminalTheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    vertical: BauhausDesign.space3,
                  ),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                ),
                child: isSaving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Theme.of(context).colorScheme.onPrimary,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        isClientScopeSelected
                            ? 'SAVE CLIENT PRICE'
                            : 'SAVE ORG PRICE',
                        style: TerminalTheme.neoMonoStyle(context).copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScopeButton({
    required String label,
    required String scope,
    required String selectedScope,
    required VoidCallback onTap,
  }) {
    final isSelected = scope == selectedScope;
    final selectedColor = scope == _scopeClient
        ? TerminalTheme.secondary
        : TerminalTheme.warning;
    final backgroundColor = isSelected
        ? selectedColor
        : Theme.of(context).colorScheme.surface;
    final textColor = isSelected
        ? (scope == _scopeClient
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).colorScheme.onSurface)
        : Theme.of(context).colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(
              color: Theme.of(context).colorScheme.onSurface,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: TerminalTheme.neoMonoStyle(context).copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSavedPriceTile({
    required String label,
    required double? price,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space2,
        vertical: BauhausDesign.space2,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        border: Border.all(color: accent, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TerminalTheme.neoMonoStyle(
              context,
              fontSize: 10,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            price != null ? '\$${price.toStringAsFixed(2)}/hr' : 'Not set',
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionPicker(NDISItem item) {
    final draft = _draftFor(item.itemNumber);
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<PriceRegion>(
      key: ValueKey(
        '${item.itemNumber}:${_getSelectedScope(item.itemNumber)}:${draft.region.name}',
      ),
      initialValue: draft.region,
      isExpanded: true,
      // The menu overlay and the selected/child text both need explicit themed
      // colours, otherwise the popup renders on a light plane with light text.
      dropdownColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      style: TerminalTheme.textTheme(
        context,
      ).bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurface),
      iconEnabledColor: Theme.of(context).colorScheme.onSurface,
      decoration: BauhausDesign.inputDecorationFor(
        context,
      ).copyWith(labelText: l10n.pricingRegionLabel),
      items: [
        for (final region in pricingRegions)
          DropdownMenuItem(
            value: region,
            child: Text(
              pricingRegionLabel(l10n, region),
              style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
      ],
      onChanged: _isSavingCustomPrice[item.itemNumber] == true
          ? null
          : (value) {
              if (value == null) return;
              setState(() {
                draft.region = value;
                draft.regionTouched = true;
              });
            },
    );
  }
}
