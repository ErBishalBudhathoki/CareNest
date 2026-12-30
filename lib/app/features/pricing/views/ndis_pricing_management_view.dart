import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/models/ndis_matcher.dart';
import 'package:carenest/app/features/invoice/presentation/widgets/price_prompt_dialog.dart';
import 'package:carenest/app/features/pricing/viewmodels/scoped_pricing_editor.dart';
import 'package:carenest/app/features/pricing/views/pricing_configuration_view.dart';
import 'package:carenest/app/shared/utils/logging.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// NDIS Pricing Management View — Dark Kinetic Terminal catalogue with
/// National / Remote / Very Remote tabular cap grids and dual client + org
/// custom `$` override controls.
class NdisPricingManagementView extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? adminEmail;
  final String? organizationName;

  /// Optional client ID. When provided, saving custom pricing defaults to this
  /// client while also letting admins toggle to the organisation override level.
  final String? clientId;

  const NdisPricingManagementView({
    super.key,
    this.organizationId,
    this.adminEmail,
    this.organizationName,
    this.clientId,
  });

  @override
  ConsumerState<NdisPricingManagementView> createState() =>
      _NdisPricingManagementViewState();
}

class _NdisPricingManagementViewState
    extends ConsumerState<NdisPricingManagementView> {
  static const List<String> _catalogueCategories = [
    'CORE',
    'CAPACITY',
    'CAPITAL',
    'SIL',
  ];

  late final NDISMatcher _ndisMatcher;
  late final ApiMethod _apiMethod;
  final SharedPreferencesUtils _sharedPrefs = SharedPreferencesUtils();
  final TextEditingController _searchController = TextEditingController();

  List<NDISItem> _allNdisItems = [];
  List<NDISItem> _filteredNdisItems = [];
  final Map<String, Map<String, dynamic>> _pricingData = {};
  bool _isLoading = true;
  String _searchQuery = '';
  String _userState = 'NSW';
  String? _organizationState;
  double? _fallbackBaseRate;

  String?
  _selectedCategory; // null = All categories, else CORE/CAPACITY/CAPITAL/SIL
  String _selectedFilter =
      'All'; // All, Custom Pricing, Standard Pricing, High Intensity
  String _selectedStateFilter = 'All'; // All, National, Remote, Very Remote

  String? get _clientId {
    final id = widget.clientId?.trim();
    return id == null || id.isEmpty ? null : id;
  }

  // Price override controls (supports both client & organisation override scopes)
  final Map<String, TextEditingController> _priceControllers = {};
  final Map<String, bool> _showPriceOverride = {};
  final Map<String, bool> _isCustomPriceEnabled = {};
  final Map<String, bool> _isSavingPrice = {};
  final Map<String, bool> _overrideClientScope = {};
  final Map<String, PriceRegion?> _selectedRegion = {};

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _ndisMatcher = NDISMatcher(apiMethod: _apiMethod);
    _initializeUserState();
    _loadOrganizationState();
    _loadNdisItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _initializeUserState() async {
    await _sharedPrefs.init();
    final state = _sharedPrefs.getString('userState') ?? 'NSW';
    final normalized = _normalizeStateCode(state) ?? 'NSW';
    if (!mounted) return;
    setState(() {
      _userState = normalized;
    });
  }

  String? _normalizeStateCode(String? rawState) {
    if (rawState == null) return null;
    final normalized = rawState.trim().toUpperCase();
    if (normalized.isEmpty || normalized == 'ALL') return null;

    const aliases = <String, String>{
      'AU-NSW': 'NSW',
      'AU-VIC': 'VIC',
      'AU-QLD': 'QLD',
      'AU-WA': 'WA',
      'AU-SA': 'SA',
      'AU-TAS': 'TAS',
      'AU-ACT': 'ACT',
      'AU-NT': 'NT',
      'NEW SOUTH WALES': 'NSW',
      'VICTORIA': 'VIC',
      'QUEENSLAND': 'QLD',
      'WESTERN AUSTRALIA': 'WA',
      'SOUTH AUSTRALIA': 'SA',
      'TASMANIA': 'TAS',
      'AUSTRALIAN CAPITAL TERRITORY': 'ACT',
      'NORTHERN TERRITORY': 'NT',
    };

    final resolved = aliases[normalized] ?? normalized;
    const supportedStates = {
      'ACT',
      'NSW',
      'NT',
      'QLD',
      'SA',
      'TAS',
      'VIC',
      'WA',
    };
    return supportedStates.contains(resolved) ? resolved : null;
  }

  String _getTargetPricingState() {
    return _normalizeStateCode(
          _selectedStateFilter != 'All' ? _selectedStateFilter : null,
        ) ??
        _normalizeStateCode(_organizationState) ??
        _normalizeStateCode(_userState) ??
        'NSW';
  }

  String? _extractOrganizationState(Map<String, dynamic>? response) {
    if (response == null || response.isEmpty) return null;

    final candidateMaps = <Map<String, dynamic>>[];

    void addCandidate(dynamic value) {
      if (value is Map<String, dynamic>) {
        candidateMaps.add(value);
      } else if (value is Map) {
        candidateMaps.add(Map<String, dynamic>.from(value));
      }
    }

    addCandidate(response);
    addCandidate(response['data']);
    addCandidate(response['organization']);

    final dataMap = response['data'];
    if (dataMap is Map) {
      addCandidate(dataMap['organization']);
    }

    for (final candidate in candidateMaps) {
      final address = candidate['address'];
      if (address is Map) {
        final addressState = _normalizeStateCode(address['state']?.toString());
        if (addressState != null) return addressState;
      }

      final directState = _normalizeStateCode(candidate['state']?.toString());
      if (directState != null) return directState;

      final businessState = _normalizeStateCode(
        candidate['businessState']?.toString(),
      );
      if (businessState != null) return businessState;
    }

    return null;
  }

  Future<void> _loadOrganizationState() async {
    final organizationId = widget.organizationId;
    if (organizationId == null || organizationId.trim().isEmpty) return;

    try {
      final response = await _apiMethod.getOrganizationDetails(organizationId);
      final resolvedState = _extractOrganizationState(response);
      if (!mounted || resolvedState == null) return;

      if (_organizationState != resolvedState) {
        setState(() {
          _organizationState = resolvedState;
        });
        if (_allNdisItems.isNotEmpty) {
          _applyFilters();
        }
      }
    } catch (e) {
      log.warning('Failed to resolve organization state for pricing: $e');
    }
  }

  Future<void> _loadNdisItems() async {
    try {
      setState(() {
        _isLoading = true;
      });

      await _ndisMatcher.loadItems();
      if (!mounted) return;
      setState(() {
        _allNdisItems = _ndisMatcher.items;
        _filteredNdisItems = _allNdisItems;
      });

      await _loadPricingData();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, s) {
      log.severe(
        "Failed to load NDIS items in NdisPricingManagementView",
        e,
        s,
      );
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showSnackBar(
          AppLocalizations.of(context)!.failedToLoadNdisItems,
          isError: true,
        );
      }
    }
  }

  Future<void> _loadPricingData() async {
    if (widget.organizationId == null) return;

    try {
      final fallbackRate = await _apiMethod.getFallbackBaseRate(
        widget.organizationId!,
      );
      if (mounted) {
        setState(() {
          _fallbackBaseRate = (fallbackRate != null && fallbackRate > 0)
              ? fallbackRate
              : null;
        });
      }

      final allItemNumbers = _allNdisItems
          .map((item) => item.itemNumber)
          .toList();
      log.info("Loading pricing data for ${allItemNumbers.length} items");

      final bulkPricingData = await _apiMethod.getBulkPricingLookup(
        widget.organizationId!,
        allItemNumbers,
        clientId: _clientId,
      );

      log.info(
        "Bulk pricing data received: ${bulkPricingData?.keys.length ?? 0} items with custom pricing",
      );

      if (bulkPricingData != null && bulkPricingData.isNotEmpty && mounted) {
        setState(() {
          for (final itemNumber in bulkPricingData.keys) {
            final customPricingData = bulkPricingData[itemNumber];
            if (customPricingData != null) {
              _pricingData[itemNumber] = {
                'customPricing': customPricingData,
                'supportItem': null,
              };
            }
          }
        });
      } else {
        log.info(
          "No custom pricing data found for organization ${widget.organizationId}",
        );
      }

      for (final item in _allNdisItems.take(50)) {
        if (!mounted) break;

        final supportItemDetails = await _apiMethod.getSupportItemDetails(
          item.itemNumber,
        );

        if (mounted) {
          setState(() {
            _pricingData[item.itemNumber] = {
              ...(_pricingData[item.itemNumber] ?? {}),
              'supportItem': supportItemDetails,
            };
          });
        }
      }
    } catch (e) {
      log.warning("Failed to load pricing data: $e");
    }
  }

  double? _toPositiveDouble(dynamic value) {
    if (value is num && value > 0) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(
        value.replaceAll(RegExp(r'[^0-9.\-]'), ''),
      );
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  bool _hasItemLevelCustomPricing(Map<String, dynamic>? pricingData) {
    final lookup = pricingData?['customPricing'];
    return (_scopedOverride(lookup) ?? _scopedOverrideOrOrg(lookup)) != null;
  }

  bool _isClientSpecificOverride(Map<String, dynamic>? pricingData) {
    final lookup = pricingData?['customPricing'];
    final client = _scopedOverride(lookup);
    return client != null && client['clientSpecific'] == true;
  }

  Map<String, dynamic>? _scopedOverride(dynamic lookup, {String? clientId}) {
    if (lookup is! Map) return null;
    final targetClient = clientId ?? _clientId;
    final value = Map<String, dynamic>.from(lookup);
    final savedClient = value['clientId']?.toString();
    if (savedClient != null && savedClient.isNotEmpty) {
      if (savedClient != targetClient) return null;
      value['clientSpecific'] = true;
    }
    if (value['organizationId'] != null &&
        value['organizationId'].toString() != widget.organizationId) {
      return null;
    }
    return scopedPricing(value, clientId: targetClient);
  }

  /// Org-scope view of a saved record for display fallback (invoice charges
  /// client record first, then the org record). Never used for saves.
  Map<String, dynamic>? _scopedOverrideOrOrg(dynamic lookup) {
    if (lookup is! Map) return null;
    final value = Map<String, dynamic>.from(lookup);
    if (value['organizationId'] != null &&
        value['organizationId'].toString() != widget.organizationId) {
      return null;
    }
    return scopedPricing(value, clientId: null);
  }

  double? _extractResolvedPrice(Map<String, dynamic>? pricing) {
    if (pricing == null) return null;
    final candidates = [
      pricing['customPrice'],
      pricing['price'],
      pricing['fixedPrice'],
      pricing['fallbackBaseRate'],
      pricing['baseRate'],
    ];
    for (final candidate in candidates) {
      if (candidate is num && candidate > 0) {
        return candidate.toDouble();
      }
      if (candidate is String) {
        final parsed = double.tryParse(candidate);
        if (parsed != null && parsed > 0) return parsed;
      }
    }
    return null;
  }

  bool _matchesCategory(NDISItem item, String category) {
    switch (category) {
      case 'CORE':
        return item.generalCategory == 'Core Supports';
      case 'CAPACITY':
        return item.generalCategory == 'Capacity-Building Supports';
      case 'CAPITAL':
        return item.generalCategory == 'Capital Supports';
      case 'SIL':
        final lowerName = item.itemName.toLowerCase();
        final lowerCat = item.supportCategoryName.toLowerCase();
        return item.registrationGroupNumber == '0115' ||
            item.irregularSILSupports?.toLowerCase() == 'yes' ||
            lowerName.contains('supported independent living') ||
            RegExp(r'\bsil\b').hasMatch(lowerName) ||
            lowerCat.contains('supported independent living');
      default:
        return true;
    }
  }

  void _filterNdisItems(String query) {
    setState(() {
      _searchQuery = query;
      _applyFilters();
    });
  }

  void _applyFilters() {
    var filtered = _allNdisItems;

    if (_selectedCategory != null) {
      filtered = filtered
          .where((item) => _matchesCategory(item, _selectedCategory!))
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final lowerQuery = _searchQuery.toLowerCase();
      filtered = filtered.where((item) {
        return item.itemNumber.toLowerCase().contains(lowerQuery) ||
            item.itemName.toLowerCase().contains(lowerQuery);
      }).toList();
    }

    if (_selectedFilter != 'All') {
      filtered = filtered.where((item) {
        if (_selectedFilter == 'High Intensity') {
          return _isHighIntensityItem(item);
        }
        final hasCustomPricing = _hasItemLevelCustomPricing(
          _pricingData[item.itemNumber],
        );
        return _selectedFilter == 'Custom Pricing'
            ? hasCustomPricing
            : !hasCustomPricing;
      }).toList();
    }

    if (_selectedStateFilter != 'All') {
      final region = switch (_selectedStateFilter) {
        'Remote' => PriceRegion.remote,
        'Very Remote' => PriceRegion.veryRemote,
        _ => PriceRegion.national,
      };
      filtered = filtered
          .where((item) => _regionalCap(item, region) != null)
          .toList();
    }

    setState(() {
      _filteredNdisItems = filtered;
    });

    _loadSupportItemDetailsForFilteredItems();
  }

  Future<void> _loadSupportItemDetailsForFilteredItems() async {
    if (widget.organizationId == null) return;

    try {
      for (final item in _filteredNdisItems.take(50)) {
        if (!mounted) break;

        if (_pricingData[item.itemNumber]?['supportItem'] == null) {
          final supportItemDetails = await _apiMethod.getSupportItemDetails(
            item.itemNumber,
          );

          if (mounted) {
            setState(() {
              _pricingData[item.itemNumber] = {
                ..._pricingData[item.itemNumber] ?? {},
                'supportItem': supportItemDetails,
              };
            });
          }
        }
      }
    } catch (e) {
      log.warning("Failed to load support item details: $e");
    }
  }

  double _getStandardPrice(NDISItem item) {
    final price = _regionalCap(
      item,
      _selectedRegion[item.itemNumber] ?? PriceRegion.national,
    );
    if (price != null && price > 0) return price;
    return 0.0;
  }

  /// Display follows invoice precedence (client record, then org record) so
  /// the shown rate matches what invoicing charges. Save paths stay
  /// scope-strict via [_scopedOverride].
  double _getCurrentPrice(NDISItem item) {
    final pricingData = _pricingData[item.itemNumber];
    final customPricing =
        pricingData?['customPricing'] as Map<String, dynamic>?;
    final effective =
        _scopedOverride(customPricing) ?? _scopedOverrideOrOrg(customPricing);
    if (effective != null) {
      final resolved = _extractResolvedPrice(effective);
      if (resolved != null && resolved > 0) {
        return resolved;
      }
    }

    if (_fallbackBaseRate != null && _fallbackBaseRate! > 0) {
      return _fallbackBaseRate!;
    }

    return 50.0;
  }

  double? _resolveNationalPrice(dynamic capValue) {
    final scalar = _toPositiveDouble(capValue);
    if (scalar != null) return scalar;
    if (capValue is Map) {
      for (final key in ['national', 'remote', 'veryRemote']) {
        for (final entry in capValue.entries) {
          if (entry.key.toString().trim().toLowerCase() == key) {
            final parsed = _toPositiveDouble(entry.value);
            if (parsed != null) return parsed;
          }
        }
      }
    }
    return null;
  }

  double? _resolveStatePrice(dynamic capValue, String targetState) {
    final national = _resolveNationalPrice(capValue);
    if (national != null) return national;
    if (capValue is Map) {
      final direct = _toPositiveDouble(capValue[targetState]);
      if (direct != null) return direct;

      for (final entry in capValue.entries) {
        final keyState = _normalizeStateCode(entry.key.toString());
        if (keyState == targetState) {
          final parsed = _toPositiveDouble(entry.value);
          if (parsed != null) return parsed;
        }
      }
    }

    return _toPositiveDouble(capValue);
  }

  Map<String, double> _resolveLabelledCaps(
    dynamic labelledCaps,
    String targetState,
  ) {
    final resolved = <String, double>{};
    if (labelledCaps is! Map) return resolved;

    for (final entry in labelledCaps.entries) {
      final label = entry.key.toString().trim().toUpperCase();
      if (label.isEmpty) continue;
      final price = _resolveStatePrice(entry.value, targetState);
      if (price != null) {
        resolved[label] = price;
      }
    }

    return resolved;
  }

  double? _regionalCap(NDISItem item, PriceRegion region) =>
      regionalPricingCap(item, region, caps: _extractPriceCapsContainer(item));

  double? _normalizeRegionalValue(double? value) {
    if (value == null || value <= 0) return null;
    return value;
  }

  Map<String, dynamic>? _resolveCapInfoFromRegionalPrices(
    NDISItem item,
    String targetState,
    bool isHighIntensity,
  ) {
    final regionalPrices = item.regionalPrices;
    final nationalPrice = _normalizeRegionalValue(
      regionalPrices[PriceRegion.national],
    );
    final remotePrice = _normalizeRegionalValue(
      regionalPrices[PriceRegion.remote],
    );
    final veryRemotePrice = _normalizeRegionalValue(
      regionalPrices[PriceRegion.veryRemote],
    );

    return {
      'price': nationalPrice,
      'state': 'National',
      'label': 'STD',
      'standardPrice': nationalPrice,
      'highIntensityPrice': isHighIntensity ? nationalPrice : null,
      'remotePrice': remotePrice,
      'veryRemotePrice': veryRemotePrice,
      'isHighIntensity': isHighIntensity,
      'labelledCaps': <String, double>{
        'REMOTE': ?remotePrice,
        'VREMOTE': ?veryRemotePrice,
      },
      'source': 'regional_prices',
    };
  }

  Map<String, dynamic>? _extractPriceCapsContainer(NDISItem item) {
    final pricingData = _pricingData[item.itemNumber];
    if (pricingData == null) return null;

    bool hasUsableCapData(Map<String, dynamic> caps) {
      if (_resolveNationalPrice(caps['national']) != null) return true;
      if (_resolveNationalPrice(caps['remote']) != null) return true;
      if (_resolveNationalPrice(caps['veryRemote']) != null) return true;
      final targetState = _getTargetPricingState();
      if (_resolveStatePrice(caps['standard'], targetState) != null)
        return true;
      if (_resolveStatePrice(
            caps['highIntensity'] ?? caps['high_intensity'],
            targetState,
          ) !=
          null) {
        return true;
      }
      if (_resolveStatePrice(caps['maxByState'], targetState) != null) {
        return true;
      }
      if (_resolveStatePrice(caps['P01'], targetState) != null) return true;
      if (_resolveStatePrice(caps['P02'], targetState) != null) return true;
      return _resolveLabelledCaps(caps['labelled'], targetState).isNotEmpty;
    }

    final supportItem = pricingData['supportItem'];
    if (supportItem is Map) {
      final priceCaps = supportItem['priceCaps'];
      if (priceCaps is Map) {
        final mappedCaps = Map<String, dynamic>.from(priceCaps);
        if (mappedCaps.isNotEmpty && hasUsableCapData(mappedCaps)) {
          return mappedCaps;
        }
      }
    }

    final customPricing = pricingData['customPricing'];
    if (customPricing is Map) {
      final priceCaps = customPricing['priceCaps'];
      if (priceCaps is Map) {
        final mappedCaps = Map<String, dynamic>.from(priceCaps);
        if (mappedCaps.isNotEmpty && hasUsableCapData(mappedCaps)) {
          return mappedCaps;
        }
      }
    }

    return null;
  }

  Map<String, dynamic>? _getNdisMaxCapInfo(NDISItem item) {
    final targetState = _getTargetPricingState();
    final isHighIntensity = _isHighIntensityItem(item);
    final priceCaps = _extractPriceCapsContainer(item);

    if (priceCaps == null) {
      return _resolveCapInfoFromRegionalPrices(
        item,
        targetState,
        isHighIntensity,
      );
    }

    final nationalPrice = _resolveNationalPrice(priceCaps['national']);
    final remotePrice = _resolveNationalPrice(priceCaps['remote']);
    if (nationalPrice != null ||
        remotePrice != null ||
        priceCaps['veryRemote'] != null) {
      final regionalFallback = _resolveCapInfoFromRegionalPrices(
        item,
        targetState,
        isHighIntensity,
      );
      return {
        'price': nationalPrice,
        'state': 'National',
        'label': isHighIntensity ? 'REMOTE' : 'STD',
        'standardPrice': nationalPrice,
        'highIntensityPrice': remotePrice,
        'remotePrice': remotePrice,
        'veryRemotePrice': _resolveNationalPrice(priceCaps['veryRemote']),
        'p01Price': regionalFallback?['p01Price'] as double?,
        'p02Price': regionalFallback?['p02Price'] as double?,
        'isHighIntensity': isHighIntensity,
        'labelledCaps': regionalFallback?['labelledCaps'] ?? <String, double>{},
      };
    }

    final standardPrice = _resolveStatePrice(
      priceCaps['standard'],
      targetState,
    );
    final highIntensityPrice = _resolveStatePrice(
      priceCaps['highIntensity'] ?? priceCaps['high_intensity'],
      targetState,
    );
    final labelledCaps = _resolveLabelledCaps(
      priceCaps['labelled'],
      targetState,
    );
    final p01Price =
        labelledCaps['P01'] ??
        _resolveStatePrice(priceCaps['P01'], targetState);
    final p02Price =
        labelledCaps['P02'] ??
        _resolveStatePrice(priceCaps['P02'], targetState);
    final regionalFallback = _resolveCapInfoFromRegionalPrices(
      item,
      targetState,
      isHighIntensity,
    );
    final fallbackP01 = regionalFallback?['p01Price'] as double?;
    final fallbackP02 = regionalFallback?['p02Price'] as double?;

    double? selectedPrice;
    String? selectedLabel;

    if (isHighIntensity && highIntensityPrice != null) {
      selectedPrice = highIntensityPrice;
      selectedLabel = 'H';
    } else if (standardPrice != null) {
      selectedPrice = standardPrice;
      selectedLabel = 'STD';
    } else if (highIntensityPrice != null) {
      selectedPrice = highIntensityPrice;
      selectedLabel = 'H';
    }

    if (selectedPrice == null) {
      final maxByStatePrice = _resolveStatePrice(
        priceCaps['maxByState'],
        targetState,
      );
      if (maxByStatePrice != null) {
        selectedPrice = maxByStatePrice;
        selectedLabel = 'MAX';
      }
    }

    if (selectedPrice == null) {
      if (p02Price != null || fallbackP02 != null) {
        selectedPrice = p02Price ?? fallbackP02;
        selectedLabel = 'P02';
      } else if (p01Price != null || fallbackP01 != null) {
        selectedPrice = p01Price ?? fallbackP01;
        selectedLabel = 'P01';
      }
    }

    if (selectedPrice == null) {
      return regionalFallback;
    }

    final resolvedP01 = p01Price ?? fallbackP01;
    final resolvedP02 = p02Price ?? fallbackP02;
    final mergedLabelledCaps = <String, double>{
      ...labelledCaps,
      'P01': ?resolvedP01,
      'P02': ?resolvedP02,
    };

    return {
      'price': selectedPrice,
      'state': targetState,
      'label': selectedLabel,
      'standardPrice': standardPrice,
      'highIntensityPrice': highIntensityPrice,
      'p01Price': resolvedP01,
      'p02Price': resolvedP02,
      'veryRemotePrice': _resolveNationalPrice(priceCaps['veryRemote']),
      'isHighIntensity': isHighIntensity,
      'labelledCaps': mergedLabelledCaps,
    };
  }

  bool _isHighIntensityItem(NDISItem item) {
    return isHighIntensityPricingItem(item);
  }

  String? _effectiveSaveClientId(String itemNumber) {
    final parentClient = _clientId;
    if (parentClient == null) return null;
    final useClient = _overrideClientScope[itemNumber] ?? true;
    return useClient ? parentClient : null;
  }

  void _togglePriceOverride(NDISItem item) {
    final itemNumber = item.itemNumber;
    setState(() {
      _showPriceOverride[itemNumber] =
          !(_showPriceOverride[itemNumber] ?? false);
      if (_showPriceOverride[itemNumber] == true) {
        _overrideClientScope[itemNumber] = _clientId != null;
        final savedCustom = _pricingData[itemNumber]?['customPricing'] as Map?;
        final savedRegion = savedCustom?['region'];
        _selectedRegion[itemNumber] = savedRegion != null
            ? pricingRegion(savedRegion)
            : PriceRegion.national;
        final current = _getCurrentPrice(item);
        _priceControllers[itemNumber]?.dispose();
        _priceControllers[itemNumber] = TextEditingController(
          text: current > 0 ? current.toStringAsFixed(2) : '',
        );
        _isCustomPriceEnabled[itemNumber] = _hasItemLevelCustomPricing(
          _pricingData[itemNumber],
        );
      } else {
        _priceControllers[itemNumber]?.dispose();
        _priceControllers.remove(itemNumber);
        _isCustomPriceEnabled[itemNumber] = false;
      }
    });
  }

  Future<void> _saveCustomPricing(NDISItem item) async {
    if (widget.organizationId == null) return;

    final controller = _priceControllers[item.itemNumber];
    if (controller == null) return;

    final priceText = controller.text.trim();
    final price = double.tryParse(priceText);

    if (price == null || price <= 0) {
      _showSnackBar(
        AppLocalizations.of(context)!.enterValidPrice,
        isError: true,
      );
      return;
    }

    setState(() {
      _isSavingPrice[item.itemNumber] = true;
    });

    try {
      final userEmail =
          (widget.adminEmail != null && widget.adminEmail!.trim().isNotEmpty)
          ? widget.adminEmail!
          : (_sharedPrefs.getUserEmail() ?? '');

      if (userEmail.isEmpty) {
        _showSnackBar(
          AppLocalizations.of(context)!.missingUserEmail,
          isError: true,
        );
        return;
      }

      final targetClient = _effectiveSaveClientId(item.itemNumber);
      final selectedRegion = _selectedRegion[item.itemNumber];
      if (selectedRegion == null) {
        _showSnackBar(
          AppLocalizations.of(context)!.pricingCapUnavailable,
          isError: true,
        );
        return;
      }

      final selectedCap = _regionalCap(item, selectedRegion);
      if (selectedCap == null || price > selectedCap) {
        _showSnackBar(
          selectedCap == null
              ? AppLocalizations.of(context)!.pricingCapUnavailable
              : AppLocalizations.of(context)!.priceExceedsCap,
          isError: true,
        );
        return;
      }

      final lookup = await _apiMethod.getPricingLookup(
        widget.organizationId!,
        item.itemNumber,
        clientId: targetClient,
      );
      if (!mounted) return;
      if (lookup == null) {
        _showSnackBar(
          AppLocalizations.of(context)!.errorOccurred,
          isError: true,
        );
        return;
      }

      final existing = _scopedOverride(lookup, clientId: targetClient);
      final pricingId = existing?['_id']?.toString();
      Map<String, dynamic> result;
      if (targetClient != null) {
        if (pricingId != null && pricingId.isNotEmpty) {
          result = await _apiMethod.updateCustomPricing(
            pricingId: pricingId,
            price: price,
            userEmail: userEmail,
            supportItemName: item.itemName,
            clientSpecific: true,
            clientId: targetClient,
            region: selectedRegion.name,
          );
        } else {
          result = await _apiMethod.saveClientCustomPricing(
            widget.organizationId!,
            targetClient,
            item.itemNumber,
            price,
            'fixed',
            userEmail,
            supportItemName: item.itemName,
            region: selectedRegion.name,
          );
        }
      } else if (pricingId != null && pricingId.isNotEmpty) {
        result = await _apiMethod.updateCustomPricing(
          pricingId: pricingId,
          price: price,
          userEmail: userEmail,
          supportItemName: item.itemName,
          region: selectedRegion.name,
        );
      } else {
        result = await _apiMethod.saveAsCustomPricing(
          widget.organizationId!,
          item.itemNumber,
          price,
          'fixed',
          userEmail,
          supportItemName: item.itemName,
          region: selectedRegion.name,
        );
      }

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _pricingData[item.itemNumber] = {
            ..._pricingData[item.itemNumber] ?? {},
            'customPricing': {
              'price': price,
              'source': targetClient != null
                  ? 'client_specific'
                  : 'organization',
              'clientSpecific': targetClient != null,
              'clientId': ?targetClient,
              'region': selectedRegion.name,
              'createdAt': DateTime.now().toIso8601String(),
            },
            'supportItem': _pricingData[item.itemNumber]?['supportItem'],
          };
          _showPriceOverride[item.itemNumber] = false;
        });

        _showSnackBar(AppLocalizations.of(context)!.customPricingSaved);
      } else {
        _showSnackBar(
          result['message'] ?? AppLocalizations.of(context)!.errorOccurred,
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      log.severe("Failed to save custom pricing: $e");
      _showSnackBar(AppLocalizations.of(context)!.errorOccurred, isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPrice[item.itemNumber] = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        margin: const EdgeInsets.all(14),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openPricingSettings() {
    final orgId = widget.organizationId;
    final admin = widget.adminEmail;
    final orgName = widget.organizationName;

    if (orgId == null || admin == null || orgName == null || orgName.isEmpty) {
      _showSnackBar(
        AppLocalizations.of(context)!.orgContextMissingError,
        isError: true,
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PricingConfigurationView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'NDIS PRICING',
        centerTitle: false,
        actions: [
          Center(
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: t.onPrimary, width: 1.5),
              ),
              child: Text(
                'V25.26',
                maxLines: 1,
                softWrap: false,
                style: t
                    .mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.6,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.settings, size: 20, color: t.onPrimary),
            tooltip: l10n.pricingConfigurationTitle,
            onPressed: _openPricingSettings,
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(t),
                  const SizedBox(height: 10),
                  _buildCategoryStrip(t),
                  const SizedBox(height: 10),
                  _buildCatalogueBanner(t),
                  const SizedBox(height: 10),
                  _buildSecondaryFilters(t),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          _buildItemsList(t, l10n),
        ],
      ),
    );
  }

  Widget _buildSearchBar(TerminalThemeContext t) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: t.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _filterNdisItems,
              style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                hintText: 'SEARCH NDIS CODE OR ITEM...',
                hintStyle: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
                _filterNdisItems('');
              },
              child: Icon(Icons.close, size: 16, color: t.muted),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryStrip(TerminalThemeContext t) {
    return Row(
      children: [
        for (var i = 0; i < _catalogueCategories.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _buildCategoryButton(t, _catalogueCategories[i])),
        ],
      ],
    );
  }

  Widget _buildCategoryButton(TerminalThemeContext t, String category) {
    final selected = _selectedCategory == category;
    final bg = selected ? t.lime : t.panel;
    final fg = selected ? terminalInkOn(t.lime) : t.muted;
    final stroke = selected ? t.lime : t.line;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCategory = selected ? null : category;
            _applyFilters();
          });
        },
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: stroke, width: 1),
          ),
          child: Text(
            category,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCatalogueBanner(TerminalThemeContext t) {
    final bannerText = _clientId != null
        ? 'CLIENT + ORG OVERRIDE SCOPE // 2025-26'
        : 'OFFICIAL PRICE GUIDE // 2025-26 CATALOGUE';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border.all(color: t.lime, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              bannerText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.onPrimaryContainer,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 8, height: 8, color: t.onPrimaryContainer),
        ],
      ),
    );
  }

  Widget _buildSecondaryFilters(TerminalThemeContext t) {
    return Row(
      children: [
        Expanded(
          child: BauhausDropdownField<String>(
            key: ValueKey('pricing-scope-$_selectedFilter'),
            initialValue: _selectedFilter,
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All Cats')),
              DropdownMenuItem(
                value: 'Custom Pricing',
                child: Text('Custom Rates'),
              ),
              DropdownMenuItem(
                value: 'Standard Pricing',
                child: Text('Standard Rates'),
              ),
              DropdownMenuItem(
                value: 'High Intensity',
                child: Text('High Intensity'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _selectedFilter = value ?? 'All';
                _applyFilters();
              });
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: BauhausDropdownField<String>(
            key: ValueKey('pricing-region-$_selectedStateFilter'),
            initialValue: _selectedStateFilter,
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All Rates')),
              DropdownMenuItem(value: 'National', child: Text('National')),
              DropdownMenuItem(value: 'Remote', child: Text('Remote')),
              DropdownMenuItem(
                value: 'Very Remote',
                child: Text('Very Remote'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _selectedStateFilter = value ?? 'All';
                _applyFilters();
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemsList(TerminalThemeContext t, AppLocalizations l10n) {
    if (_isLoading) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: t.lime,
                    semanticsLabel: l10n.loadingNdisItems,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'LOADING CATALOGUE...',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_filteredNdisItems.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            stripeColor: t.orange,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _searchQuery.isNotEmpty
                      ? l10n.noNdisItemsFoundMatch(_searchQuery)
                      : l10n.noNdisItemsFound,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 12),
                TerminalActionButton(
                  label: l10n.clearFiltersAction,
                  outlined: true,
                  expand: false,
                  height: 38,
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _selectedCategory = null;
                      _selectedFilter = 'All';
                      _selectedStateFilter = 'All';
                      _applyFilters();
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final item = _filteredNdisItems[index];
          return Semantics(
            label: 'NDIS item ${item.itemNumber}',
            child: _buildNdisItemCard(t, l10n, item),
          );
        }, childCount: _filteredNdisItems.length),
      ),
    );
  }

  Widget _buildNdisItemCard(
    TerminalThemeContext t,
    AppLocalizations l10n,
    NDISItem item,
  ) {
    final pricingData = _pricingData[item.itemNumber];
    final hasOverride = _hasItemLevelCustomPricing(pricingData);
    final isClientOverride = _isClientSpecificOverride(pricingData);
    final currentPrice = _getCurrentPrice(item);
    final ndisCapInfo = _getNdisMaxCapInfo(item);
    final ndisCapPrice = ndisCapInfo?['price'] as double?;
    final p01Price = ndisCapInfo?['p01Price'] as double?;
    final remoteCapPrice = (ndisCapInfo?['remotePrice'] as double?) ?? p01Price;
    final veryRemoteCapPrice =
        (ndisCapInfo?['veryRemotePrice'] as double?) ??
        _resolveNationalPrice(_extractPriceCapsContainer(item)?['veryRemote']);
    final showOverride = _showPriceOverride[item.itemNumber] ?? false;
    final updatedText = _formatLastUpdated(item.itemNumber);

    final unitLabel = item.unit.trim().isEmpty
        ? 'HR'
        : item.unit.trim().toLowerCase().startsWith('hour')
        ? 'HR'
        : item.unit.trim().toUpperCase();

    final nationalText = ndisCapPrice != null
        ? '\$${ndisCapPrice.toStringAsFixed(2)}/$unitLabel'
        : 'N/A';
    final remoteText = remoteCapPrice != null
        ? '\$${remoteCapPrice.toStringAsFixed(2)}/$unitLabel'
        : 'N/A';
    final veryRemoteText = veryRemoteCapPrice != null
        ? '\$${veryRemoteCapPrice.toStringAsFixed(2)}/$unitLabel'
        : 'N/A';

    final String statusLabel;
    final Color statusColor;
    if (hasOverride) {
      statusLabel = isClientOverride ? 'CLIENT' : 'OVERRIDE';
      statusColor = isClientOverride ? t.cobalt : t.orange;
    } else if (item.isLegacy) {
      final end = item.endDate;
      final expired =
          end != null &&
          end.year < 9999 &&
          DateTime.now().isAfter(end.add(const Duration(days: 1)));
      statusLabel = expired ? 'EXPIRED' : 'LEGACY';
      statusColor = expired ? t.error : t.orange;
    } else if (ndisCapPrice != null) {
      statusLabel = 'ACTIVE';
      statusColor = t.lime;
    } else {
      statusLabel = 'INDEXED';
      statusColor = t.cobalt;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(
          color: showOverride ? t.lime : t.line,
          width: showOverride ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.itemNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(size: 12, weight: FontWeight.w800, color: t.lime)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: statusLabel,
                color: statusColor,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.itemName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.display(
              size: 14,
              weight: FontWeight.w700,
              color: t.text,
              height: 1.28,
            ),
          ),
          if (item.isLegacy || hasOverride) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (hasOverride)
                  TerminalStatusChip(
                    label:
                        '${isClientOverride ? 'CLIENT' : 'ORG'} \$${currentPrice.toStringAsFixed(2)}/$unitLabel',
                    color: isClientOverride ? t.cobalt : t.orange,
                    fontSize: 9,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                  ),
                if (item.isLegacy) _buildLegacyChip(t, item),
              ],
            ),
          ],
          const SizedBox(height: 10),
          // Equal-height 3-column regional cap grid (guard: cap_tile_alignment_test)
          Container(
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildCapCell(
                      t: t,
                      title: 'NATIONAL',
                      value: nationalText,
                    ),
                  ),
                  Container(width: 1, color: t.line),
                  Expanded(
                    child: _buildCapCell(
                      t: t,
                      title: 'REMOTE',
                      value: remoteText,
                    ),
                  ),
                  Container(width: 1, color: t.line),
                  Expanded(
                    child: _buildCapCell(
                      t: t,
                      title: 'VERY REMOTE',
                      value: veryRemoteText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  updatedText ??
                      (hasOverride
                          ? 'RATE: \$${currentPrice.toStringAsFixed(2)}/$unitLabel'
                          : 'GUIDE // ${item.generalCategory == 'Unknown' ? 'NDIS' : item.generalCategory.replaceAll(' Supports', '').toUpperCase()}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: l10n.setCustomPriceTooltip,
                child: Material(
                  color: showOverride ? t.lime : t.panel,
                  child: InkWell(
                    onTap: () => _togglePriceOverride(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: t.lime, width: 1),
                      ),
                      child: Text(
                        showOverride ? 'CLOSE' : r'$ OVERRIDE',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: showOverride ? terminalInkOn(t.lime) : t.lime,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (showOverride) ...[
            const SizedBox(height: 12),
            _buildPriceOverrideSection(t, l10n, item),
          ],
        ],
      ),
    );
  }

  Widget _buildLegacyChip(TerminalThemeContext t, NDISItem item) {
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
      child: TerminalStatusChip(
        label: expired
            ? 'LEGACY — EXPIRED $dateText'
            : 'LEGACY — EXPIRES $dateText',
        color: expired ? t.error : t.orange,
        filled: true,
        fontSize: 9,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
    );
  }

  Widget _buildCapCell({
    required TerminalThemeContext t,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: t.mono(
              size: 9,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 20,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: t
                    .mono(size: 12, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _formatLastUpdated(String itemNumber) {
    final pricing = _pricingData[itemNumber];
    final customPricing = pricing?['customPricing'];
    final supportItem = pricing?['supportItem'];
    final raw =
        customPricing?['updatedAt'] ??
        customPricing?['createdAt'] ??
        supportItem?['updatedAt'];
    if (raw == null) return null;

    DateTime? updatedAt;
    if (raw is DateTime) {
      updatedAt = raw;
    } else if (raw is String) {
      updatedAt = DateTime.tryParse(raw);
    } else if (raw is Map && raw['\$date'] != null) {
      updatedAt = DateTime.tryParse(raw['\$date'].toString());
    }
    if (updatedAt == null) return null;

    final diff = DateTime.now().difference(updatedAt.toLocal());
    if (diff.isNegative || diff.inMinutes < 1) return 'UPDATED: JUST NOW';
    if (diff.inMinutes < 60) return 'UPDATED: ${diff.inMinutes}M AGO';
    if (diff.inHours < 24) return 'UPDATED: ${diff.inHours}H AGO';
    if (diff.inDays < 7) return 'UPDATED: ${diff.inDays}D AGO';
    if (diff.inDays < 365) return 'UPDATED: ${(diff.inDays / 7).floor()}W AGO';
    return 'UPDATED: ${(diff.inDays / 365).floor()}Y AGO';
  }

  Widget _buildPriceOverrideSection(
    TerminalThemeContext t,
    AppLocalizations l10n,
    NDISItem item,
  ) {
    final standardPrice = _getStandardPrice(item);
    final fallbackRate = _fallbackBaseRate ?? 0.0;
    final hasFallbackRate = fallbackRate > 0;
    final controller = _priceControllers[item.itemNumber];
    final isCustomEnabled = _isCustomPriceEnabled[item.itemNumber] ?? false;
    final isSaving = _isSavingPrice[item.itemNumber] ?? false;
    final hasClientScope = _clientId != null;
    final useClientScope =
        hasClientScope && (_overrideClientScope[item.itemNumber] ?? true);

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.lime, width: 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'CUSTOM PRICING OVERRIDE',
            trailing: useClientScope ? 'CLIENT' : 'ORG',
            accent: useClientScope ? t.cobalt : t.lime,
          ),
          const SizedBox(height: 10),
          if (hasClientScope) ...[
            TerminalFilterBar(
              labels: const ['CLIENT OVERRIDE', 'ORG OVERRIDE'],
              selectedIndex: useClientScope ? 0 : 1,
              onSelected: (index) {
                setState(() {
                  _overrideClientScope[item.itemNumber] = index == 0;
                });
              },
            ),
            const SizedBox(height: 10),
          ],
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: standardPrice > 0 || hasFallbackRate
                ? t.cobalt
                : t.orange,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    standardPrice > 0
                        ? 'STANDARD NDIS CAP'
                        : (hasFallbackRate
                              ? 'FALLBACK BASE RATE'
                              : 'NO BASE RATE FOUND'),
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Text(
                  standardPrice > 0
                      ? '\$${standardPrice.toStringAsFixed(2)} / HR'
                      : (hasFallbackRate
                            ? '\$${fallbackRate.toStringAsFixed(2)} / HR'
                            : l10n.naLabel),
                  style: t
                      .mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: standardPrice > 0 || hasFallbackRate
                            ? t.cobalt
                            : t.orange,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'USE STANDARD',
                  outlined: true,
                  height: 36,
                  onPressed: standardPrice > 0
                      ? () {
                          setState(() {
                            _isCustomPriceEnabled[item.itemNumber] = true;
                            controller?.text = standardPrice.toStringAsFixed(2);
                          });
                        }
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'USE FALLBACK',
                  outlined: true,
                  height: 36,
                  onPressed: hasFallbackRate
                      ? () {
                          setState(() {
                            _isCustomPriceEnabled[item.itemNumber] = true;
                            controller?.text = fallbackRate.toStringAsFixed(2);
                          });
                        }
                      : null,
                ),
              ),
            ],
          ),
          if (standardPrice <= 0 && !hasFallbackRate) ...[
            const SizedBox(height: 8),
            TerminalActionButton(
              label: l10n.enterPriceAction,
              height: 38,
              background: t.orange,
              borderColor: t.orange,
              foreground: terminalInkOn(t.orange),
              onPressed: () async {
                final resolution = await showPricePromptDialog(
                  context: context,
                  promptData: {
                    'ndisItemNumber': item.itemNumber,
                    'itemDescription': item.itemName,
                    'quantity': 1.0,
                    'unit': 'hour',
                    'priceCap': null,
                    'suggestedPrice': null,
                  },
                );
                if (!mounted || resolution == null) return;
                final providedPrice = (resolution['providedPrice'] as num?)
                    ?.toDouble();
                if (providedPrice != null && providedPrice > 0) {
                  setState(() {
                    _isCustomPriceEnabled[item.itemNumber] = true;
                    controller?.text = providedPrice.toStringAsFixed(2);
                  });
                  if (resolution['applyToOrganization'] == true) {
                    await _saveCustomPricing(item);
                  }
                }
              },
            ),
          ],
          const SizedBox(height: 10),
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    useClientScope
                        ? 'Enable custom price for this participant'
                        : l10n.setCustomPriceOrgLabel,
                    style: t.display(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                BauhausSwitch(
                  value: isCustomEnabled,
                  onChanged: (val) {
                    setState(() {
                      _isCustomPriceEnabled[item.itemNumber] = val;
                      if (val && (controller?.text.trim().isEmpty ?? true)) {
                        controller?.text = standardPrice > 0
                            ? standardPrice.toStringAsFixed(2)
                            : (hasFallbackRate
                                  ? fallbackRate.toStringAsFixed(2)
                                  : '');
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          if (isCustomEnabled) ...[
            const SizedBox(height: 10),
            _buildRegionPicker(t, l10n, item),
            const SizedBox(height: 10),
            BauhausTextField(
              controller: controller,
              label: l10n.customPriceHourlyLabel.toUpperCase(),
              hintText: '0.00',
              prefixIcon: Icon(Icons.attach_money, size: 18, color: t.lime),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: isSaving ? 'SAVING...' : l10n.saveCustomPriceAction,
                    isLoading: isSaving,
                    height: 40,
                    onPressed: isSaving ? null : () => _saveCustomPricing(item),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: l10n.cancelAction,
                    outlined: true,
                    height: 40,
                    onPressed: () {
                      setState(() {
                        _showPriceOverride[item.itemNumber] = false;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: t.primaryContainer,
                border: Border.all(color: t.lime, width: 1),
              ),
              child: Text(
                useClientScope
                    ? 'Applies to this participant only and overrides the organisation rate.'
                    : l10n.customPricingAppliedOrgWide,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.onPrimaryContainer,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRegionPicker(
    TerminalThemeContext t,
    AppLocalizations l10n,
    NDISItem item,
  ) {
    final selected = _selectedRegion[item.itemNumber] ?? PriceRegion.national;
    return BauhausDropdownField<PriceRegion>(
      key: ValueKey('region-picker-${item.itemNumber}-${selected.name}'),
      label: l10n.pricingRegionLabel,
      initialValue: selected,
      items: [
        for (final region in pricingRegions)
          DropdownMenuItem<PriceRegion>(
            value: region,
            child: Text(switch (region) {
              PriceRegion.remote => l10n.pricingRemoteRegion,
              PriceRegion.veryRemote => l10n.pricingVeryRemoteRegion,
              _ => l10n.pricingNationalRegion,
            }),
          ),
      ],
      onChanged: (value) => setState(() {
        _selectedRegion[item.itemNumber] = value;
        final controller = _priceControllers[item.itemNumber];
        if (value != null && controller != null) {
          if (double.tryParse(controller.text.trim()) == null) {
            final cap = _regionalCap(item, value);
            if (cap != null) controller.text = cap.toStringAsFixed(2);
          }
        }
      }),
    );
  }
}
