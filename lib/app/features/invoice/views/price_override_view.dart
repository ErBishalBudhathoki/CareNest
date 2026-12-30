import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/utils/debug_log.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Price Override View
/// Allows users to override prices for NDIS line items before invoice generation
class PriceOverrideView extends ConsumerStatefulWidget {
  final String clientId;
  final String organizationId;
  final List<Map<String, dynamic>> clientAssignments;

  const PriceOverrideView({
    super.key,
    required this.clientId,
    required this.organizationId,
    required this.clientAssignments,
  });

  @override
  ConsumerState<PriceOverrideView> createState() => _PriceOverrideViewState();
}

class _PriceOverrideViewState extends ConsumerState<PriceOverrideView> {
  final Map<String, TextEditingController> _priceControllers = {};
  final Map<String, TextEditingController> _descriptionControllers = {};
  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _isOverridden = {};
  final Map<String, double> _originalPrices = {};
  final Map<String, bool> _isClientSpecific =
      {}; // Track client-specific toggle per item
  final Map<String, bool> _originalClientSpecific =
      {}; // Track original client-specific state
  bool _isLoading = false;
  List<Map<String, dynamic>> _lineItems = [];
  late final ApiMethod _apiMethod;
  double? _fallbackBaseRate; // Cached organization fallback base rate

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _loadLineItems();
  }

  void _initializeControllers() {
    _controllers.clear();
    _isClientSpecific.clear();
    _originalClientSpecific.clear();
    for (final item in _lineItems) {
      final ndisItemNumber = item['ndisItemNumber'] as String;
      _controllers[ndisItemNumber] = TextEditingController(
        text: item['unitPrice'].toStringAsFixed(2),
      );

      final id = item['id'] as String;
      _descriptionControllers[id] = TextEditingController(
        text: item['description'],
      );
      _priceControllers[id] = TextEditingController(
        text: item['unitPrice'].toStringAsFixed(2),
      );
      _quantityControllers[id] = TextEditingController(
        text: item['quantity'].toString(),
      );
      _originalPrices[id] = item['unitPrice'] as double;
      _isOverridden[id] = false;

      // Default OFF (organisation-wide) unless already client-specific.
      final source = item['source'] as String? ?? '';
      final isCurrentlyClientSpecific =
          source == 'client-specific' || source == 'client_specific';
      _isClientSpecific[id] = isCurrentlyClientSpecific;
      _originalClientSpecific[id] = isCurrentlyClientSpecific;
    }
  }

  @override
  void dispose() {
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    for (final controller in _descriptionControllers.values) {
      controller.dispose();
    }
    for (final controller in _quantityControllers.values) {
      controller.dispose();
    }
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _isItemActuallyModified(String id) {
    final currentPrice =
        double.tryParse(_priceControllers[id]?.text ?? '0') ?? 0.0;
    final originalPrice = _originalPrices[id] ?? 0.0;
    final currentClientSpecific = _isClientSpecific[id] ?? false;
    final originalClientSpecific = _originalClientSpecific[id] ?? false;

    final priceChanged = (currentPrice - originalPrice).abs() > 0.01;
    final clientSpecificChanged =
        currentClientSpecific != originalClientSpecific;

    final isModified = priceChanged || clientSpecificChanged;

    if (priceChanged || clientSpecificChanged) {
      debugPrint(
        'Item $id modification check: price=$currentPrice (was $originalPrice, changed=$priceChanged), clientSpecific=$currentClientSpecific (was $originalClientSpecific, changed=$clientSpecificChanged) -> modified=$isModified',
      );
    }

    return isModified;
  }

  void _updateOverrideStatus(String id) {
    setState(() {
      _isOverridden[id] = _isItemActuallyModified(id);
    });
  }

  String _safePersonName(String? raw, String fallback) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return fallback;
    return trimmed;
  }

  Future<void> _loadLineItems() async {
    DebugLog.uiState('load_line_items_start', {
      'assignmentsCount': widget.clientAssignments.length,
      'organizationId': widget.organizationId,
      'clientId': widget.clientId,
    });
    setState(() {
      _isLoading = true;
    });

    try {
      try {
        final fb = await _apiMethod.getFallbackBaseRate(widget.organizationId);
        if (fb != null && fb > 0) {
          _fallbackBaseRate = fb;
          DebugLog.uiState('fallback_base_rate_cached', {
            'fallbackBaseRate': _fallbackBaseRate,
            'organizationId': widget.organizationId,
          });
        }
      } catch (e) {
        DebugLog.error(
          'fallback_base_rate_fetch_error',
          details: {
            'organizationId': widget.organizationId,
            'error': e.toString(),
          },
        );
      }

      final List<Map<String, dynamic>> items = [];

      for (final assignment in widget.clientAssignments) {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context)!;
        final userEmail =
            assignment['userEmail'] as String? ?? l10n.unknownEmployee;
        final clientEmail =
            assignment['clientEmail'] as String? ?? l10n.unknownClient;
        final userName = _safePersonName(
          assignment['userName'] as String?,
          'Employee',
        );
        final clientName = _safePersonName(
          assignment['clientName'] as String?,
          'Participant',
        );

        String clientState = assignment['clientState'] as String? ?? '';
        if (clientState.isEmpty &&
            clientEmail.isNotEmpty &&
            clientEmail != 'Unknown Client') {
          try {
            final clientDetails = await _apiMethod.getClientDetails(
              clientEmail,
            );
            if (clientDetails != null && clientDetails['success'] == true) {
              clientState = clientDetails['clientState'] as String? ?? '';
            }
          } catch (e) {
            debugPrint(
              'PriceOverrideView: Error fetching client details for state: $e',
            );
          }
        }
        if (clientState.isEmpty) {
          clientState = 'NSW';
        }
        debugPrint(
          'PriceOverrideView: Using client state: $clientState for $clientEmail',
        );

        final schedule = assignment['schedule'] as List<dynamic>? ?? [];

        for (final scheduleItem in schedule) {
          final ndisItem = scheduleItem['ndisItem'] as Map<String, dynamic>?;
          if (ndisItem != null) {
            final itemNumber = ndisItem['itemNumber'] as String?;
            final itemName = ndisItem['itemName'] as String?;
            final date = scheduleItem['date'] as String? ?? l10n.noDate;
            final startTime = scheduleItem['startTime'] as String? ?? '';
            final endTime = scheduleItem['endTime'] as String? ?? '';

            if (itemNumber != null && itemName != null) {
              final pricingData = await _apiMethod.getPricingLookup(
                widget.organizationId,
                itemNumber,
                clientId: widget.clientId,
              );

              final supportItemDetails = await _apiMethod.getSupportItemDetails(
                itemNumber,
              );

              double currentPrice = _fallbackBaseRate ?? 50.00;
              double maxPrice = 0.0;

              if (pricingData != null) {
                final num? custom = pricingData['customPrice'] as num?;
                final num? price = pricingData['price'] as num?;
                final double? resolved = (custom ?? price)?.toDouble();
                if (resolved != null && resolved > 0) {
                  currentPrice = double.parse(resolved.toStringAsFixed(2));
                } else {
                  currentPrice = double.parse(currentPrice.toStringAsFixed(2));
                }
              }

              if (supportItemDetails != null &&
                  supportItemDetails['priceCaps'] != null) {
                final priceCaps =
                    supportItemDetails['priceCaps'] as Map<String, dynamic>;

                double? extractedCap;

                if (priceCaps['standard'] != null &&
                    priceCaps['standard'] is Map) {
                  final standardCaps =
                      priceCaps['standard'] as Map<String, dynamic>;
                  if (standardCaps[clientState] != null &&
                      standardCaps[clientState] is num) {
                    extractedCap = (standardCaps[clientState] as num)
                        .toDouble();
                    debugPrint(
                      'PriceOverrideView: Found standard cap for $clientState: $extractedCap',
                    );
                  }
                }

                if (extractedCap == null &&
                    priceCaps['highIntensity'] != null &&
                    priceCaps['highIntensity'] is Map) {
                  final highIntensityCaps =
                      priceCaps['highIntensity'] as Map<String, dynamic>;
                  if (highIntensityCaps[clientState] != null &&
                      highIntensityCaps[clientState] is num) {
                    extractedCap = (highIntensityCaps[clientState] as num)
                        .toDouble();
                    debugPrint(
                      'PriceOverrideView: Found highIntensity cap for $clientState: $extractedCap',
                    );
                  }
                }

                if (extractedCap != null && extractedCap > 0) {
                  maxPrice = extractedCap;
                  debugPrint(
                    'PriceOverrideView: Using NDIS cap for $itemNumber ($clientState): $maxPrice',
                  );
                }
              }

              if (maxPrice <= 0) {
                final apiCap = (pricingData?['priceCap'] as num?)?.toDouble();
                if (apiCap != null && apiCap > 0) {
                  maxPrice = apiCap;
                  debugPrint(
                    'PriceOverrideView: Using API-provided cap for $itemNumber: $maxPrice',
                  );
                }
              }

              if (maxPrice <= 0) {
                debugPrint(
                  'PriceOverrideView: WARNING - No NDIS price cap found for $itemNumber in state $clientState',
                );
              }

              final src = (pricingData?['source'] as String?) ?? 'fallback';

              final uniqueId =
                  '${assignment['assignmentId'] ?? userEmail}_${itemNumber}_${date}_$startTime';

              final unitPrice = double.parse(currentPrice.toStringAsFixed(2));
              final total = double.parse((unitPrice * 1.0).toStringAsFixed(2));
              items.add({
                'id': uniqueId,
                'ndisItemNumber': itemNumber,
                'description': itemName,
                'unitPrice': unitPrice,
                'maxPrice': maxPrice,
                'clientState': clientState,
                'source': src,
                'quantity': 1.0,
                'total': total,
                'employeeEmail': userEmail,
                'employeeName': userName,
                'clientEmail': clientEmail,
                'clientName': clientName,
                'scheduleDate': date,
                'startTime': startTime,
                'endTime': endTime,
                'assignmentId': assignment['assignmentId'] ?? '',
              });
            }
          }
        }
      }

      _lineItems = items;
      _initializeControllers();
      DebugLog.uiState('load_line_items_success', {
        'itemsCount': _lineItems.length,
      });
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorLoadingLineItems(e.toString()))),
        );
      }
      DebugLog.error('load_line_items_error', details: {'error': e.toString()});
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      DebugLog.uiState('load_line_items_end', {'isLoading': _isLoading});
    }
  }

  void _onPriceChanged(String itemId, String value) {
    final originalPrice = _originalPrices[itemId] ?? 0.0;
    final newPrice = double.tryParse(value) ?? originalPrice;

    final itemIndex = _lineItems.indexWhere((item) => item['id'] == itemId);
    if (itemIndex != -1) {
      final quantity = _lineItems[itemIndex]['quantity'] as double;
      _lineItems[itemIndex]['unitPrice'] = newPrice;
      _lineItems[itemIndex]['total'] = quantity * newPrice;
    }

    _updateOverrideStatus(itemId);
  }

  void _resetPrice(String itemId) {
    final originalPrice = _originalPrices[itemId] ?? 0.0;
    final originalClientSpecific = _originalClientSpecific[itemId] ?? false;

    _priceControllers[itemId]?.text = originalPrice.toStringAsFixed(2);

    setState(() {
      _isClientSpecific[itemId] = originalClientSpecific;
      _updateOverrideStatus(itemId);
    });
  }

  Future<void> _applyOverrides() async {
    if (_isLoading) {
      DebugLog.uiState('apply_overrides_ignored', {
        'reason': 'already_loading',
      });
      return;
    }
    final flowId = DebugLog.startFlow(
      'apply_overrides',
      details: {'itemsCount': _lineItems.length},
    );
    DebugLog.uiState('apply_overrides_button_pressed', {
      'pendingOverrides': _isOverridden.values.where((v) => v == true).length,
    }, flowId: flowId);
    setState(() {
      _isLoading = true;
    });
    DebugLog.uiState('set_loading', {'value': true}, flowId: flowId);

    final overrides = <String, Map<String, dynamic>>{};
    final failures = <String, String>{};

    final shared = SharedPreferencesUtils();
    await shared.init();
    final String? userEmail = shared.getString('userEmail');
    final String orgId = widget.organizationId;

    if (userEmail == null || userEmail.isEmpty) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.missingUserContext)));
      }
      return;
    }

    for (final item in _lineItems) {
      if (!mounted) return;
      final id = item['id'] as String;
      if (_isOverridden[id] == true) {
        final newPrice =
            double.tryParse(_priceControllers[id]?.text ?? '') ?? 0.0;
        final newDescription = _descriptionControllers[id]?.text ?? '';
        final itemNumber = item['ndisItemNumber'] as String? ?? '';
        final itemName = item['description'] as String? ?? 'Item $itemNumber';

        // Preserves both client-specific and organisation-wide override scopes.
        final shouldBeClientSpecific =
            _isClientSpecific[id] == true && widget.clientId.isNotEmpty;
        final clientIdForSave = shouldBeClientSpecific ? widget.clientId : null;

        if (newPrice <= 0) {
          final l10n = AppLocalizations.of(context)!;
          failures[id] = l10n.invalidPriceEntered;
          DebugLog.error(
            'invalid_price_entered',
            details: {'id': id, 'enteredPrice': newPrice},
            flowId: flowId,
          );
          continue;
        }

        try {
          DebugLog.uiState('lookup_existing_pricing', {
            'organizationId': orgId,
            'itemNumber': itemNumber,
            'clientId': clientIdForSave,
            'isClientSpecific': shouldBeClientSpecific,
          }, flowId: flowId);
          final lookup = await _apiMethod.getPricingLookup(
            orgId,
            itemNumber,
            clientId: clientIdForSave,
          );

          Map<String, dynamic> result;
          String? pricingId;

          if (lookup != null && lookup['_id'] != null) {
            pricingId = lookup['_id']?.toString();
          }

          final lookupIsClientSpecific = (lookup?['clientSpecific'] == true);
          final scopeMatches =
              pricingId != null &&
              lookupIsClientSpecific == shouldBeClientSpecific;

          if (scopeMatches && pricingId.isNotEmpty) {
            DebugLog.uiState('update_custom_pricing', {
              'pricingId': pricingId,
              'newPrice': newPrice,
              'pricingType': 'fixed',
              'clientSpecific': shouldBeClientSpecific,
            }, flowId: flowId);
            result = await _apiMethod.updateCustomPricing(
              pricingId: pricingId,
              price: newPrice,
              pricingType: 'fixed',
              userEmail: userEmail,
              supportItemName: itemName,
              clientId: shouldBeClientSpecific ? clientIdForSave : null,
              clientSpecific: shouldBeClientSpecific ? true : null,
            );
          } else {
            if (shouldBeClientSpecific) {
              DebugLog.uiState('create_client_specific_pricing', {
                'organizationId': orgId,
                'clientId': clientIdForSave,
                'itemNumber': itemNumber,
                'newPrice': newPrice,
                'pricingType': 'fixed',
              }, flowId: flowId);
              result = await _apiMethod.saveClientCustomPricing(
                orgId,
                clientIdForSave!,
                itemNumber,
                newPrice,
                'fixed',
                userEmail,
                supportItemName: itemName,
              );
              if (result['success'] != true &&
                  (result['message']?.toString().toLowerCase().contains(
                        'already exists',
                      ) ??
                      false)) {
                DebugLog.uiState('create_conflict_fallback_update', {
                  'organizationId': orgId,
                  'clientId': clientIdForSave,
                  'itemNumber': itemNumber,
                  'newPrice': newPrice,
                }, flowId: flowId);
                final existing = await _apiMethod.getPricingLookup(
                  orgId,
                  itemNumber,
                  clientId: clientIdForSave,
                );
                final existingId = existing?['_id']?.toString();
                if (existingId != null && existingId.isNotEmpty) {
                  result = await _apiMethod.updateCustomPricing(
                    pricingId: existingId,
                    price: newPrice,
                    pricingType: 'fixed',
                    userEmail: userEmail,
                    supportItemName: itemName,
                    clientId: clientIdForSave,
                    clientSpecific: true,
                  );
                }
              }
            } else {
              DebugLog.uiState('create_org_pricing', {
                'organizationId': orgId,
                'itemNumber': itemNumber,
                'newPrice': newPrice,
                'pricingType': 'fixed',
              }, flowId: flowId);
              result = await _apiMethod.saveAsCustomPricing(
                orgId,
                itemNumber,
                newPrice,
                'fixed',
                userEmail,
                supportItemName: itemName,
              );
              if (result['success'] != true &&
                  (result['message']?.toString().toLowerCase().contains(
                        'already exists',
                      ) ??
                      false)) {
                DebugLog.uiState('create_conflict_fallback_update', {
                  'organizationId': orgId,
                  'itemNumber': itemNumber,
                  'newPrice': newPrice,
                }, flowId: flowId);
                final existing = await _apiMethod.getPricingLookup(
                  orgId,
                  itemNumber,
                );
                final existingId = existing?['_id']?.toString();
                if (existingId != null && existingId.isNotEmpty) {
                  result = await _apiMethod.updateCustomPricing(
                    pricingId: existingId,
                    price: newPrice,
                    pricingType: 'fixed',
                    userEmail: userEmail,
                    supportItemName: itemName,
                    clientSpecific: false,
                  );
                }
              }
            }
          }

          if (result['success'] != true) {
            if (!mounted) return;
            final l10n = AppLocalizations.of(context)!;
            failures[id] = (result['message']?.toString() ?? l10n.saveFailed);
            DebugLog.error(
              'persist_override_failed',
              details: {'id': id, 'itemNumber': itemNumber, 'result': result},
              flowId: flowId,
            );
            continue;
          }

          DebugLog.uiState('confirm_persistence_lookup', {
            'organizationId': orgId,
            'itemNumber': itemNumber,
            'clientId': clientIdForSave,
          }, flowId: flowId);
          final confirm = await _apiMethod.getPricingLookup(
            orgId,
            itemNumber,
            clientId: clientIdForSave,
          );
          final dynamic confirmPriceField =
              (confirm != null && confirm.containsKey('price'))
              ? confirm['price']
              : confirm?['customPrice'];
          final confirmedPrice = (confirmPriceField is num)
              ? confirmPriceField.toDouble()
              : double.tryParse('${confirmPriceField ?? ''}');
          if (confirmedPrice == null ||
              (confirmedPrice - newPrice).abs() > 0.001) {
            if (!mounted) return;
            final l10n = AppLocalizations.of(context)!;
            failures[id] = l10n.persistenceConfirmationFailed;
            DebugLog.error(
              'persistence_confirmation_failed',
              details: {
                'id': id,
                'itemNumber': itemNumber,
                'expectedPrice': newPrice,
                'confirmedPrice': confirmedPrice,
              },
              flowId: flowId,
            );
            continue;
          }

          final itemIndex = _lineItems.indexWhere((li) => li['id'] == id);
          if (itemIndex != -1) {
            final quantity = _lineItems[itemIndex]['quantity'] as double;
            _lineItems[itemIndex]['unitPrice'] = newPrice;
            _lineItems[itemIndex]['total'] = quantity * newPrice;
            _lineItems[itemIndex]['source'] =
                confirm?['source'] ?? _lineItems[itemIndex]['source'];
          }
          _originalPrices[id] = newPrice;
          _originalClientSpecific[id] = _isClientSpecific[id] ?? false;
          _isOverridden[id] = false;
          DebugLog.uiState('override_applied_locally', {
            'id': id,
            'itemNumber': itemNumber,
            'newPrice': newPrice,
          }, flowId: flowId);

          overrides[id] = {
            'unitPrice': newPrice,
            'description': newDescription,
            'originalPrice': _originalPrices[id],
          };
        } catch (e) {
          debugPrint('Error persisting override for $id: $e');
          failures[id] = e.toString();
          DebugLog.error(
            'exception_persisting_override',
            details: {'id': id, 'error': e.toString()},
            flowId: flowId,
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
    DebugLog.uiState('set_loading', {'value': false}, flowId: flowId);

    if (failures.isNotEmpty) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.failedToApplyOverrides(failures.length)),
          duration: const Duration(seconds: 3),
        ),
      );
      DebugLog.endFlow(
        flowId,
        success: false,
        message: 'apply_overrides_failed',
        summary: {
          'failedCount': failures.length,
          'successCount': overrides.length,
        },
      );
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.priceOverridesAppliedMessage(overrides.length)),
        duration: const Duration(seconds: 2),
      ),
    );
    DebugLog.endFlow(
      flowId,
      success: true,
      message: 'apply_overrides_success',
      summary: {'appliedCount': overrides.length},
    );

    Navigator.pop(context, overrides);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final modifiedCount = _isOverridden.values.where((v) => v == true).length;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.priceOverrideTitle,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // RATE',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          _lineItems.isEmpty
              ? _buildEmptyState(t, l10n)
              : Column(
                  children: [
                    _buildSummaryStrip(t, l10n, modifiedCount),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                        itemCount: _lineItems.length,
                        itemBuilder: (context, index) =>
                            _buildLineItemCard(_lineItems[index]),
                      ),
                    ),
                    _buildActionButtons(t, l10n),
                  ],
                ),
          if (_isLoading)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: true,
                child: Container(
                  color: t.bg.withValues(alpha: 0.55),
                  child: Center(
                    child: TerminalPanel(
                      color: t.panel,
                      borderColor: t.lime,
                      borderWidth: 1.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: t.lime,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'SYNCING RATES...',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(TerminalThemeContext t, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.muted,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(
                  Icons.assignment_outlined,
                  size: 24,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.noNdisItemsFound.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800, color: t.text),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noClientAssignmentsForOverride,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStrip(
    TerminalThemeContext t,
    AppLocalizations l10n,
    int modifiedCount,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.reviewAndOverridePrices.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.ndisItemsCount(_lineItems.length).toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          if (modifiedCount > 0) ...[
            const SizedBox(width: 8),
            TerminalStatusChip(
              label: '$modifiedCount MODIFIED',
              color: t.orange,
              filled: true,
              fontSize: 9.5,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLineItemCard(Map<String, dynamic> item) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final id = item['id'] as String;
    final ndisItemNumber = item['ndisItemNumber'] as String;
    final quantity = item['quantity'] as double;
    final isOverridden = _isOverridden[id] ?? false;
    final originalPrice = _originalPrices[id] ?? 0.0;
    final maxPrice = (item['maxPrice'] as num?)?.toDouble() ?? 0.0;
    final hasCap = maxPrice > 0;
    final enteredPrice =
        double.tryParse(_priceControllers[id]?.text ?? '') ??
        (item['unitPrice'] as double);
    final exceedsCap = hasCap && enteredPrice > maxPrice;
    final isClientActive =
        widget.clientId.isNotEmpty && (_isClientSpecific[id] == true);
    final employeeName = _safePersonName(
      item['employeeName'] as String?,
      'Employee',
    );
    final clientName = _safePersonName(
      item['clientName'] as String?,
      'Participant',
    );
    final scheduleDate = item['scheduleDate'] as String? ?? l10n.noDate;
    final startTime = item['startTime'] as String? ?? '';
    final endTime = item['endTime'] as String? ?? '';
    final clientState = item['clientState'] as String? ?? '';
    final deltaText = hasCap
        ? _formatCapDelta(enteredPrice, maxPrice)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            borderWidth: 1.5,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: t.panel,
                                  border: Border.all(color: t.lime, width: 1),
                                ),
                                child: Text(
                                  ndisItemNumber,
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w800,
                                    color: t.lime,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                            child: SourceBadge(
                              source: (item['source'] as String?) ?? 'fallback',
                              isSmall: true,
                            ),
                              ),
                              if (isOverridden) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: TerminalStatusChip(
                                    label: l10n.modifiedLabel,
                                    color: t.orange,
                                    filled: true,
                                    fontSize: 9,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item['description'] ?? l10n.noDescriptionAvailable,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 14.5,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isOverridden)
                      IconButton(
                        icon: Icon(Icons.refresh_rounded, color: t.muted),
                        onPressed: () => _resetPrice(id),
                        tooltip: l10n.resetPriceTooltip,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(color: t.line, height: 1, thickness: 1),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        clientState.isNotEmpty
                            ? 'STANDARD CAP ($clientState)'
                            : 'STANDARD CAP',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Text(
                      hasCap
                          ? l10n.priceDisplay(
                              l10n.currencySymbol,
                              maxPrice.toStringAsFixed(2),
                            )
                          : l10n.naLabel,
                      style: t
                          .mono(
                            size: 20,
                            weight: FontWeight.w800,
                            color: hasCap ? t.text : t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (hasCap) ...[
                      const SizedBox(width: 4),
                      Text(
                        '/ HR',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Column(
                    children: [
                      _buildMetaRow(t, l10n.employeeLabel, employeeName),
                      const SizedBox(height: 4),
                      _buildMetaRow(t, l10n.clientLabel, clientName),
                      const SizedBox(height: 4),
                      _buildMetaRow(
                        t,
                        l10n.scheduleLabel,
                        '$scheduleDate${startTime.isNotEmpty && endTime.isNotEmpty ? ' ($startTime - $endTime)' : ''}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 01 // CLIENT OVERRIDE panel (when clientId is available)
          if (widget.clientId.isNotEmpty) ...[
            _buildOverrideScopePanel(
              t: t,
              l10n: l10n,
              id: id,
              indexLabel: '01 // CLIENT OVERRIDE',
              entityLabel: 'PARTICIPANT',
              entityValue: clientName,
              active: isClientActive,
              accent: t.lime,
              switchVariant: BauhausSwitchVariant.primary,
              deltaText: deltaText,
              exceedsCap: exceedsCap,
              onToggle: (value) {
                setState(() {
                  _isClientSpecific[id] = value;
                  _updateOverrideStatus(id);
                });
              },
            ),
            const SizedBox(height: 10),
          ],

          // 02 // ORGANISATION OVERRIDE panel
          _buildOverrideScopePanel(
            t: t,
            l10n: l10n,
            id: id,
            indexLabel: widget.clientId.isNotEmpty
                ? '02 // ORGANISATION OVERRIDE'
                : '01 // ORGANISATION OVERRIDE',
            entityLabel: 'PROVIDER',
            entityValue: 'Organisation Default',
            active: widget.clientId.isEmpty ? true : !isClientActive,
            accent: widget.clientId.isEmpty ? t.lime : t.cobalt,
            switchVariant: widget.clientId.isEmpty
                ? BauhausSwitchVariant.primary
                : BauhausSwitchVariant.secondary,
            showToggle: widget.clientId.isNotEmpty,
            deltaText: deltaText,
            exceedsCap: exceedsCap,
            onToggle: (value) {
              setState(() {
                _isClientSpecific[id] = !value;
                _updateOverrideStatus(id);
              });
            },
          ),

          // Line total ledger bar
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.lineTotalLabel.toUpperCase()}  •  QTY ${quantity.toStringAsFixed(1)}',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.priceDisplay(
                        l10n.currencySymbol,
                        (quantity * enteredPrice).toStringAsFixed(2),
                      ),
                      style: t
                          .mono(
                            size: 15,
                            weight: FontWeight.w800,
                            color: exceedsCap ? t.error : t.lime,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (isOverridden)
                      Text(
                        l10n.wasPriceLabel(
                          l10n.priceDisplay(
                            l10n.currencySymbol,
                            (quantity * originalPrice).toStringAsFixed(2),
                          ),
                        ),
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w500,
                          color: t.muted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (exceedsCap)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TerminalNoticeBanner(
                isError: true,
                label: 'CAP',
                message:
                    '${l10n.priceExceedsCap} — ${l10n.maximumPriceLabel(l10n.priceDisplay(l10n.currencySymbol, maxPrice.toStringAsFixed(2)))}',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverrideScopePanel({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required String id,
    required String indexLabel,
    required String entityLabel,
    required String entityValue,
    required bool active,
    required Color accent,
    required BauhausSwitchVariant switchVariant,
    required ValueChanged<bool> onToggle,
    bool showToggle = true,
    String? deltaText,
    bool exceedsCap = false,
  }) {
    final badgeColor = exceedsCap ? t.error : accent;

    return TerminalPanel(
      color: t.panel,
      borderColor: active ? (exceedsCap ? t.error : accent) : t.line,
      borderWidth: active ? 1.5 : 1,
      stripeColor: active ? (exceedsCap ? t.error : accent) : null,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  indexLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: active ? accent : t.muted,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              if (showToggle)
                BauhausSwitch(
                  value: active,
                  onChanged: onToggle,
                  variant: switchVariant,
                  semanticLabel: indexLabel,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                entityLabel,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entityValue,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: active ? t.text : t.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.overridePriceLabel.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              if (deltaText != null)
                TerminalStatusChip(
                  label: deltaText,
                  color: badgeColor,
                  filled: active,
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          BauhausTextField(
            controller: _priceControllers[id],
            enabled: active,
            hintText: l10n.enterNewPriceHint,
            prefixIcon: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
              child: Text(
                l10n.currencySymbol,
                style: t.mono(
                  size: 15,
                  weight: FontWeight.w800,
                  color: active ? t.lime : t.muted,
                ),
              ),
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 12, 12),
              child: Text(
                '/ HR',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
              ),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            onChanged: (value) => _onPriceChanged(id, value),
          ),
        ],
      ),
    );
  }

  String _formatCapDelta(double price, double cap) {
    if (cap <= 0) return '';
    final pct = ((price - cap) / cap) * 100.0;
    final sign = pct >= 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(1)}% VS CAP';
  }

  Widget _buildMetaRow(TerminalThemeContext t, String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label.toUpperCase(),
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: t.text,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(TerminalThemeContext t, AppLocalizations l10n) {
    return TerminalBottomActionBar(
      child: Row(
        children: [
          Expanded(
            child: TerminalActionButton(
              label: l10n.cancel,
              outlined: true,
              borderColor: t.line,
              foreground: t.text,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TerminalActionButton(
              label: l10n.applyOverrides,
              isLoading: _isLoading,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: _isLoading ? null : _applyOverrides,
            ),
          ),
        ],
      ),
    );
  }
}

class SourceBadge extends StatelessWidget {
  final String source;
  final bool isSmall;

  const SourceBadge({super.key, required this.source, this.isSmall = false});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    Color accent;
    String label;

    switch (source.toLowerCase()) {
      case 'custom':
        accent = t.lime;
        label = l10n.sourceCustom;
        break;
      case 'client-specific':
      case 'client_specific':
        accent = t.orange;
        label = l10n.sourceClientSpecific;
        break;
      case 'organization':
      case 'org':
        accent = t.cobalt;
        label = l10n.sourceOrganization;
        break;
      default:
        accent = t.muted;
        label = l10n.sourceNdisCap;
    }

    return TerminalStatusChip(
      label: label,
      color: accent,
      fontSize: isSmall ? 9 : 10,
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 8,
        vertical: isSmall ? 2 : 3,
      ),
    );
  }
}
