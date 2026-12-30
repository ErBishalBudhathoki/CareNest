import 'dart:async';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/models/ndis_matcher.dart';
import 'package:carenest/app/features/pricing/viewmodels/scoped_pricing_editor.dart';
import 'package:carenest/app/features/pricing/widgets/regional_price_editor.dart';
import 'package:carenest/app/shared/utils/logging.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  static const List<String> _categoryTabs = <String>[
    'ALL',
    'CORE',
    'CAPACITY',
    'CAPITAL',
    'SIL',
  ];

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
  bool _isLoadingCustomPrices = false;
  bool _queueAnotherPricingPass = false;
  String _searchQuery = '';
  String _selectedCategory = 'ALL';
  bool _showLegacyItems = false;
  String? _resolvedOrganizationId;
  double? _fallbackBaseRate;
  Timer? _searchDebounce;

  // Price override controls
  final Map<String, TextEditingController> _priceControllers = {};
  final Map<String, bool> _showPriceOverride = {};
  final Map<String, bool> _isCustomPriceEnabled = {};
  final Map<String, String> _selectedPricingScope = {};
  final Map<String, bool> _isSavingCustomPrice = {};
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

  bool _isSilItem(NDISItem item) {
    final hay =
        '${item.itemName} ${item.supportCategoryName} ${item.registrationGroupName}'
            .toLowerCase();
    return hay.contains('sil') ||
        hay.contains('supported independent living') ||
        hay.contains('sleepover') ||
        (item.irregularSILSupports?.trim().toLowerCase() == 'yes');
  }

  String _categoryTagFor(NDISItem item) {
    if (_isSilItem(item)) return 'SIL';
    final gen = item.generalCategory.toLowerCase();
    if (gen.contains('capacity')) return 'CAPACITY';
    if (gen.contains('capital')) return 'CAPITAL';
    return 'CORE';
  }

  bool _matchesCategory(NDISItem item) {
    if (_selectedCategory == 'ALL') return true;
    return _categoryTagFor(item) == _selectedCategory;
  }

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

    final legacyFiltered = _showLegacyItems
        ? searchFiltered
        : searchFiltered.where((item) => !item.isLegacy).toList();

    final categoryFiltered = legacyFiltered.where(_matchesCategory).toList();

    if (widget.highIntensity) {
      _filteredNdisItems = categoryFiltered
          .where(isHighIntensityPricingItem)
          .toList();
      return;
    }

    _filteredNdisItems = categoryFiltered;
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

  int _countActiveOverrides() {
    var count = 0;
    for (final entry in _pricingData.values) {
      if (entry['clientCustomPricing'] != null ||
          entry['orgCustomPricing'] != null) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final overrideCount = _countActiveOverrides();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'SELECT NDIS ITEM',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'PRICE GUIDE 2026',
                  style: t.mono(
                    size: 10,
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
          Container(
            color: t.panel,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search field (TextField — keeps single TextFormField inside override panel)
                TextField(
                  onChanged: _filterNdisItems,
                  style: t.mono(size: 12, weight: FontWeight.w600),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: t.bg,
                    hintText: 'SEARCH ITEM CODE OR DESCRIPTION...',
                    hintStyle: t.mono(
                      size: 11,
                      weight: FontWeight.w600,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                    prefixIcon: Icon(Icons.search, color: t.muted, size: 20),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.lime, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category filter chips + item count
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < _categoryTabs.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              _buildCategoryChip(_categoryTabs[i], t),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_filteredNdisItems.length} ITEMS',
                      style: t
                          .mono(
                            size: 10,
                            weight: FontWeight.w800,
                            color: t.muted,
                            letterSpacing: 0.6,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Price override active & caps notice banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.primaryContainer,
                    border: Border.all(
                      color: overrideCount > 0 ? t.orange : t.lime,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            color: t.orange,
                            child: Text(
                              '\$',
                              style: t.mono(
                                size: 13,
                                weight: FontWeight.w800,
                                color: terminalInkOn(t.orange),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              overrideCount > 0
                                  ? 'PRICE OVERRIDE ACTIVE ($overrideCount)'
                                  : 'PRICE OVERRIDE READY',
                              style: t.display(
                                size: 13,
                                weight: FontWeight.w800,
                                color: t.onPrimaryContainer,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          if (_isLoadingCustomPrices) ...[
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  t.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'SYNC',
                              style: t.mono(
                                size: 9,
                                weight: FontWeight.w800,
                                color: t.onPrimaryContainer,
                              ),
                            ),
                          ] else
                            Text(
                              _hasClientScope ? 'CLIENT + ORG' : 'ORG SCOPE',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.onPrimaryContainer,
                                letterSpacing: 0.6,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.pricingCapsNotice,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: t.onPrimaryContainer.withValues(alpha: 0.88),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Legacy toggle row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'SHOW LEGACY CATALOGUE ITEMS',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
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
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 2, thickness: 2),
          _isLoading
              ? Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: t.lime),
                  ),
                )
              : Expanded(
                  child: _filteredNdisItems.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: TerminalPanel(
                              borderColor: t.line,
                              stripeColor: t.orange,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    color: t.orange,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    l10n.noMatchingNdisItems.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: t.mono(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: t.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _listScrollController,
                          cacheExtent: 1200,
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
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

  Widget _buildCategoryChip(String label, TerminalThemeContext t) {
    final selected = _selectedCategory == label;
    final bg = selected ? t.lime : t.card;
    final fg = selected ? t.onPrimary : t.muted;
    final border = selected ? t.lime : t.line;
    return InkWell(
      onTap: () {
        if (_selectedCategory == label) return;
        setState(() {
          _selectedCategory = label;
          _applyFilters();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border, width: 1.5),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 10,
            weight: FontWeight.w800,
            color: fg,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }

  Widget _buildLegacyBadge(NDISItem item) {
    final t = TerminalTheme.forContext(context);
    final end = item.endDate;
    final expired =
        end != null &&
        end.year < 9999 &&
        DateTime.now().isAfter(end.add(const Duration(days: 1)));
    final dateText = end == null || end.year >= 9999
        ? 'NO EXPIRY SET'
        : '${end.day.toString().padLeft(2, '0')}/'
              '${end.month.toString().padLeft(2, '0')}/${end.year}';
    final badgeColor = expired ? t.error : t.orange;
    return Semantics(
      label: expired
          ? 'Legacy item, expired $dateText'
          : 'Legacy item, expires $dateText',
      child: TerminalStatusChip(
        label: expired
            ? 'LEGACY — EXPIRED $dateText'
            : 'LEGACY — EXPIRES $dateText',
        color: badgeColor,
        filled: true,
        fontSize: 9,
      ),
    );
  }

  Widget _buildNdisItemCard(NDISItem item) {
    final t = TerminalTheme.forContext(context);
    final currentPrice = _getCurrentPrice(item);
    final cappedPrice = _getCappedPrice(item);
    final exceedsCap = cappedPrice != null && currentPrice != cappedPrice;
    final pricingSource = _getPricingSource(item);
    final showOverride = _showPriceOverride[item.itemNumber] ?? false;

    final entry = _pricingData[item.itemNumber];
    final hasClientOverride = entry?['clientCustomPricing'] != null;
    final hasOrgOverride = entry?['orgCustomPricing'] != null;
    final categoryTag = _categoryTagFor(item);

    final String rightBadgeLabel;
    final Color rightBadgeColor;
    if (hasClientOverride) {
      rightBadgeLabel = 'CLIENT OVERRIDE';
      rightBadgeColor = t.orange;
    } else if (hasOrgOverride) {
      rightBadgeLabel = 'ORG OVERRIDE';
      rightBadgeColor = t.orange;
    } else if (categoryTag == 'SIL') {
      rightBadgeLabel = 'SIL';
      rightBadgeColor = t.muted;
    } else {
      rightBadgeLabel = categoryTag;
      rightBadgeColor = t.cobalt;
    }

    final unitLabel = item.unit.trim().isEmpty ? 'HR' : item.unit.toUpperCase();
    final capDisplay = cappedPrice == null
        ? 'N/A'
        : '\$${cappedPrice.toStringAsFixed(2)} / $unitLabel';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(
          color: showOverride ? t.orange : t.line,
          width: showOverride ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _selectItem(item),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            item.itemNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TerminalStatusChip(
                          label: rightBadgeLabel,
                          color: rightBadgeColor,
                          filled:
                              hasClientOverride ||
                              hasOrgOverride ||
                              categoryTag == 'CORE' ||
                              categoryTag == 'CAPACITY',
                          fontSize: 9.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.itemName,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w700,
                        color: t.text,
                        height: 1.25,
                      ),
                    ),
                    if (item.isLegacy) ...[
                      const SizedBox(height: 6),
                      _buildLegacyBadge(item),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (exceedsCap ? t.orange : t.lime).withValues(
                              alpha: t.isLight ? 0.14 : 0.16,
                            ),
                            border: Border.all(
                              color: exceedsCap ? t.orange : t.lime,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '\$${currentPrice.toStringAsFixed(2)}/hr',
                            style: t
                                .mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: exceedsCap ? t.orange : t.lime,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pricingSource,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w600,
                              color: t.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatRegionalCaps(item),
                      style: t
                          .mono(
                            size: 9.5,
                            weight: FontWeight.w500,
                            color: t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 10),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'CAP: $capDisplay',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t
                                .mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.4,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 36,
                          height: 32,
                          decoration: BoxDecoration(
                            color: showOverride ? t.orange : t.bg,
                            border: Border.all(
                              color: showOverride ? t.orange : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: IconButton(
                            icon: Icon(
                              showOverride
                                  ? Icons.expand_less
                                  : Icons.attach_money,
                              size: 18,
                              color: showOverride
                                  ? terminalInkOn(t.orange)
                                  : t.text,
                            ),
                            onPressed: () =>
                                _togglePriceOverride(item.itemNumber),
                            tooltip: 'Set custom price',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _selectItem(item),
                          child: Container(
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: hasClientOverride ? t.lime : t.bg,
                              border: Border.all(
                                color: hasClientOverride ? t.lime : t.line,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              'SELECT',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: hasClientOverride ? t.onPrimary : t.text,
                                letterSpacing: 0.7,
                              ),
                            ),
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
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final draft = _draftFor(item.itemNumber);
    final cappedPrice = _getCappedPrice(item, region: draft.region);
    final currentPrice = _getCurrentPrice(item);
    final controller = _priceControllers[item.itemNumber];
    final isCustomEnabled = _isCustomPriceEnabled[item.itemNumber] ?? false;
    final bool isSaving = _isSavingCustomPrice[item.itemNumber] ?? false;
    final hasClientScope = _hasClientScope;
    final isClientScopeSelected = _isClientScopeSelected(item.itemNumber);
    final scopeLabel = isClientScopeSelected ? 'CLIENT-SPECIFIC' : 'ORG-WIDE';
    final scopeColor = isClientScopeSelected ? t.cobalt : t.orange;
    final toggleBackground = isCustomEnabled ? t.lime : t.bg;
    final toggleInk = isCustomEnabled ? t.onPrimary : t.text;
    final orgSavedPrice = _getSavedCustomPriceForScope(
      item.itemNumber,
      scope: _scopeOrganization,
    );
    final clientSavedPrice = _getSavedCustomPriceForScope(
      item.itemNumber,
      scope: _scopeClient,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.orange, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: scopeLabel,
                color: scopeColor,
                filled: true,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'CUSTOM PRICE OVERRIDE',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: t.line, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CAP RATE',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        cappedPrice == null
                            ? l10n.naLabel
                            : '\$${cappedPrice.toStringAsFixed(2)}/hr',
                        style: t
                            .mono(
                              size: 13,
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
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: t.line, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CURRENT',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${currentPrice.toStringAsFixed(2)}/hr',
                        style: t
                            .mono(
                              size: 13,
                              weight: FontWeight.w800,
                              color: t.cobalt,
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
              ),
            ],
          ),
          if (hasClientScope) ...[
            const SizedBox(height: 10),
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
                const SizedBox(width: 8),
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
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildSavedPriceTile(
                    label: 'ORG SAVED',
                    price: orgSavedPrice,
                    accent: t.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSavedPriceTile(
                    label: 'CLIENT SAVED',
                    price: clientSavedPrice,
                    accent: t.cobalt,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: toggleBackground,
                  border: Border.all(
                    color: isCustomEnabled ? t.lime : t.line,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isCustomEnabled
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: toggleInk,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Enable custom price for this support item',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: toggleInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isCustomEnabled) ...[
            const SizedBox(height: 10),
            _buildRegionPicker(item),
            const SizedBox(height: 10),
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
              style: t
                  .mono(size: 14, weight: FontWeight.w800, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              decoration: InputDecoration(
                labelText: 'Custom Price (\$/hour)',
                errorText: cappedPrice == null
                    ? l10n.pricingCapUnavailable
                    : !draft.validFor(item, _priceCaps(item))
                    ? l10n.priceExceedsCap
                    : null,
                helperText: isClientScopeSelected
                    ? 'This will override pricing only for this client.'
                    : 'This will apply across the organization.',
                prefixIcon: Icon(Icons.attach_money, color: t.orange),
                filled: true,
                fillColor: t.bg,
                labelStyle: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
                floatingLabelStyle: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.lime,
                ),
                helperStyle: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
                errorStyle: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.error,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.line, width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.line, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.lime, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TerminalNoticeBanner(
              isError: false,
              label: isClientScopeSelected ? 'CLIENT' : 'ORG',
              message: isClientScopeSelected
                  ? 'Saved as CLIENT-SPECIFIC pricing for this organization.'
                  : 'Saved as ORGANIZATION-WIDE pricing.',
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving || !draft.validFor(item, _priceCaps(item))
                    ? null
                    : () => _saveCustomPrice(
                        item: item,
                        draft: draft,
                        controller: controller,
                        cappedPrice: cappedPrice,
                        isClientScopeSelected: isClientScopeSelected,
                        hasClientScope: hasClientScope,
                      ),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: t.lime,
                  foregroundColor: t.onPrimary,
                  disabledBackgroundColor: t.card,
                  disabledForegroundColor: t.muted,
                  shadowColor: Colors.transparent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(
                    color: (isSaving || !draft.validFor(item, _priceCaps(item)))
                        ? t.line
                        : t.lime,
                    width: 1.5,
                  ),
                ),
                child: isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: t.onPrimary,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        isClientScopeSelected
                            ? 'SAVE CLIENT PRICE'
                            : 'SAVE ORG PRICE',
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w800,
                          color:
                              (isSaving ||
                                  !draft.validFor(item, _priceCaps(item)))
                              ? t.muted
                              : t.onPrimary,
                          letterSpacing: 0.9,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _saveCustomPrice({
    required NDISItem item,
    required PricingDraft draft,
    required TextEditingController? controller,
    required double? cappedPrice,
    required bool isClientScopeSelected,
    required bool hasClientScope,
  }) async {
    final price = _toPositiveDouble(controller?.text);
    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseEnterValidPrice),
        ),
      );
      return;
    }

    if (cappedPrice == null || price > cappedPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Price cannot exceed the max capped price'),
        ),
      );
      return;
    }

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
              content: Text('Missing organization ID or user email'),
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
      final existing = scopedPricing(lookup, clientId: targetClient);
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
            (_toPositiveDouble(confirmed['price'])! - price).abs() > 0.001) {
          throw StateError('Pricing persistence confirmation failed');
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
                _pricingData[item.itemNumber] ?? <String, dynamic>{};
            final existingClientCustom =
                existingEntry['clientCustomPricing'] as Map<String, dynamic>?;
            final existingOrgCustom =
                existingEntry['orgCustomPricing'] as Map<String, dynamic>?;
            final updatedClientCustom = isClientScopeSelected
                ? customPricingData
                : existingClientCustom;
            final updatedOrgCustom = isClientScopeSelected
                ? existingOrgCustom
                : customPricingData;
            final scopedCustom = _resolveScopedCustomPricingForItem(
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
          SnackBar(content: Text('Error saving custom price: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSavingCustomPrice[item.itemNumber] = false;
        });
      }
    }
  }

  Widget _buildScopeButton({
    required String label,
    required String scope,
    required String selectedScope,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    final isSelected = scope == selectedScope;
    final selectedColor = scope == _scopeClient ? t.cobalt : t.orange;
    final backgroundColor = isSelected ? selectedColor : t.bg;
    final textColor = isSelected ? terminalInkOn(selectedColor) : t.text;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(
              color: isSelected ? selectedColor : t.line,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 11,
              weight: FontWeight.w800,
              color: textColor,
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
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: t.isLight ? 0.12 : 0.14),
        border: Border.all(color: accent, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            price != null ? '\$${price.toStringAsFixed(2)}/hr' : 'Not set',
            style: t
                .mono(size: 12, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionPicker(NDISItem item) {
    final t = TerminalTheme.forContext(context);
    final draft = _draftFor(item.itemNumber);
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<PriceRegion>(
      key: ValueKey(
        '${item.itemNumber}:${_getSelectedScope(item.itemNumber)}:${draft.region.name}',
      ),
      initialValue: draft.region,
      isExpanded: true,
      dropdownColor: t.card,
      style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
      iconEnabledColor: t.text,
      decoration: InputDecoration(
        labelText: l10n.pricingRegionLabel,
        filled: true,
        fillColor: t.bg,
        labelStyle: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
        floatingLabelStyle: t.mono(
          size: 11,
          weight: FontWeight.w800,
          color: t.lime,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: t.line, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: t.line, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: t.lime, width: 2),
        ),
      ),
      items: [
        for (final region in pricingRegions)
          DropdownMenuItem(
            value: region,
            child: Text(
              pricingRegionLabel(l10n, region),
              style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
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
