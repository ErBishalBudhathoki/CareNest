import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/views/price_override_view.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Client Pricing Review View
///
/// Displays participants with assigned employees and their support item pricing.
/// Allows reviewing and editing rates before invoice generation.
class ClientPricingReviewView extends ConsumerStatefulWidget {
  final String organizationId;
  final String userEmail;

  const ClientPricingReviewView({
    super.key,
    required this.organizationId,
    required this.userEmail,
  });

  @override
  ConsumerState<ClientPricingReviewView> createState() =>
      _ClientPricingReviewViewState();
}

class _ClientPricingReviewViewState
    extends ConsumerState<ClientPricingReviewView> {
  late final ApiMethod _apiMethod;

  bool _isLoading = true;
  String? _errorMessage;

  List<Map<String, dynamic>> _clientsWithAssignments = [];
  String? _selectedClientId;
  Map<String, dynamic>? _selectedClientData;

  List<Map<String, dynamic>> _supportItems = [];
  bool _isLoadingItems = false;

  static const double _tabletBreakpoint = 600;

  bool _isTabletOrLarger(BuildContext context) {
    return MediaQuery.of(context).size.width >= _tabletBreakpoint;
  }

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _loadClientsWithAssignments();
  }

  String _safeParticipantName(Map<String, dynamic> assignment) {
    final details = assignment['clientDetails'] as Map<String, dynamic>?;
    if (details != null) {
      final first = details['clientFirstName']?.toString().trim() ?? '';
      final last = details['clientLastName']?.toString().trim() ?? '';
      final combined = '$first $last'.trim();
      if (combined.isNotEmpty) return combined;
    }
    final rawName = assignment['clientName']?.toString().trim() ?? '';
    if (rawName.isNotEmpty && !rawName.contains('@')) return rawName;
    return 'Participant';
  }

  String _extractPlanManager(Map<String, dynamic> assignment) {
    final details = assignment['clientDetails'] as Map<String, dynamic>?;
    for (final candidate in [
      details?['businessName'],
      details?['planManagerName'],
      assignment['businessName'],
      assignment['planManagerName'],
    ]) {
      final text = candidate?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String _extractOrgName(Map<String, dynamic> assignment) {
    for (final candidate in [
      assignment['organizationName'],
      assignment['orgName'],
    ]) {
      final text = candidate?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  Future<void> _loadClientsWithAssignments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiMethod.getOrganizationAssignments(
        widget.organizationId,
      );

      if (response != null && response['success'] == true) {
        final assignments = response['assignments'] as List<dynamic>? ?? [];
        final Map<String, Map<String, dynamic>> clientMap = {};

        for (final assignment in assignments) {
          if (assignment is Map<String, dynamic>) {
            final clientEmail = assignment['clientEmail'] as String? ?? '';
            final clientId = assignment['clientId']?.toString() ?? clientEmail;

            if (clientEmail.isNotEmpty || clientId.isNotEmpty) {
              if (!clientMap.containsKey(clientId)) {
                final details =
                    assignment['clientDetails'] as Map<String, dynamic>?;
                clientMap[clientId] = {
                  'clientId': clientId,
                  'clientEmail': clientEmail,
                  'clientName': _safeParticipantName(assignment),
                  'clientState':
                      assignment['clientState'] ??
                      details?['clientState'] ??
                      'NSW',
                  'planManager': _extractPlanManager(assignment),
                  'organizationName': _extractOrgName(assignment),
                  'assignments': <Map<String, dynamic>>[],
                };
              }
              (clientMap[clientId]!['assignments']
                      as List<Map<String, dynamic>>)
                  .add(assignment);
            }
          }
        }

        if (!mounted) return;
        setState(() {
          _clientsWithAssignments = clientMap.values.toList();
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              response?['message'] ??
              AppLocalizations.of(context)!.failedToLoadClients;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = AppLocalizations.of(
          context,
        )!.errorLoadingClients(e.toString());
        _isLoading = false;
      });
    }
  }

  Future<void> _loadClientSupportItems(Map<String, dynamic> clientData) async {
    setState(() {
      _isLoadingItems = true;
      _selectedClientData = clientData;
      _selectedClientId = clientData['clientId'] as String?;
      _supportItems = [];
    });

    try {
      final items = await _fetchClientSupportItems(
        apiMethod: _apiMethod,
        organizationId: widget.organizationId,
        clientData: clientData,
        fallbackToCapWhenZero: false,
      );
      if (!mounted) return;
      setState(() {
        _supportItems = items;
        _isLoadingItems = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingItems = false;
        _errorMessage = 'Error loading support items: $e';
      });
    }
  }

  void _navigateToPriceOverride() {
    if (_selectedClientData == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PriceOverrideView(
          clientId: _selectedClientId ?? '',
          organizationId: widget.organizationId,
          clientAssignments:
              _selectedClientData!['assignments'] as List<Map<String, dynamic>>,
        ),
      ),
    ).then((_) {
      if (_selectedClientData != null && mounted) {
        _loadClientSupportItems(_selectedClientData!);
      }
    });
  }

  void _onClientTapMobile(Map<String, dynamic> client) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _ClientPricingDetailPage(
          clientData: client,
          organizationId: widget.organizationId,
          getPriceSourceLabel: _getPriceSourceLabel,
          getPriceSourceColor: _getPriceSourceColor,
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
        title: l10n.clientPricingReviewTitle,
        centerTitle: false,
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: t.onPrimary,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Text(
                'NDIS // 25-26',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: t.lime,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary, size: 22),
            onPressed: _loadClientsWithAssignments,
            tooltip: l10n.refreshAction,
          ),
        ],
      ),
      body: _buildBody(t, l10n),
    );
  }

  Widget _buildBody(TerminalThemeContext t, AppLocalizations l10n) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TerminalNoticeBanner(message: _errorMessage!, isError: true),
            const SizedBox(height: 12),
            TerminalActionButton(
              label: l10n.refreshAction,
              icon: Icons.refresh,
              onPressed: _loadClientsWithAssignments,
            ),
          ],
        ),
      );
    }

    if (_clientsWithAssignments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline, color: t.muted, size: 36),
              const SizedBox(height: 10),
              Text(
                l10n.noClientsFound.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noClientsFoundDesc,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isTabletOrLarger(context)) {
      return _buildTabletLayout(t, l10n);
    }
    return _buildMobileLayout(t, l10n);
  }

  Widget _buildMobileLayout(TerminalThemeContext t, AppLocalizations l10n) {
    return RefreshIndicator(
      onRefresh: _loadClientsWithAssignments,
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
        children: [
          TerminalSectionBar(
            title: '01 // PARTICIPANTS',
            trailing: '${_clientsWithAssignments.length} ACTIVE',
            accent: t.lime,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _clientsWithAssignments.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildClientCardMobile(
              t,
              l10n,
              _clientsWithAssignments[i],
              (_clientsWithAssignments[i]['assignments'] as List).length,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabletLayout(TerminalThemeContext t, AppLocalizations l10n) {
    return Row(
      children: [
        SizedBox(width: 310, child: _buildClientListTablet(t, l10n)),
        Container(width: 1.5, color: t.line),
        Expanded(child: _buildSupportItemsPanel(t, l10n)),
      ],
    );
  }

  Widget _buildClientCardMobile(
    TerminalThemeContext t,
    AppLocalizations l10n,
    Map<String, dynamic> client,
    int assignmentCount,
  ) {
    final name = (client['clientName']?.toString().trim().isNotEmpty == true)
        ? client['clientName'].toString().trim()
        : 'Participant';
    final state = (client['clientState'] ?? 'NSW').toString();
    final planManager = (client['planManager'] ?? '').toString();

    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _onClientTapMobile(client),
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              TerminalMonogramTile(name: name, accent: t.lime, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (planManager.isNotEmpty) ...[
                      Text(
                        planManager,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ] else
                      const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        TerminalStatusChip(
                          label: state,
                          color: t.lime,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                        TerminalStatusChip(
                          label: l10n.assignmentsCountLabel(
                            assignmentCount.toString(),
                          ),
                          color: t.cobalt,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: t.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClientListTablet(TerminalThemeContext t, AppLocalizations l10n) {
    return Container(
      color: t.panel,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
            ),
            child: Row(
              children: [
                Container(width: 4, height: 18, color: t.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n
                        .clientsCountTitle(
                          _clientsWithAssignments.length.toString(),
                        )
                        .toUpperCase(),
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _clientsWithAssignments.length,
              separatorBuilder: (_, _) =>
                  Divider(color: t.line, height: 1, thickness: 1),
              itemBuilder: (context, index) {
                final client = _clientsWithAssignments[index];
                final isSelected = client['clientId'] == _selectedClientId;
                final assignmentCount = (client['assignments'] as List).length;
                return _buildClientTileTablet(
                  t,
                  l10n,
                  client,
                  isSelected,
                  assignmentCount,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientTileTablet(
    TerminalThemeContext t,
    AppLocalizations l10n,
    Map<String, dynamic> client,
    bool isSelected,
    int count,
  ) {
    final name = (client['clientName']?.toString().trim().isNotEmpty == true)
        ? client['clientName'].toString().trim()
        : 'Participant';
    return Material(
      color: isSelected ? t.primaryContainer : Colors.transparent,
      child: InkWell(
        onTap: () => _loadClientSupportItems(client),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isSelected ? t.lime : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: isSelected ? t.onPrimaryContainer : t.text,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  TerminalStatusChip(
                    label: (client['clientState'] ?? 'NSW').toString(),
                    color: isSelected ? t.lime : t.muted,
                    fontSize: 8.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                  ),
                  TerminalStatusChip(
                    label: l10n.assignmentsCountLabel(count.toString()),
                    color: t.cobalt,
                    fontSize: 8.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupportItemsPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    if (_selectedClientData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.touch_app_outlined, color: t.muted, size: 34),
                const SizedBox(height: 10),
                Text(
                  l10n.selectClientPrompt.toUpperCase(),
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.chooseClientFromListDesc,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isLoadingItems) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _buildClientHeroBanner(
          t: t,
          l10n: l10n,
          clientData: _selectedClientData!,
          trailingAction: TerminalActionButton(
            label: l10n.editPricesAction,
            icon: Icons.edit_outlined,
            expand: false,
            height: 36,
            onPressed: _navigateToPriceOverride,
          ),
        ),
        const SizedBox(height: 12),
        _buildPricingKpiRow(t, _supportItems),
        const SizedBox(height: 16),
        TerminalSectionBar(
          title: '01 // SUPPORT ITEM RATES',
          trailing: '${_supportItems.length} ITEMS',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        if (_supportItems.isEmpty)
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.all(20),
            child: Text(
              l10n.noSupportItemsTitle.toUpperCase(),
              textAlign: TextAlign.center,
              style: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
            ),
          )
        else
          for (var i = 0; i < _supportItems.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _TerminalSupportItemRateCard(
              item: _supportItems[i],
              onEdit: _navigateToPriceOverride,
              getPriceSourceLabel: _getPriceSourceLabel,
              getPriceSourceColor: _getPriceSourceColor,
            ),
          ],
      ],
    );
  }

  String _getPriceSourceLabel(String source) {
    switch (source) {
      case 'client-specific':
      case 'client_specific':
        return AppLocalizations.of(context)!.priceSourceCustom;
      case 'organization':
        return AppLocalizations.of(context)!.priceSourceManual;
      case 'fallback-base-rate':
        return AppLocalizations.of(context)!.priceSourceNdis;
      case 'standard':
      case 'ndis-standard':
        return AppLocalizations.of(context)!.ndisLabel;
      case 'missing':
        return AppLocalizations.of(context)!.priceSourceMissing;
      default:
        return source;
    }
  }

  Color _getPriceSourceColor(String source) {
    final t = TerminalTheme.forContext(context);
    switch (source) {
      case 'client-specific':
      case 'client_specific':
        return t.lime;
      case 'organization':
        return t.cobalt;
      case 'fallback-base-rate':
        return t.orange;
      case 'standard':
      case 'ndis-standard':
        return t.muted;
      case 'missing':
        return t.error;
      default:
        return t.muted;
    }
  }
}

Widget _buildClientHeroBanner({
  required TerminalThemeContext t,
  required AppLocalizations l10n,
  required Map<String, dynamic> clientData,
  Widget? trailingAction,
}) {
  final clientName =
      (clientData['clientName']?.toString().trim().isNotEmpty == true)
      ? clientData['clientName'].toString().trim()
      : 'Participant';
  final clientState = (clientData['clientState'] ?? 'NSW').toString();
  final planManager = (clientData['planManager'] ?? '').toString();
  final orgName = (clientData['organizationName'] ?? '').toString();
  final assignmentCount =
      (clientData['assignments'] as List<dynamic>? ?? const []).length;

  return TerminalPanel(
    color: t.panel,
    borderColor: t.line,
    borderWidth: 1.5,
    stripeColor: t.lime,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PARTICIPANT',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    clientName.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 20,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailingAction ??
                TerminalStatusChip(label: 'ACTIVE', color: t.lime, fontSize: 9),
          ],
        ),
        const SizedBox(height: 10),
        Divider(color: t.line, height: 1, thickness: 1),
        const SizedBox(height: 8),
        if (planManager.isNotEmpty) ...[
          _heroMetaRow(t, 'PLAN MANAGER', planManager, valueColor: t.text),
          const SizedBox(height: 4),
        ],
        if (orgName.isNotEmpty) ...[
          _heroMetaRow(t, 'ORGANISATION', orgName, valueColor: t.lime),
          const SizedBox(height: 4),
        ],
        _heroMetaRow(
          t,
          'STATE / SCOPE',
          '$clientState • ${l10n.assignmentsCountLabel(assignmentCount.toString())}',
          valueColor: t.lime,
        ),
      ],
    ),
  );
}

Widget _heroMetaRow(
  TerminalThemeContext t,
  String label,
  String value, {
  Color? valueColor,
}) {
  return Row(
    children: [
      Text(
        label,
        style: t.mono(
          size: 9.5,
          weight: FontWeight.w700,
          color: t.muted,
          letterSpacing: 0.7,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w700,
            color: valueColor ?? t.text,
          ),
        ),
      ),
    ],
  );
}

Widget _buildPricingKpiRow(
  TerminalThemeContext t,
  List<Map<String, dynamic>> items,
) {
  final overrideCount = items.where((i) {
    final s = (i['priceSource'] ?? '').toString().toLowerCase();
    return s.contains('client') || s == 'organization';
  }).length;
  final aboveCapCount = items.where((i) => i['exceedsCap'] == true).length;

  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'ITEMS',
            value: items.length.toString(),
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'OVERRIDES',
            value: overrideCount.toString(),
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'ABOVE CAP',
            value: aboveCapCount.toString(),
            accent: aboveCapCount > 0 ? t.error : t.line,
            valueColor: aboveCapCount > 0 ? t.error : t.muted,
          ),
        ),
      ],
    ),
  );
}

class _TerminalSupportItemRateCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final String Function(String) getPriceSourceLabel;
  final Color Function(String) getPriceSourceColor;

  const _TerminalSupportItemRateCard({
    required this.item,
    required this.onEdit,
    required this.getPriceSourceLabel,
    required this.getPriceSourceColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    final itemNumber = item['itemNumber'] as String;
    final itemName = item['itemName'] as String? ?? 'Support Item';
    final currentPrice = (item['currentPrice'] as num?)?.toDouble() ?? 0.0;
    final priceSource = (item['priceSource'] as String?) ?? 'missing';
    final ndisPriceCap = (item['ndisPriceCap'] as num?)?.toDouble();
    final orgPrice = (item['orgPrice'] as num?)?.toDouble();
    final exceedsCap = item['exceedsCap'] == true;

    final normalizedSource = priceSource.toLowerCase();
    final isClientOverride = normalizedSource.contains('client');
    final isOrgOverride = normalizedSource == 'organization';

    final Color stripeColor = exceedsCap
        ? t.error
        : (isClientOverride
              ? t.lime
              : (isOrgOverride ? t.cobalt : t.line));

    final String badgeText;
    final Color badgeColor;
    if (exceedsCap && ndisPriceCap != null && ndisPriceCap > 0) {
      final pct = ((currentPrice - ndisPriceCap) / ndisPriceCap) * 100;
      badgeText = '+${pct.toStringAsFixed(1)}% OVER CAP';
      badgeColor = t.error;
    } else if (isClientOverride && ndisPriceCap != null && ndisPriceCap > 0) {
      final pct = ((currentPrice - ndisPriceCap) / ndisPriceCap) * 100;
      badgeText =
          '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}% VS CAP';
      badgeColor = t.lime;
    } else if (isOrgOverride) {
      badgeText = 'ORG RATE';
      badgeColor = t.cobalt;
    } else {
      badgeText = getPriceSourceLabel(priceSource).toUpperCase();
      badgeColor = getPriceSourceColor(priceSource);
    }

    final stdCapText = ndisPriceCap != null
        ? '\$${ndisPriceCap.toStringAsFixed(2)}'
        : l10n.notAvailableLabel;
    final orgRateText = isOrgOverride
        ? '\$${currentPrice.toStringAsFixed(2)}'
        : (orgPrice != null && orgPrice > 0
              ? '\$${orgPrice.toStringAsFixed(2)}'
              : (ndisPriceCap != null
                    ? '\$${ndisPriceCap.toStringAsFixed(2)}'
                    : '—'));
    final clientOvrText = isClientOverride
        ? '\$${currentPrice.toStringAsFixed(2)}'
        : '—';

    return TerminalPanel(
      color: t.card,
      borderColor: exceedsCap ? t.error : t.line,
      borderWidth: 1.5,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          itemNumber,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: stripeColor == t.line ? t.text : stripeColor,
                          ),
                        ),
                        TerminalStatusChip(
                          label: badgeText,
                          color: badgeColor,
                          fontSize: 8.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      itemName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onEdit,
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Icon(Icons.edit_outlined, size: 17, color: t.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _rateCell(t, 'STD CAP', stdCapText, t.text),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateCell(
                  t,
                  'ORG RATE',
                  orgRateText,
                  isOrgOverride ? t.cobalt : t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateCell(
                  t,
                  'CLIENT OVR',
                  clientOvrText,
                  exceedsCap
                      ? t.error
                      : (isClientOverride ? t.lime : t.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rateCell(
    TerminalThemeContext t,
    String label,
    String value,
    Color valueColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(
            size: 8.5,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t
              .mono(size: 12.5, weight: FontWeight.w800, color: valueColor)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

Future<List<Map<String, dynamic>>> _fetchClientSupportItems({
  required ApiMethod apiMethod,
  required String organizationId,
  required Map<String, dynamic> clientData,
  required bool fallbackToCapWhenZero,
}) async {
  final clientId = clientData['clientId'] as String;
  final clientState = clientData['clientState'] as String? ?? 'NSW';
  final assignments = clientData['assignments'] as List<Map<String, dynamic>>;

  final Map<String, Map<String, dynamic>> uniqueItems = {};

  for (final assignment in assignments) {
    final schedule = assignment['schedule'] as List<dynamic>? ?? [];
    for (final scheduleItem in schedule) {
      if (scheduleItem is Map<String, dynamic>) {
        final ndisItem = scheduleItem['ndisItem'] as Map<String, dynamic>?;
        if (ndisItem != null) {
          final itemNumber = ndisItem['itemNumber'] as String? ?? '';
          final itemName = ndisItem['itemName'] as String? ?? '';
          if (itemNumber.isNotEmpty && !uniqueItems.containsKey(itemNumber)) {
            uniqueItems[itemNumber] = {
              'itemNumber': itemNumber,
              'itemName': itemName,
            };
          }
        }
      }
    }
  }

  final List<Map<String, dynamic>> itemsWithPricing = [];

  double? asCap(dynamic value) {
    if (value is num && value > 0) return value.toDouble();
    return null;
  }

  for (final entry in uniqueItems.entries) {
    final itemNumber = entry.key;
    final itemData = entry.value;

    final pricingData = await apiMethod.getPricingLookup(
      organizationId,
      itemNumber,
      clientId: clientId,
    );

    final supportItemDetails = await apiMethod.getSupportItemDetails(
      itemNumber,
    );

    double currentPrice = 0.0;
    double? orgPrice;
    String priceSource = 'missing';

    if (pricingData != null) {
      final customPrice = (pricingData['customPrice'] as num?)?.toDouble();
      final price = (pricingData['price'] as num?)?.toDouble();
      orgPrice =
          asCap(pricingData['organizationPrice']) ??
          asCap(pricingData['orgPrice']) ??
          asCap(pricingData['fallbackBaseRate']);
      priceSource = pricingData['source']?.toString() ?? 'unknown';

      currentPrice = (customPrice != null && customPrice > 0)
          ? customPrice
          : (price ?? 0.0);
    }

    double? ndisPriceCap;
    String? priceCapType;

    if (supportItemDetails != null &&
        supportItemDetails['priceCaps'] != null) {
      final priceCaps =
          supportItemDetails['priceCaps'] as Map<String, dynamic>;

      ndisPriceCap ??= asCap(priceCaps['national']);
      if (ndisPriceCap != null) priceCapType = 'national';
      ndisPriceCap ??= asCap(priceCaps['remote']);
      if (ndisPriceCap != null && priceCapType == null) {
        priceCapType = 'remote';
      }

      if (ndisPriceCap == null &&
          priceCaps['standard'] != null &&
          priceCaps['standard'] is Map) {
        final standardCaps = priceCaps['standard'] as Map<String, dynamic>;
        if (standardCaps[clientState] != null) {
          ndisPriceCap = (standardCaps[clientState] as num).toDouble();
          priceCapType = 'standard';
        }
      }

      if (ndisPriceCap == null && priceCaps['highIntensity'] != null) {
        final hiCaps = priceCaps['highIntensity'] as Map<String, dynamic>;
        if (hiCaps[clientState] != null) {
          ndisPriceCap = (hiCaps[clientState] as num).toDouble();
          priceCapType = 'highIntensity';
        }
      }
    }

    if (fallbackToCapWhenZero && currentPrice == 0.0 && ndisPriceCap != null) {
      currentPrice = ndisPriceCap;
    }

    final exceedsCap = ndisPriceCap != null && currentPrice > ndisPriceCap;

    itemsWithPricing.add({
      'itemNumber': itemNumber,
      'itemName': itemData['itemName'],
      'currentPrice': currentPrice,
      'orgPrice': orgPrice,
      'priceSource': priceSource,
      'ndisPriceCap': ndisPriceCap,
      'priceCapType': priceCapType,
      'exceedsCap': exceedsCap,
      'clientState': clientState,
    });
  }

  itemsWithPricing.sort(
    (a, b) => (a['itemNumber'] as String).compareTo(b['itemNumber'] as String),
  );

  return itemsWithPricing;
}

class _ClientPricingDetailPage extends ConsumerStatefulWidget {
  final Map<String, dynamic> clientData;
  final String organizationId;
  final String Function(String) getPriceSourceLabel;
  final Color Function(String) getPriceSourceColor;

  const _ClientPricingDetailPage({
    required this.clientData,
    required this.organizationId,
    required this.getPriceSourceLabel,
    required this.getPriceSourceColor,
  });

  @override
  ConsumerState<_ClientPricingDetailPage> createState() =>
      _ClientPricingDetailPageState();
}

class _ClientPricingDetailPageState
    extends ConsumerState<_ClientPricingDetailPage> {
  late final ApiMethod _apiMethod;
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);

    try {
      final items = await _fetchClientSupportItems(
        apiMethod: _apiMethod,
        organizationId: widget.organizationId,
        clientData: widget.clientData,
        fallbackToCapWhenZero: true,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _navigateToPriceOverride() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PriceOverrideView(
          clientId: widget.clientData['clientId'] ?? '',
          organizationId: widget.organizationId,
          clientAssignments:
              widget.clientData['assignments'] as List<Map<String, dynamic>>,
        ),
      ),
    ).then((_) {
      if (mounted) _loadItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.clientPricingReviewTitle,
        centerTitle: false,
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: t.onPrimary,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Text(
                'NDIS // 25-26',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: t.lime,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
            onPressed: _loadItems,
            tooltip: l10n.refreshAction,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : RefreshIndicator(
              onRefresh: _loadItems,
              color: t.lime,
              backgroundColor: t.panel,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
                children: [
                  _buildClientHeroBanner(
                    t: t,
                    l10n: l10n,
                    clientData: widget.clientData,
                  ),
                  const SizedBox(height: 12),
                  _buildPricingKpiRow(t, _items),
                  const SizedBox(height: 16),
                  TerminalSectionBar(
                    title: '01 // SUPPORT ITEM RATES',
                    trailing: '${_items.length} ITEMS',
                    accent: t.lime,
                  ),
                  const SizedBox(height: 10),
                  if (_items.isEmpty)
                    TerminalPanel(
                      color: t.panel,
                      borderColor: t.line,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            color: t.muted,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.noSupportItemsTitle.toUpperCase(),
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.noItemsFoundForClientDesc,
                            textAlign: TextAlign.center,
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < _items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _TerminalSupportItemRateCard(
                        item: _items[i],
                        onEdit: _navigateToPriceOverride,
                        getPriceSourceLabel: widget.getPriceSourceLabel,
                        getPriceSourceColor: widget.getPriceSourceColor,
                      ),
                    ],
                ],
              ),
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.editPricesAction,
          icon: Icons.edit_outlined,
          onPressed: _navigateToPriceOverride,
        ),
      ),
    );
  }
}
