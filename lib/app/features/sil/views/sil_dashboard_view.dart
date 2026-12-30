import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/Appointment/views/select_employee_view.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/utils/roc_invoice_idempotency.dart';
import 'package:carenest/app/features/sil/viewmodels/sil_viewmodels.dart';
import 'package:carenest/app/features/sil/views/sil_agreements_tab.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Never exposes raw emails or database IDs for people.
String _safePatientName(Patient? client) {
  if (client == null) return 'Participant';
  final first = client.clientFirstName?.trim() ?? '';
  final last = client.clientLastName?.trim() ?? '';
  if (first.isNotEmpty || last.isNotEmpty) {
    return [first, last].where((s) => s.isNotEmpty).join(' ');
  }
  final name = client.clientName?.trim() ?? '';
  if (name.isNotEmpty && !name.contains('@')) return name;
  return 'Participant';
}

Color _ratioColor(TerminalThemeContext t, int staff, int participants) {
  final safeStaff = staff > 0 ? staff : 1;
  final ratio = participants / safeStaff;
  if (ratio >= 2.5) return t.orange;
  if (ratio >= 1.5) return t.cobalt;
  return t.lime;
}

/// SIL management hub styled in Dark Kinetic Terminal:
/// Properties · Quotes · Rosters of Care · Ratio Rules · Agreements.
class SILDashboardView extends ConsumerStatefulWidget {
  const SILDashboardView({super.key});

  @override
  ConsumerState<SILDashboardView> createState() => _SILDashboardViewState();
}

class _SILDashboardViewState extends ConsumerState<SILDashboardView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 5,
    vsync: this,
  );
  List<Patient> _clients = const [];
  bool _clientsLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(silPropertiesViewModelProvider.notifier).load();
      ref.read(silQuoteViewModelProvider.notifier).load();
      ref.read(silServiceAgreementsViewModelProvider.notifier).load();
      _loadClients();
    });
  }

  Future<void> _loadClients() async {
    setState(() => _clientsLoading = true);
    try {
      final api = ref.read(app_providers.apiMethodProvider);
      final clients = await api.fetchClientData();
      if (mounted) setState(() => _clients = clients);
    } catch (_) {
      // Client list is only needed for create dialogs; ignore failures.
    } finally {
      if (mounted) setState(() => _clientsLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final bg = t.lime;
    final fg = t.onPrimary;
    final overlay = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(
          l10n.silManagement.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.display(
            size: 17,
            weight: FontWeight.w800,
            color: fg,
            letterSpacing: 0.7,
          ),
        ),
        centerTitle: false,
        backgroundColor: bg,
        foregroundColor: fg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlay,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: t.line, width: 2)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  'NDIS // SIL',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(
                top: BorderSide(color: t.line, width: 2),
                bottom: BorderSide(color: t.line, width: 1),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: false,
              dividerColor: Colors.transparent,
              labelPadding: const EdgeInsets.symmetric(horizontal: 2),
              labelColor: t.onPrimary,
              unselectedLabelColor: t.muted,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(color: t.lime),
              labelStyle: t.mono(
                size: 10,
                weight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
              unselectedLabelStyle: t.mono(
                size: 10,
                weight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
              tabs: [
                for (final label in [
                  l10n.silTabProperties,
                  l10n.silTabQuotes,
                  l10n.silTabRostersOfCare,
                  l10n.silTabRatioRules,
                  l10n.silTabAgreements,
                ])
                  Tab(
                    height: 44,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(label.toUpperCase(), maxLines: 1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PropertiesTab(clients: _clients),
          _QuotesTab(clients: _clients, clientsLoading: _clientsLoading),
          _RostersOfCareTab(clients: _clients),
          const _RatioRulesTab(),
          SilAgreementsTab(clients: _clients),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Properties
// ---------------------------------------------------------------------------

class _PropertiesTab extends ConsumerWidget {
  const _PropertiesTab({required this.clients});
  final List<Patient> clients;

  String _locationLabel(SILProperty property) {
    final addr = property.address;
    if (addr != null) {
      final parts = [
        addr.suburb.trim(),
        addr.state.trim(),
        addr.postcode.trim(),
      ].where((s) => s.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' ').toUpperCase();
    }
    return property.propertyType.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(silPropertiesViewModelProvider);
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);

    final totalBeds = state.properties.fold<int>(
      0,
      (sum, p) => sum + (p.rooms.isNotEmpty ? p.rooms.length : p.maxOccupancy),
    );
    final occupiedBeds = state.properties.fold<int>(
      0,
      (sum, p) => sum + p.rooms.where((r) => !r.vacant).length,
    );
    final occupancyPct = totalBeds > 0
        ? ((occupiedBeds / totalBeds) * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'PROPERTIES',
                    value: state.properties.length.toString().padLeft(2, '0'),
                    accent: t.line,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'BEDS',
                    value: totalBeds.toString().padLeft(2, '0'),
                    accent: t.line,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: t.lime, width: 1),
                    ),
                    child: TerminalKpiTile(
                      label: 'OCCUPANCY %',
                      value: '$occupancyPct%',
                      accent: t.lime,
                      valueColor: t.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'ACTIVE ROSTER OF CARE // ${state.properties.length.toString().padLeft(2, '0')} SHOWN',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'LIVE TELEMETRY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.isLoading && state.properties.isEmpty
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : state.properties.isEmpty
                ? _EmptyState(
                    icon: Icons.home_work_outlined,
                    message: l10n.silNoProperties,
                  )
                : RefreshIndicator(
                    color: t.lime,
                    backgroundColor: t.panel,
                    onRefresh: () => ref
                        .read(silPropertiesViewModelProvider.notifier)
                        .load(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                      itemCount: state.properties.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final property = state.properties[index];
                        final beds = property.rooms.isNotEmpty
                            ? property.rooms.length
                            : property.maxOccupancy;
                        final occupied = property.rooms
                            .where((r) => !r.vacant)
                            .length;
                        final vacant = (beds - occupied).clamp(0, beds);
                        final hasVacancy = vacant > 0 && property.active;
                        final accent = !property.active
                            ? t.error
                            : hasVacancy
                            ? t.orange
                            : t.lime;
                        final ratio = beds > 0
                            ? (occupied / beds).clamp(0.0, 1.0)
                            : 0.0;
                        final designLabel = property.silDesignCategory
                            .replaceAll('_', ' ')
                            .toUpperCase();
                        final statusTag = !property.active
                            ? l10n.silStatusInactive.toUpperCase()
                            : hasVacancy
                            ? 'VACANCY // $vacant OPEN'
                            : 'ACTIVE // $designLabel';

                        return InkWell(
                          onTap: () => Navigator.of(context).pushNamed(
                            Routes.silPropertyDetail,
                            arguments: {
                              'propertyId': property.id,
                              'propertyName': property.name,
                            },
                          ),
                          child: TerminalPanel(
                            color: t.card,
                            borderColor: !property.active
                                ? t.error
                                : hasVacancy
                                ? t.orange
                                : t.line,
                            borderWidth: 1.5,
                            stripeColor: accent,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        property.name.toUpperCase(),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.display(
                                          size: 16.5,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: TerminalStatusChip(
                                        label: statusTag,
                                        color: accent,
                                        showLed: true,
                                        fontSize: 8.5,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _locationLabel(property),
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w600,
                                    color: t.muted,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Divider(color: t.line, height: 1, thickness: 1),
                                const SizedBox(height: 8),
                                Text(
                                  'DESIGN',
                                  style: t.mono(
                                    size: 9,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${property.propertyType.replaceAll('_', ' ')} · ${l10n.silRoomsCount(property.rooms.length)}',
                                  style: t.display(
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                    color: t.text,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'BED CAPACITY',
                                        style: t.mono(
                                          size: 9.5,
                                          weight: FontWeight.w700,
                                          color: t.muted,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$occupied / $beds BEDS',
                                      style: t
                                          .mono(
                                            size: 10.5,
                                            weight: FontWeight.w800,
                                            color: accent,
                                          )
                                          .copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                TerminalProgressBar(
                                  value: ratio,
                                  color: accent,
                                  height: 6,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: t.lime,
        foregroundColor: t.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(l10n.silPropertyFABLabel),
        onPressed: () => _showCreatePropertyDialog(context, ref),
      ),
    );
  }

  Future<void> _showCreatePropertyDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController();
    final roomsController = TextEditingController(text: '1');
    final addressLine1Controller = TextEditingController();
    final addressSuburbController = TextEditingController();
    final addressPostcodeController = TextEditingController();
    String addressState = 'NSW';
    String propertyType = 'house';
    String designCategory = 'basic';

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => BauhausDialog(
          tone: BauhausDialogTone.info,
          icon: Icons.home_work_outlined,
          title: Text(l10n.silNewProperty),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BauhausTextField(
                controller: nameController,
                label: l10n.silPropertyName,
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausDropdownField<String>(
                label: l10n.silPropertyType,
                initialValue: propertyType,
                items:
                    const [
                          'house',
                          'townhouse',
                          'apartment',
                          'group_home',
                          'other',
                        ]
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                onChanged: (v) => setState(() => propertyType = v ?? 'house'),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausDropdownField<String>(
                label: l10n.silDesignCategory,
                initialValue: designCategory,
                items:
                    const [
                          'basic',
                          'basic_vacancy',
                          'improved_liveability',
                          'robust',
                          'fully_accessible',
                          'high_physical_support',
                          'high_intensity_ventilation',
                          'custom',
                        ]
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                onChanged: (v) => setState(() => designCategory = v ?? 'basic'),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                controller: roomsController,
                keyboardType: TextInputType.number,
                label: l10n.silNumberOfRooms,
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                controller: addressLine1Controller,
                label: l10n.silAddressLine1,
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                controller: addressSuburbController,
                label: l10n.silAddressSuburb,
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausDropdownField<String>(
                label: l10n.silAddressState,
                initialValue: addressState,
                items:
                    const ['NSW', 'VIC', 'QLD', 'WA', 'SA', 'TAS', 'NT', 'ACT']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                onChanged: (v) => setState(() => addressState = v ?? 'NSW'),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                controller: addressPostcodeController,
                keyboardType: TextInputType.number,
                label: l10n.silAddressPostcode,
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancel,
              variant: BauhausActionVariant.ghost,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            BauhausActionButton(
              text: l10n.silCreate,
              onPressed: () async {
                final roomCount =
                    int.tryParse(roomsController.text.trim()) ?? 1;
                final rooms = List.generate(
                  roomCount,
                  (i) => {'roomId': 'room-${i + 1}', 'label': 'Room ${i + 1}'},
                );
                final ok = await ref
                    .read(silPropertiesViewModelProvider.notifier)
                    .createProperty({
                      'name': nameController.text.trim(),
                      'propertyType': propertyType,
                      'silDesignCategory': designCategory,
                      'rooms': rooms,
                      'bedrooms': roomCount,
                      'maxOccupancy': roomCount,
                      'address': {
                        'line1': addressLine1Controller.text.trim(),
                        'line2': '',
                        'suburb': addressSuburbController.text.trim(),
                        'state': addressState,
                        'postcode': addressPostcodeController.text.trim(),
                        'country': 'Australia',
                      },
                    });
                if (dialogContext.mounted) Navigator.of(dialogContext).pop(ok);
              },
            ),
          ],
        ),
      ),
    );

    if (created != true && context.mounted) {
      final error = ref.read(silPropertiesViewModelProvider).error;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Quotes
// ---------------------------------------------------------------------------

class _QuotesTab extends ConsumerWidget {
  const _QuotesTab({required this.clients, required this.clientsLoading});
  final List<Patient> clients;
  final bool clientsLoading;

  String _quoteClientLabel(SILQuote quote) {
    for (final client in clients) {
      if (client.id != null && client.id == quote.clientId) {
        return _safePatientName(client);
      }
    }
    return 'Participant';
  }

  Color _quoteAccent(TerminalThemeContext t, String status) {
    return switch (status) {
      'accepted' => t.lime,
      'sent' => t.cobalt,
      'draft' => t.orange,
      'rejected' || 'expired' => t.error,
      _ => t.muted,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(silQuoteViewModelProvider);
    final propertyState = ref.watch(silPropertiesViewModelProvider);
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);

    final acceptedCount = state.quotes
        .where((q) => q.status == 'accepted')
        .length;
    final weeklySum = state.quotes.fold<double>(
      0,
      (sum, q) => sum + q.totals.weeklyAmount,
    );

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'QUOTES',
                    value: state.quotes.length.toString().padLeft(2, '0'),
                    accent: t.line,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'ACCEPTED',
                    value: acceptedCount.toString().padLeft(2, '0'),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'WEEKLY EST',
                    value: '\$${weeklySum.toStringAsFixed(0)}',
                    accent: t.cobalt,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SIL QUOTES // ${state.quotes.length.toString().padLeft(2, '0')} SHOWN',
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                Text(
                  'LIVE TELEMETRY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.isLoading && state.quotes.isEmpty
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : state.quotes.isEmpty
                ? _EmptyState(
                    icon: Icons.request_quote_outlined,
                    message: l10n.silNoQuotes,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                    itemCount: state.quotes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final quote = state.quotes[index];
                      String? propertyName;
                      for (final p in propertyState.properties) {
                        if (p.id == quote.propertyId) {
                          propertyName = p.name;
                          break;
                        }
                      }
                      final clientLabel = _quoteClientLabel(quote);
                      final accent = _quoteAccent(t, quote.status);
                      return TerminalPanel(
                        color: t.card,
                        borderColor: t.line,
                        stripeColor: accent,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                TerminalMonogramTile(
                                  name: clientLabel,
                                  accent: accent,
                                  filled: accent == t.cobalt,
                                  size: 38,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        clientLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.display(
                                          size: 15,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${propertyName ?? l10n.silQuoteNoProperty} · ${quote.fundingType.replaceAll('_', ' ').toUpperCase()}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.mono(
                                          size: 9.5,
                                          weight: FontWeight.w600,
                                          color: t.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                TerminalStatusChip(
                                  label: quote.status,
                                  color: accent,
                                  filled: accent == t.cobalt,
                                  fontSize: 8.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                                _QuoteActions(quote: quote),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(color: t.line, height: 1, thickness: 1),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.silWeeklyShort(
                                      quote.totals.weeklyAmount.toStringAsFixed(
                                        2,
                                      ),
                                    ),
                                    style: t
                                        .mono(
                                          size: 11,
                                          weight: FontWeight.w800,
                                          color:
                                              accent == t.cobalt && !t.isLight
                                              ? const Color(0xFF6B8FFF)
                                              : accent,
                                        )
                                        .copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ),
                                Text(
                                  '${quote.lines.length} LINE${quote.lines.length == 1 ? '' : 'S'}',
                                  style: t
                                      .mono(
                                        size: 9.5,
                                        weight: FontWeight.w700,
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
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: t.lime,
        foregroundColor: t.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(l10n.silQuoteFABLabel),
        onPressed: clientsLoading || clients.isEmpty
            ? null
            : () => _showCreateQuoteDialog(context, ref),
      ),
    );
  }

  Future<void> _showCreateQuoteDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    String? clientId = clients.first.id;
    String fundingType = 'plan_managed';
    final lines = <_QuoteLineDraft>[_QuoteLineDraft()];

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => BauhausDialog(
          tone: BauhausDialogTone.info,
          icon: Icons.request_quote_outlined,
          title: Text(l10n.silNewQuote),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BauhausDropdownField<String>(
                label: l10n.client,
                initialValue: clientId,
                items: clients
                    .where((c) => c.id != null)
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(_safePatientName(c)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => clientId = v),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausDropdownField<String>(
                label: l10n.silFundingType,
                initialValue: fundingType,
                items: const ['ndia_managed', 'plan_managed', 'self_managed']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => fundingType = v ?? 'plan_managed'),
              ),
              const SizedBox(height: BauhausDesign.space3),
              for (var li = 0; li < lines.length; li++)
                _QuoteLineEditor(
                  line: lines[li],
                  index: li,
                  canRemove: lines.length > 1,
                  onRemove: () => setState(() => lines.removeAt(li)),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: BauhausActionButton(
                  text: l10n.silAddQuoteLine,
                  icon: Icons.add,
                  isSmall: true,
                  isOutlined: true,
                  onPressed: () => setState(() => lines.add(_QuoteLineDraft())),
                ),
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancel,
              variant: BauhausActionVariant.ghost,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            BauhausActionButton(
              text: l10n.silCreate,
              onPressed: () async {
                final quote = await ref
                    .read(silQuoteViewModelProvider.notifier)
                    .create({
                      'clientId': clientId,
                      'fundingType': fundingType,
                      'lines': [
                        for (final line in lines)
                          if (line.supportController.text.trim().isNotEmpty)
                            {
                              'supportNumber': line.supportController.text
                                  .trim(),
                              'hoursPerWeek':
                                  double.tryParse(
                                    line.hoursController.text.trim(),
                                  ) ??
                                  0,
                              'unitPrice':
                                  double.tryParse(
                                    line.priceController.text.trim(),
                                  ) ??
                                  0,
                              'days': line.selectedDays.toList(),
                              'startTime': _QuoteLineDraft.fmt(line.startTime),
                              'endTime': _QuoteLineDraft.fmt(line.endTime),
                            },
                      ],
                    });
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(quote != null);
                }
              },
            ),
          ],
        ),
      ),
    );

    if (created != true && context.mounted) {
      final error = ref.read(silQuoteViewModelProvider).error;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }
}

class _QuoteActions extends ConsumerWidget {
  const _QuoteActions({required this.quote});
  final SILQuote quote;

  Future<void> _showAcceptanceDialog(
    BuildContext context,
    WidgetRef ref,
    SILQuote quote,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController();
    final boardCtrl = TextEditingController();
    String selectedRole = 'participant';
    bool confirmed = false;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => BauhausDialog(
          tone: BauhausDialogTone.primary,
          icon: Icons.draw_outlined,
          title: Text(l10n.silQuoteAcceptAction),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.silSignIntro,
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                key: const ValueKey('sil_quote_signatory_name_field'),
                controller: nameCtrl,
                label: l10n.silSignatoryName,
                hintText: l10n.silSignatoryNameHint,
                onChanged: (_) => setDialogState(() {}),
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausDropdownField<String>(
                key: const ValueKey('sil_quote_signatory_role_dropdown'),
                label: l10n.silSignatoryRole,
                initialValue: selectedRole,
                items: [
                  DropdownMenuItem(
                    value: 'participant',
                    child: Text(l10n.silRoleParticipant),
                  ),
                  DropdownMenuItem(
                    value: 'guardian',
                    child: Text(l10n.silRoleGuardian),
                  ),
                  DropdownMenuItem(
                    value: 'plan_manager',
                    child: Text(l10n.silRolePlanManager),
                  ),
                  DropdownMenuItem(
                    value: 'provider',
                    child: Text(l10n.silRoleProviderRep),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedRole = val);
                  }
                },
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                key: const ValueKey('sil_quote_board_lodging_field'),
                controller: boardCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                label: l10n.silBoardLodgingLabel,
                hintText: l10n.silBoardLodgingHint,
              ),
              const SizedBox(height: BauhausDesign.space2),
              BauhausCheckboxTile(
                key: const ValueKey('sil_quote_consent_checkbox'),
                value: confirmed,
                onChanged: (val) => setDialogState(() => confirmed = val),
                label: l10n.silDigitalConsentConfirm,
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancel,
              variant: BauhausActionVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            BauhausActionButton(
              key: const ValueKey('sil_quote_sign_accept_button'),
              text: l10n.silSignAndAccept,
              onPressed: (confirmed && nameCtrl.text.trim().isNotEmpty)
                  ? () => Navigator.of(ctx).pop(true)
                  : null,
            ),
          ],
        ),
      ),
    );

    if (accepted != true || !context.mounted) return;

    final notifier = ref.read(silQuoteViewModelProvider.notifier);
    final ok = await notifier.accept(
      quote.id,
      signedBy: nameCtrl.text.trim(),
      signatoryRole: selectedRole,
      signatureData:
          'e-signed_${nameCtrl.text.trim()}_${DateTime.now().millisecondsSinceEpoch}',
      boardAndLodgingWeekly: double.tryParse(boardCtrl.text.trim()),
    );

    if (context.mounted) {
      final error = ref.read(silQuoteViewModelProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? l10n.silQuoteAcceptedServiceAgreement
                : (error ?? l10n.silQuoteNotAccepted),
          ),
          backgroundColor: ok ? null : Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    return PopupMenuButton<String>(
      color: t.panel,
      icon: Icon(Icons.more_vert, color: t.muted, size: 19),
      onSelected: (action) async {
        final notifier = ref.read(silQuoteViewModelProvider.notifier);
        if (action == 'accept') {
          await _showAcceptanceDialog(context, ref, quote, l10n);
        } else if (action == 'convert') {
          final roc = await notifier.convert(quote.id);
          if (roc != null && context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.silConvertedToRoC)));
          }
        } else if (action == 'email') {
          await _emailClient(context, ref, l10n);
        }
      },
      itemBuilder: (context) => [
        if (quote.status == 'sent' || quote.status == 'draft')
          PopupMenuItem(
            value: 'accept',
            child: Text(l10n.silQuoteAcceptAction),
          ),
        if (quote.status == 'accepted')
          PopupMenuItem(
            value: 'convert',
            child: Text(l10n.silQuoteConvertAction),
          ),
        if (quote.status == 'sent' || quote.status == 'accepted')
          PopupMenuItem(value: 'email', child: Text(l10n.silEmailClientAction)),
      ],
    );
  }

  Future<void> _emailClient(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.email_outlined,
        title: Text(l10n.silEmailClientAction),
        content: Text(l10n.silEmailClientConfirm),
        actions: [
          BauhausActionButton(
            text: l10n.cancel,
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          BauhausActionButton(
            text: l10n.silEmailClientAction,
            icon: Icons.send_outlined,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    try {
      final to = await ref
          .read(silRepositoryProvider)
          .emailQuoteToClient(quote.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silEmailClientSent(to))));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(silErrorMessage(e))));
    }
  }
}

// ---------------------------------------------------------------------------
// Rosters of care
// ---------------------------------------------------------------------------

class _RostersOfCareTab extends ConsumerStatefulWidget {
  const _RostersOfCareTab({required this.clients});

  final List<Patient> clients;

  @override
  ConsumerState<_RostersOfCareTab> createState() => _RostersOfCareTabState();
}

class _RostersOfCareTabState extends ConsumerState<_RostersOfCareTab> {
  List<SILRosterOfCare> _rosters = const [];
  bool _loading = true;
  bool _invoicing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(silRepositoryProvider);
      final rosters = await repo.getRostersOfCare();
      if (mounted) setState(() => _rosters = rosters);
    } catch (_) {
      if (mounted) setState(() => _rosters = const []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Never falls back to a raw database ID for a participant.
  String _clientLabel(SILRosterOfCare roc) {
    for (final client in widget.clients) {
      if (client.id != null && client.id == roc.clientId) {
        return _safePatientName(client);
      }
    }
    return 'Participant';
  }

  String _propertyName(String? propertyId) {
    final fallback = AppLocalizations.of(context)!.silPropertyFallback;
    if (propertyId == null || propertyId.isEmpty) return fallback;
    final properties = ref.read(silPropertiesViewModelProvider).properties;
    for (final property in properties) {
      if (property.id == propertyId) return property.name;
    }
    return fallback;
  }

  bool _hasPattern(SILRosterOfCare roc) => roc.supports.any(
    (s) => s.days.isNotEmpty && s.startTime.isNotEmpty && s.endTime.isNotEmpty,
  );

  Future<void> _planAndStaff(SILRosterOfCare roc) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (picked == null || !mounted) return;

    final monday = DateTime(
      picked.year,
      picked.month,
      picked.day,
    ).subtract(Duration(days: (picked.weekday + 6) % 7));
    final weekIso = monday.toIso8601String().split('T').first;

    try {
      final repo = ref.read(silRepositoryProvider);
      final result = await repo.materializeRosterOfCareShifts(
        roc.id,
        weekStarting: weekIso,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${l10n.silPlannedShiftsDone(result.created)}'
            '${result.skipped > 0 ? ' · ${l10n.silSkippedShifts(result.skipped)}' : ''}.',
          ),
        ),
      );
      final propertyId = roc.propertyId;
      if (propertyId == null || propertyId.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.silRoCNoProperty)));
        return;
      }
      Navigator.of(context).pushNamed(
        Routes.silRoster,
        arguments: {
          'propertyId': propertyId,
          'propertyName': _propertyName(propertyId),
          'weekStarting': monday.toIso8601String(),
          'autoBuild': true,
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _activateRosterOfCare(SILRosterOfCare roc) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final repo = ref.read(silRepositoryProvider);
      await repo.updateRosterOfCare(roc.id, {'status': 'active'});
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silRoCActivated)));
      _load();
    } on SILConsentRequiredException catch (e) {
      if (!mounted) return;
      _showConsentRequiredDialog(roc, e.message);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _showConsentRequiredDialog(
    SILRosterOfCare roc,
    String errorMessage,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _ConsentBypassDialog(
        errorMessage: errorMessage,
        onBypass: (reason) async {
          try {
            final repo = ref.read(silRepositoryProvider);
            await repo.updateRosterOfCare(roc.id, {
              'status': 'active',
              'bypassConsent': true,
              'bypassReason': reason,
            });
            if (!mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.silBypassDone)));
            _load();
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('$e')));
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    if (_loading) {
      return ColoredBox(
        color: t.bg,
        child: Center(child: CircularProgressIndicator(color: t.lime)),
      );
    }
    if (_rosters.isEmpty) {
      return ColoredBox(
        color: t.bg,
        child: _EmptyState(
          icon: Icons.assignment_outlined,
          message: l10n.silNoRoCs,
        ),
      );
    }

    final activeCount = _rosters
        .where((r) => r.status == 'active' || r.status == 'under_review')
        .length;
    final draftCount = _rosters.where((r) => r.status == 'draft').length;

    return ColoredBox(
      color: t.bg,
      child: RefreshIndicator(
        color: t.lime,
        backgroundColor: t.panel,
        onRefresh: _load,
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'ROSTERS',
                          value: _rosters.length.toString().padLeft(2, '0'),
                          accent: t.line,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'ACTIVE',
                          value: activeCount.toString().padLeft(2, '0'),
                          accent: t.lime,
                          valueColor: t.lime,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'DRAFT',
                          value: draftCount.toString().padLeft(2, '0'),
                          accent: t.orange,
                          valueColor: t.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ROSTERS OF CARE // ${_rosters.length.toString().padLeft(2, '0')} SHOWN',
                          style: t
                              .mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                      Text(
                        'LIVE TELEMETRY',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.lime,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: _rosters.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final roc = _rosters[index];
                      final billable =
                          roc.status == 'active' ||
                          roc.status == 'under_review';
                      final plannable = billable && _hasPattern(roc);
                      final accent = billable
                          ? t.lime
                          : roc.status == 'draft'
                          ? t.orange
                          : t.muted;
                      final clientName = _clientLabel(roc);

                      return TerminalPanel(
                        color: t.card,
                        borderColor: billable ? t.line : accent,
                        stripeColor: accent,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                TerminalMonogramTile(
                                  name: clientName,
                                  accent: accent,
                                  size: 38,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        clientName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.display(
                                          size: 15,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.silRoCSubtitle(
                                          _propertyName(roc.propertyId),
                                          roc.status,
                                          roc.supports.length,
                                          roc.reviewSchedule.cadence,
                                        ),
                                        style: t.mono(
                                          size: 10,
                                          weight: FontWeight.w600,
                                          color: t.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(color: t.line, height: 1, thickness: 1),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: BauhausDesign.space2,
                              runSpacing: BauhausDesign.space2,
                              children: [
                                if (roc.status == 'draft')
                                  BauhausActionButton(
                                    text: l10n.silActivateRoCTooltip,
                                    tooltip: l10n.silActivateRoCTooltip,
                                    icon: Icons.check_circle_outline,
                                    isSmall: true,
                                    isOutlined: true,
                                    onPressed: () => _activateRosterOfCare(roc),
                                  ),
                                BauhausActionButton(
                                  text: plannable
                                      ? l10n.silPlanWeekTooltip
                                      : !billable
                                      ? l10n.silPlanNotBillable
                                      : l10n.silPlanNoPattern,
                                  tooltip: plannable
                                      ? l10n.silPlanWeekTooltip
                                      : !billable
                                      ? l10n.silPlanNotBillable
                                      : l10n.silPlanNoPattern,
                                  icon: Icons.event_available_outlined,
                                  isSmall: true,
                                  isOutlined: true,
                                  onPressed: plannable
                                      ? () => _planAndStaff(roc)
                                      : null,
                                ),
                                BauhausActionButton(
                                  text: l10n.silAssignShiftsTooltip,
                                  tooltip: l10n.silAssignShiftsTooltip,
                                  icon: Icons.schedule_outlined,
                                  isSmall: true,
                                  isOutlined: true,
                                  onPressed: billable
                                      ? () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) => AssignC2E(
                                              silContext: {
                                                'propertyId': roc.propertyId,
                                                'rosterOfCareId': roc.id,
                                              },
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                BauhausActionButton(
                                  text: billable
                                      ? l10n.silGenerateInvoiceTooltip
                                      : l10n.silInvoiceNotBillable,
                                  tooltip: billable
                                      ? l10n.silGenerateInvoiceTooltip
                                      : l10n.silInvoiceNotBillable,
                                  icon: Icons.receipt_long_outlined,
                                  isSmall: true,
                                  isOutlined: true,
                                  onPressed: billable && !_invoicing
                                      ? () => _showInvoiceDialog(roc)
                                      : null,
                                ),
                                BauhausActionButton(
                                  text: l10n.silAmendRoCTooltip,
                                  tooltip: l10n.silAmendRoCTooltip,
                                  icon: Icons.rule_outlined,
                                  isSmall: true,
                                  isOutlined: true,
                                  onPressed: () => _showAmendRoCDialog(roc),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_invoicing)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 2, color: t.lime),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAmendRoCDialog(SILRosterOfCare roc) async {
    final l10n = AppLocalizations.of(context)!;
    final kept = List<SILRocSupport>.from(roc.supports);
    final added = <_QuoteLineDraft>[];
    final noteController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          final dt = TerminalTheme.forContext(dialogContext);
          return BauhausDialog(
            tone: BauhausDialogTone.info,
            icon: Icons.rule_outlined,
            title: Text(l10n.silAmendRoCTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < kept.length; i++)
                  TerminalPanel(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: dt.card,
                    borderColor: dt.line,
                    stripeColor: dt.cobalt,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${kept[i].supportNumber} · '
                                '${kept[i].hoursPerWeek}h/wk',
                                style: dt
                                    .mono(
                                      size: 11,
                                      weight: FontWeight.w800,
                                      color: dt.text,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                              Text(
                                kept[i].supportName,
                                style: dt.mono(size: 10, color: dt.muted),
                              ),
                            ],
                          ),
                        ),
                        BauhausIconButton(
                          icon: Icons.delete_outline,
                          tooltip: l10n.silRemoveQuoteLine,
                          isSmall: true,
                          onPressed: () => setState(() => kept.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                for (var i = 0; i < added.length; i++)
                  _QuoteLineEditor(
                    line: added[i],
                    index: kept.length + i,
                    canRemove: true,
                    onRemove: () => setState(() => added.removeAt(i)),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: BauhausActionButton(
                    text: l10n.silAddQuoteLine,
                    icon: Icons.add,
                    isSmall: true,
                    isOutlined: true,
                    onPressed: () =>
                        setState(() => added.add(_QuoteLineDraft())),
                  ),
                ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausTextField(
                  controller: noteController,
                  label: l10n.silAmendNote,
                ),
              ],
            ),
            actions: [
              BauhausActionButton(
                text: l10n.cancel,
                variant: BauhausActionVariant.ghost,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              BauhausActionButton(
                text: l10n.save,
                onPressed: () async {
                  final note = noteController.text.trim();
                  if (note.isEmpty) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(l10n.silAmendNoteRequired)),
                    );
                    return;
                  }
                  final supports = <Map<String, dynamic>>[
                    for (final s in kept)
                      {
                        'supportNumber': s.supportNumber,
                        'supportName': s.supportName,
                        'shiftType': s.shiftType,
                        'hoursPerWeek': s.hoursPerWeek,
                        'unitPrice': s.unitPrice,
                        'gstCode': s.gstCode,
                        'amount': s.amount,
                        'days': s.days,
                        'startTime': s.startTime,
                        'endTime': s.endTime,
                      },
                    for (final d in added)
                      if (d.supportController.text.trim().isNotEmpty)
                        {
                          'supportNumber': d.supportController.text.trim(),
                          'supportName': '',
                          'shiftType': 'day',
                          'hoursPerWeek':
                              double.tryParse(d.hoursController.text.trim()) ??
                              0,
                          'unitPrice':
                              double.tryParse(d.priceController.text.trim()) ??
                              0,
                          'gstCode': 'P2',
                          'amount':
                              (double.tryParse(d.hoursController.text.trim()) ??
                                  0) *
                              (double.tryParse(d.priceController.text.trim()) ??
                                  0),
                          'days': d.selectedDays.toList(),
                          'startTime': _QuoteLineDraft.fmt(d.startTime),
                          'endTime': _QuoteLineDraft.fmt(d.endTime),
                        },
                  ];
                  final repo = ref.read(silRepositoryProvider);
                  try {
                    await repo.updateRosterOfCare(roc.id, {
                      'supports': supports,
                      'changeNote': note,
                    });
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(
                        dialogContext,
                      ).showSnackBar(SnackBar(content: Text('$e')));
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silAmendDone)));
      _load();
    }
  }

  Future<void> _showInvoiceDialog(SILRosterOfCare roc) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var range = DateTimeRange(
      start: today,
      end: today.add(const Duration(days: 6)),
    );
    DateTime? dueDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          final dt = TerminalTheme.forContext(dialogContext);
          Widget pickerTile({
            required String label,
            required String value,
            required IconData icon,
            required VoidCallback onTap,
          }) {
            return InkWell(
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: dt.card,
                  border: Border.all(color: dt.line, width: 1.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label.toUpperCase(),
                            style: dt.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: dt.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            value,
                            style: dt
                                .mono(
                                  size: 11.5,
                                  weight: FontWeight.w800,
                                  color: dt.text,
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
                    Icon(icon, color: dt.lime, size: 18),
                  ],
                ),
              ),
            );
          }

          return BauhausDialog(
            tone: BauhausDialogTone.primary,
            icon: Icons.receipt_long_outlined,
            title: Text(l10n.silInvoiceDialogTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                pickerTile(
                  label: l10n.silBillingPeriod,
                  value:
                      '${_formatDate(range.start)} → ${_formatDate(range.end)}',
                  icon: Icons.date_range_outlined,
                  onTap: () async {
                    final picked = await showBauhausDateRangePicker(
                      context: dialogContext,
                      initialStart: range.start,
                      initialEnd: range.end,
                      firstDate: DateTime(now.year - 3),
                      lastDate: DateTime(now.year + 3),
                    );
                    if (picked != null) setState(() => range = picked);
                  },
                ),
                pickerTile(
                  label: l10n.silDueDateOptional,
                  value: dueDate == null
                      ? l10n.silDueDateDefault
                      : _formatDate(dueDate!),
                  icon: Icons.event_outlined,
                  onTap: () async {
                    final picked = await showBauhausDatePicker(
                      context: dialogContext,
                      initialDate: dueDate ?? range.end,
                      firstDate: range.start,
                      lastDate: DateTime(now.year + 5),
                    );
                    if (picked != null) setState(() => dueDate = picked);
                  },
                ),
              ],
            ),
            actions: [
              BauhausActionButton(
                text: l10n.cancel,
                variant: BauhausActionVariant.ghost,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              BauhausActionButton(
                text: l10n.generate,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;

    setState(() => _invoicing = true);
    try {
      final idempotencyKey = buildRocInvoiceIdempotencyKey(
        rocId: roc.id,
        from: range.start,
        to: range.end,
      );
      final invoice = await ref
          .read(silRepositoryProvider)
          .invoiceRosterOfCare(
            roc.id,
            from: _formatDate(range.start),
            to: _formatDate(range.end),
            dueDate: dueDate == null ? null : _formatDate(dueDate!),
            idempotencyKey: idempotencyKey,
          );
      if (!mounted) return;
      await _showInvoiceReadyDialog(context, invoice);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.silInvoiceFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _invoicing = false);
    }
  }

  Future<void> _showInvoiceReadyDialog(
    BuildContext context,
    SILRosterOfCareInvoice invoice,
  ) async {
    final invoiceL10n = AppLocalizations.of(context)!;
    final route = invoice.billing;
    final routeLabel = route == null
        ? ''
        : route.isClaim
        ? invoiceL10n.silRouteNdiaClaim
        : route.recipientType == 'plan_manager'
        ? invoiceL10n.silRoutePlanManagerPdf
        : invoiceL10n.silRouteParticipantPdf;
    final replayNote = invoice.isIdempotentReplay == true
        ? ' · ${invoiceL10n.silReplayBadge}'
        : '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.receipt_long_outlined,
        title: Text(invoiceL10n.silInvoiceReadyTitle),
        content: Text(
          '${invoiceL10n.silInvoiceCreated(invoice.invoiceNumber)}$routeLabel$replayNote',
        ),
        actions: [
          BauhausActionButton(
            text: invoiceL10n.close,
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          if (invoice.invoiceId.isNotEmpty) ...[
            BauhausActionButton(
              text: invoiceL10n.silViewAction,
              isOutlined: true,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _openInvoice(invoice.invoiceId);
              },
            ),
            BauhausActionButton(
              key: const ValueKey('sil_invoice_dispatch_button'),
              text: invoiceL10n.silDispatchAction,
              icon: Icons.send_outlined,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _dispatchInvoice(invoice);
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _dispatchInvoice(SILRosterOfCareInvoice invoice) async {
    final dispatchL10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.send_outlined,
        title: Text(
          dispatchL10n.silDispatchConfirmTitle(invoice.invoiceNumber),
        ),
        content: Text(dispatchL10n.silDispatchConfirmBody),
        actions: [
          BauhausActionButton(
            text: dispatchL10n.cancel,
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          BauhausActionButton(
            text: dispatchL10n.silDispatchSend,
            icon: Icons.send_outlined,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await ref
        .read(silRosterOfCareViewModelProvider.notifier)
        .dispatchInvoice(invoice.invoiceId, dispatchMethod: 'email');
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (result == null) {
      final error =
          ref.read(silRosterOfCareViewModelProvider).error ??
          dispatchL10n.silDispatchError;
      messenger.showSnackBar(
        SnackBar(content: Text(dispatchL10n.silDispatchFailed(error))),
      );
      return;
    }
    final emailSent = result['emailSent'];
    final emailError = result['emailError']?.toString().trim() ?? '';
    if (emailSent == false) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: TerminalTheme.warningFor(context),
          content: Text(
            dispatchL10n.silDispatchEmailFailed(
              invoice.invoiceNumber,
              emailError.isNotEmpty
                  ? emailError
                  : dispatchL10n.silDispatchError,
            ),
            style: const TextStyle(color: TerminalTheme.textDark),
          ),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(dispatchL10n.silDispatchSuccess(invoice.invoiceNumber)),
      ),
    );
  }

  void _openInvoice(String invoiceId) {
    final organizationId = ref.read(app_providers.organizationIdProvider) ?? '';
    Navigator.of(context).pushNamed(
      Routes.invoiceDetails,
      arguments: {'invoiceId': invoiceId, 'organizationId': organizationId},
    );
  }

  String _formatDate(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }
}

// ---------------------------------------------------------------------------
// Milestone 4.2 Consent Gate Dialog
// ---------------------------------------------------------------------------

class _ConsentBypassDialog extends StatefulWidget {
  final String errorMessage;
  final ValueChanged<String> onBypass;

  const _ConsentBypassDialog({
    required this.errorMessage,
    required this.onBypass,
  });

  @override
  State<_ConsentBypassDialog> createState() => _ConsentBypassDialogState();
}

class _ConsentBypassDialogState extends State<_ConsentBypassDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    return BauhausDialog(
      tone: BauhausDialogTone.danger,
      icon: Icons.gavel_outlined,
      title: Text(l10n.silConsentRequiredTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalNoticeBanner(message: widget.errorMessage, isError: true),
          const SizedBox(height: 10),
          Text(
            l10n.silConsentRequiredSubtitle,
            style: t.mono(size: 11, color: t.muted, height: 1.35),
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Text(
            l10n.silEmergencyBypass,
            style: t.display(size: 14, weight: FontWeight.w800, color: t.error),
          ),
          const SizedBox(height: 8),
          BauhausTextField(
            controller: _controller,
            hintText: l10n.silBypassReasonHint,
            maxLines: 2,
          ),
        ],
      ),
      actions: [
        BauhausActionButton(
          text: MaterialLocalizations.of(context).cancelButtonLabel,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        BauhausActionButton(
          text: l10n.silEmergencyBypass,
          variant: BauhausActionVariant.danger,
          onPressed: () {
            final reason = _controller.text.trim();
            if (reason.isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.silBypassReasonHint)));
              return;
            }
            Navigator.of(context).pop();
            widget.onBypass(reason);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return BauhausEmptyState(title: message, message: '', icon: icon);
  }
}

// ---------------------------------------------------------------------------
// Create-quote multi-line editor
// ---------------------------------------------------------------------------

class _QuoteLineDraft {
  final supportController = TextEditingController();
  final hoursController = TextEditingController(text: '1');
  final priceController = TextEditingController();
  final selectedDays = <String>{};
  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 15, minute: 0);

  static String fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}

class _QuoteLineEditor extends StatefulWidget {
  const _QuoteLineEditor({
    required this.line,
    required this.index,
    required this.canRemove,
    required this.onRemove,
  });

  final _QuoteLineDraft line;
  final int index;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  State<_QuoteLineEditor> createState() => _QuoteLineEditorState();
}

class _QuoteLineEditorState extends State<_QuoteLineEditor> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final line = widget.line;
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      color: t.card,
      borderColor: t.line,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.silSupportLine} ${widget.index + 1}'.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (widget.canRemove)
                BauhausIconButton(
                  tooltip: l10n.silRemoveQuoteLine,
                  icon: Icons.delete_outline,
                  isSmall: true,
                  onPressed: widget.onRemove,
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          BauhausTextField(
            controller: line.supportController,
            label: l10n.silSupportItemNumber,
            hintText: '01_011_0107_1_1',
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: line.hoursController,
                  label: l10n.silHoursPerWeek,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausTextField(
                  controller: line.priceController,
                  label: l10n.silUnitPrice,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            l10n.silWeeklyPattern,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Wrap(
            spacing: BauhausDesign.space1,
            runSpacing: BauhausDesign.space1,
            children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map(
                  (d) => BauhausChip(
                    label: d,
                    isSmall: true,
                    isSelected: line.selectedDays.contains(d),
                    onTap: () => setState(() {
                      if (!line.selectedDays.remove(d)) {
                        line.selectedDays.add(d);
                      }
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausActionButton(
                  text: l10n.silStart(_QuoteLineDraft.fmt(line.startTime)),
                  icon: Icons.schedule_outlined,
                  isSmall: true,
                  isOutlined: true,
                  onPressed: () async {
                    final picked = await showBauhausTimePicker(
                      context: context,
                      initialTime: line.startTime,
                    );
                    if (picked != null) setState(() => line.startTime = picked);
                  },
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausActionButton(
                  text: l10n.silEnd(_QuoteLineDraft.fmt(line.endTime)),
                  icon: Icons.schedule_outlined,
                  isSmall: true,
                  isOutlined: true,
                  onPressed: () async {
                    final picked = await showBauhausTimePicker(
                      context: context,
                      initialTime: line.endTime,
                    );
                    if (picked != null) setState(() => line.endTime = picked);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ratio rules tab — staffing guardrails per shift type
// ---------------------------------------------------------------------------

class _RatioRulesTab extends ConsumerStatefulWidget {
  const _RatioRulesTab();

  @override
  ConsumerState<_RatioRulesTab> createState() => _RatioRulesTabState();
}

class _RatioRulesTabState extends ConsumerState<_RatioRulesTab> {
  static const _shiftTypes = [
    'day',
    'evening',
    'active_night',
    'sleepover',
    'split',
  ];
  static const _designCategories = [
    'basic',
    'basic_vacancy',
    'improved_liveability',
    'robust',
    'fully_accessible',
    'high_physical_support',
    'high_intensity_ventilation',
    'custom',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(silRatioRulesViewModelProvider.notifier).load();
      ref.read(silPropertiesViewModelProvider.notifier).load();
    });
  }

  Future<void> _openDialog({SILRatioRule? rule}) async {
    final properties = ref.read(silPropertiesViewModelProvider).properties;
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => _RatioRuleDialog(
        rule: rule,
        propertyNames: {for (final p in properties) p.id: p.name},
        shiftTypes: _shiftTypes,
        designCategories: _designCategories,
      ),
    );
    if (body == null || !mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final ok = rule == null
        ? await ref.read(silRatioRulesViewModelProvider.notifier).saveRule(body)
        : await ref
              .read(silRatioRulesViewModelProvider.notifier)
              .saveRule(body, id: rule.id);
    if (!mounted) return;
    final error = ref.read(silRatioRulesViewModelProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (rule == null ? l10n.silRatioCreated : l10n.silRatioUpdated)
              : (error != null ? silErrorMessage(error) : l10n.silActionFailed),
        ),
      ),
    );
  }

  Future<void> _deactivate(SILRatioRule rule) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await ref
        .read(silRatioRulesViewModelProvider.notifier)
        .deactivateRule(rule.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? l10n.silRatioDeactivated : l10n.silActionFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(silRatioRulesViewModelProvider);
    if (state.isLoading && state.rules.isEmpty) {
      return const BauhausLoadingState();
    }
    if (state.error != null && state.rules.isEmpty) {
      return BauhausErrorState(
        title: l10n.silRatioRulesTitle,
        description: state.error,
        onRetry: () => ref.read(silRatioRulesViewModelProvider.notifier).load(),
      );
    }

    final activeCount = state.rules.where((r) => r.isActive).length;
    final inactiveCount = state.rules.length - activeCount;

    return ColoredBox(
      color: t.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'RULES',
                    value: state.rules.length.toString().padLeft(2, '0'),
                    accent: t.line,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'ACTIVE',
                    value: activeCount.toString().padLeft(2, '0'),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'INACTIVE',
                    value: inactiveCount.toString().padLeft(2, '0'),
                    accent: inactiveCount > 0 ? t.error : t.line,
                    valueColor: inactiveCount > 0 ? t.error : t.muted,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'RATIO RULES // ${state.rules.length.toString().padLeft(2, '0')} SHOWN',
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                BauhausActionButton(
                  text: l10n.silRatioRuleNew,
                  icon: Icons.add,
                  isSmall: true,
                  onPressed: () => _openDialog(),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.rules.isEmpty
                ? BauhausEmptyState(
                    title: l10n.silRatioEmpty,
                    message: l10n.silRatioRulesDesc,
                    icon: Icons.balance_outlined,
                    action: BauhausActionButton(
                      text: l10n.silRatioRuleNew,
                      icon: Icons.add,
                      onPressed: () => _openDialog(),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: state.rules.length,
                    itemBuilder: (context, index) {
                      final rule = state.rules[index];
                      final accent = !rule.isActive
                          ? t.error
                          : _ratioColor(
                              t,
                              rule.ratio.staff,
                              rule.ratio.participants,
                            );
                      final ratioBadge =
                          '${rule.ratio.staff}:${rule.ratio.participants}';
                      final applies = <String>[];
                      if (rule.appliesTo.propertyIds.isNotEmpty) {
                        applies.add(
                          '${rule.appliesTo.propertyIds.length} '
                          '${l10n.silRatioProperties}',
                        );
                      }
                      if (rule.appliesTo.designCategories.isNotEmpty) {
                        applies.add(
                          '${rule.appliesTo.designCategories.length} '
                          '${l10n.silRatioDesignCategories}',
                        );
                      }

                      return TerminalPanel(
                        margin: const EdgeInsets.only(bottom: 10),
                        color: t.card,
                        borderColor: rule.isActive ? t.line : t.error,
                        stripeColor: accent,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                TerminalStatusChip(
                                  label: ratioBadge,
                                  color: accent,
                                  filled: accent == t.cobalt || !rule.isActive,
                                  fontSize: 11,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    rule.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.display(
                                      size: 14.5,
                                      weight: FontWeight.w800,
                                      color: t.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                BauhausIconButton(
                                  icon: Icons.edit_outlined,
                                  tooltip: l10n.silRatioRuleEdit,
                                  isSmall: true,
                                  onPressed: () => _openDialog(rule: rule),
                                ),
                                if (rule.isActive) ...[
                                  const SizedBox(width: 6),
                                  BauhausIconButton(
                                    icon: Icons.block_outlined,
                                    tooltip: l10n.silRatioDeactivated,
                                    isSmall: true,
                                    onPressed: () => _deactivate(rule),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            Divider(color: t.line, height: 1, thickness: 1),
                            const SizedBox(height: 8),
                            Text(
                              '${rule.shiftType.replaceAll('_', ' ').toUpperCase()} · '
                              '${rule.ratio.staff} ${l10n.silRatioStaff} : '
                              '${rule.ratio.participants} ${l10n.silRatioParticipants}',
                              style: t
                                  .mono(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: t.text,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${l10n.silRatioMinParticipants}: ${rule.minParticipants} · '
                              '${l10n.silRatioMaxParticipants}: ${rule.maxParticipants == 0 ? '∞' : rule.maxParticipants}',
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
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.silRatioAppliesTo}: ${applies.isNotEmpty ? applies.join(' · ') : l10n.silRatioAny}',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _RatioRuleDialog extends StatefulWidget {
  const _RatioRuleDialog({
    required this.rule,
    required this.propertyNames,
    required this.shiftTypes,
    required this.designCategories,
  });

  final SILRatioRule? rule;
  final Map<String, String> propertyNames;
  final List<String> shiftTypes;
  final List<String> designCategories;

  @override
  State<_RatioRuleDialog> createState() => _RatioRuleDialogState();
}

class _RatioRuleDialogState extends State<_RatioRuleDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _staffCtrl;
  late final TextEditingController _participantsCtrl;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  late String _shiftType;
  late final Set<String> _propertyIds;
  late final Set<String> _categories;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final rule = widget.rule;
    _nameCtrl = TextEditingController(text: rule?.name ?? '');
    _staffCtrl = TextEditingController(
      text: (rule?.ratio.staff ?? 1).toString(),
    );
    _participantsCtrl = TextEditingController(
      text: (rule?.ratio.participants ?? 1).toString(),
    );
    _minCtrl = TextEditingController(
      text: (rule?.minParticipants ?? 1).toString(),
    );
    _maxCtrl = TextEditingController(
      text: (rule?.maxParticipants ?? 0).toString(),
    );
    _shiftType = rule?.shiftType ?? 'day';
    _propertyIds = {...?rule?.appliesTo.propertyIds};
    _categories = {...?rule?.appliesTo.designCategories};
    _isActive = rule?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _staffCtrl.dispose();
    _participantsCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(<String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'ratio': <String, dynamic>{
        'staff': int.tryParse(_staffCtrl.text.trim()) ?? 1,
        'participants': int.tryParse(_participantsCtrl.text.trim()) ?? 1,
      },
      'shiftType': _shiftType,
      'appliesTo': <String, dynamic>{
        'propertyIds': _propertyIds.toList(),
        'silDesignCategories': _categories.toList(),
      },
      'minParticipants': int.tryParse(_minCtrl.text.trim()) ?? 1,
      'maxParticipants': int.tryParse(_maxCtrl.text.trim()) ?? 0,
      'isActive': _isActive,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final canSubmit = _nameCtrl.text.trim().isNotEmpty;
    return BauhausDialog(
      tone: BauhausDialogTone.info,
      icon: Icons.balance_outlined,
      title: Text(
        widget.rule == null ? l10n.silRatioRuleNew : l10n.silRatioRuleEdit,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BauhausTextField(
            controller: _nameCtrl,
            label: l10n.silRatioRuleName,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            l10n.silRatioShiftType,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Wrap(
            spacing: BauhausDesign.space2,
            runSpacing: BauhausDesign.space2,
            children: [
              for (final type in widget.shiftTypes)
                BauhausChip(
                  label: type,
                  isSmall: true,
                  isSelected: _shiftType == type,
                  onTap: () => setState(() => _shiftType = type),
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: _staffCtrl,
                  label: l10n.silRatioStaff,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausTextField(
                  controller: _participantsCtrl,
                  label: l10n.silRatioParticipants,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: _minCtrl,
                  label: l10n.silRatioMinParticipants,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausTextField(
                  controller: _maxCtrl,
                  label: l10n.silRatioMaxParticipants,
                  hintText: l10n.silRatioMaxParticipantsHint,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            l10n.silRatioProperties,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Wrap(
            spacing: BauhausDesign.space2,
            runSpacing: BauhausDesign.space2,
            children: [
              for (final entry in widget.propertyNames.entries)
                BauhausChip(
                  label: entry.value,
                  isSmall: true,
                  isSelected: _propertyIds.contains(entry.key),
                  onTap: () => setState(() {
                    if (_propertyIds.contains(entry.key)) {
                      _propertyIds.remove(entry.key);
                    } else {
                      _propertyIds.add(entry.key);
                    }
                  }),
                ),
              if (widget.propertyNames.isEmpty)
                Text(
                  l10n.silRatioAny,
                  style: t.mono(size: 10.5, color: t.muted),
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            l10n.silRatioDesignCategories,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Wrap(
            spacing: BauhausDesign.space2,
            runSpacing: BauhausDesign.space2,
            children: [
              for (final category in widget.designCategories)
                BauhausChip(
                  label: category,
                  isSmall: true,
                  isSelected: _categories.contains(category),
                  onTap: () => setState(() {
                    if (_categories.contains(category)) {
                      _categories.remove(category);
                    } else {
                      _categories.add(category);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausCheckboxTile(
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
            label: l10n.silRatioActive,
          ),
        ],
      ),
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        BauhausActionButton(
          text: l10n.save,
          onPressed: canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
