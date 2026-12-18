import 'package:carenest/app/features/admin/command_desk/command_desk_launcher.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/command_desk/widgets/command_desk_tile.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/admin_organization_provider.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/utils/command_desk_prefs.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/config/environment.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

/// The admin Command Desk: a full-screen launcher for every admin workflow,
/// grouped into seven domains with a recents strip, domain filter and
/// registry-wide search.
class CommandDeskView extends ConsumerStatefulWidget {
  final String email;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;

  const CommandDeskView({
    super.key,
    required this.email,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
  });

  @override
  ConsumerState<CommandDeskView> createState() => _CommandDeskViewState();
}

class _CommandDeskViewState extends ConsumerState<CommandDeskView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  CommandDeskDomain? _selectedDomain;
  List<CommandDeskItem> _recents = const [];

  late final List<CommandDeskItem> _items = buildCommandDeskItems(
    includeDev: !kReleaseMode && !AppConfig.isProduction,
  );

  CommandDeskLaunchContext get _launchContext => CommandDeskLaunchContext(
    email: widget.email,
    organizationId: widget.organizationId,
    organizationName: widget.organizationName,
    organizationCode: widget.organizationCode,
  );

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
    _loadRecents();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _query = _searchController.text.trim().toLowerCase();
    });
  }

  Future<void> _loadRecents() async {
    try {
      final entries = await CommandDeskPrefs.recentEntries();
      final ids = CommandDeskPrefs.recentItemIds(entries);
      if (!mounted) return;
      setState(() {
        _recents = [
          for (final id in ids) ..._items.where((i) => i.id == id).take(1),
        ];
      });
    } catch (_) {
      // Recents are a convenience; never let storage failure break the desk.
    }
  }

  bool _matches(CommandDeskItem item) {
    if (_query.isEmpty) return true;
    return item.title.toLowerCase().contains(_query) ||
        item.subtitle.toLowerCase().contains(_query) ||
        item.domain.title.toLowerCase().contains(_query) ||
        item.keywords.any((k) => k.toLowerCase().contains(_query));
  }

  Future<void> _onItemTap(CommandDeskItem item) async {
    await launchCommandDeskItem(
      context,
      ref,
      item: item,
      launchContext: _launchContext,
      organizationId: widget.organizationId ?? '',
    );
    if (!mounted) return;
    await _loadRecents();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final emailState = ref.watch(invoicingEmailSetupProvider);
    final org = ref
        .watch(adminOrganizationProvider(widget.organizationId ?? ''))
        .value;
    final ndiaRegistered = org?.ndisRegistration?.isRegistered == true;

    final searching = _query.isNotEmpty;
    final visible = _items.where(_matches).toList();
    final sections = <CommandDeskDomain>[
      ?_selectedDomain,
      if (_selectedDomain == null)
        ...CommandDeskDomain.values.where(
          (d) => visible.any((i) => i.domain == d),
        ),
    ];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.outline, width: 2)),
        title: Text(
          'COMMAND DESK',
          style: GoogleFonts.oswald(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: colorScheme.onSurface,
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchField(colorScheme),
                  const SizedBox(height: BauhausDesign.space4),
                  _buildDomainRail(colorScheme),
                ],
              ),
            ),
          ),
          if (searching && visible.isEmpty)
            SliverToBoxAdapter(child: _buildEmptySearch(colorScheme)),
          if (!searching && _selectedDomain == null && _recents.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildRecentsStrip(
                colorScheme,
                emailState.requiresSetup,
                ndiaRegistered,
              ),
            ),
          for (final domain in sections)
            ..._buildDomainSliver(
              domain,
              visible.where((i) => i.domain == domain).toList(),
              colorScheme,
              emailState.requiresSetup,
              ndiaRegistered,
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }

  Widget _buildSearchField(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Row(
        children: [
          Container(
            margin: const EdgeInsets.all(BauhausDesign.space2),
            padding: const EdgeInsets.all(BauhausDesign.space2),
            decoration: BoxDecoration(
              color: colorScheme.onSurface,
              border: Border.all(color: colorScheme.onSurface, width: 1.5),
            ),
            child: Icon(
              Icons.search_rounded,
              size: 20,
              color: colorScheme.surface,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Search ${_items.length} actions…',
                hintStyle: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: BauhausDesign.space3,
                ),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            IconButton(
              onPressed: _searchController.clear,
              icon: const Icon(Icons.close_rounded, size: 18),
              color: colorScheme.onSurfaceVariant,
              tooltip: 'Clear search',
            )
          else
            const SizedBox(width: BauhausDesign.space2),
        ],
      ),
    );
  }

  Widget _buildDomainRail(ColorScheme colorScheme) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildDomainChip(
            label: 'ALL',
            color: colorScheme.onSurface,
            selected: _selectedDomain == null,
            onTap: () => setState(() => _selectedDomain = null),
          ),
          for (final domain in CommandDeskDomain.values)
            _buildDomainChip(
              label: domain.title.toUpperCase(),
              color: domain.color,
              selected: _selectedDomain == domain,
              onTap: () => setState(() => _selectedDomain = domain),
            ),
        ],
      ),
    );
  }

  Widget _buildDomainChip({
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? BauhausDesign.readableOnColor(color)
        : colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(right: BauhausDesign.space2),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? color : colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 2),
          boxShadow: selected ? const [BauhausDesign.shadowHardSm] : const [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentsStrip(
    ColorScheme colorScheme,
    bool emailNeedsSetup,
    bool ndiaRegistered,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: Text(
              'RECENT',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 24),
              itemCount: _recents.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: BauhausDesign.space2),
              itemBuilder: (context, index) {
                final item = _recents[index];
                return _RecentPill(
                  item: item,
                  locked: item.requiresNdisRegistration && !ndiaRegistered,
                  emailBlocked: item.requiresInvoicingEmail && emailNeedsSetup,
                  onTap: () => _onItemTap(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDomainSliver(
    CommandDeskDomain domain,
    List<CommandDeskItem> items,
    ColorScheme colorScheme,
    bool emailNeedsSetup,
    bool ndiaRegistered,
  ) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: domain.color,
                  border: Border.all(color: colorScheme.outline, width: 2),
                ),
                alignment: Alignment.center,
                child: Icon(
                  domain.icon,
                  size: 18,
                  color: BauhausDesign.readableOnColor(domain.color),
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: Text(
                  domain.title.toUpperCase(),
                  style: GoogleFonts.oswald(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${items.length}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 320,
            mainAxisExtent: 144,
            mainAxisSpacing: BauhausDesign.space2,
            crossAxisSpacing: BauhausDesign.space2,
          ),
          delegate: SliverChildBuilderDelegate((context, index) {
            final item = items[index];
            return CommandDeskTile(
              item: item,
              locked: item.requiresNdisRegistration && !ndiaRegistered,
              emailBlocked: item.requiresInvoicingEmail && emailNeedsSetup,
              onTap: () => _onItemTap(item),
            );
          }, childCount: items.length),
        ),
      ),
    ];
  }

  Widget _buildEmptySearch(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.onSurface,
              border: Border.all(color: colorScheme.onSurface, width: 2),
            ),
            child: Icon(
              Icons.search_off_rounded,
              color: colorScheme.surface,
              size: 22,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            'No actions match "$_query"',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: BauhausDesign.space2),
          TextButton(
            onPressed: _searchController.clear,
            child: Text(
              'CLEAR SEARCH',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentPill extends StatelessWidget {
  final CommandDeskItem item;
  final bool locked;
  final bool emailBlocked;
  final VoidCallback onTap;

  const _RecentPill({
    required this.item,
    required this.locked,
    required this.emailBlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: item.domain.color,
                    border: Border.all(color: colorScheme.outline, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    item.icon,
                    size: 12,
                    color: BauhausDesign.readableOnColor(item.domain.color),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  item.title,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: 6),
                  Semantics(
                    label: 'NDIA registration required',
                    child: Icon(
                      Icons.lock_outline,
                      size: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else if (emailBlocked) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.email_outlined,
                    size: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
