import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/views/sil_absence_sheet.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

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

String _formatFundingType(String raw) {
  return switch (raw) {
    'ndia_managed' => 'NDIA MANAGED',
    'plan_managed' => 'PLAN MANAGED',
    'self_managed' => 'SELF MANAGED',
    'combination' => 'COMBINATION',
    _ =>
      raw.trim().isEmpty ? 'NDIS CORE' : raw.replaceAll('_', ' ').toUpperCase(),
  };
}

/// Property detail: vacancy board + resident occupancy management.
class SILPropertyDetailView extends ConsumerStatefulWidget {
  const SILPropertyDetailView({
    super.key,
    required this.propertyId,
    required this.propertyName,
  });

  final String propertyId;
  final String propertyName;

  @override
  ConsumerState<SILPropertyDetailView> createState() =>
      _SILPropertyDetailViewState();
}

class _SILPropertyDetailViewState extends ConsumerState<SILPropertyDetailView> {
  SILVacancyBoard? _board;
  List<SILOccupancy> _occupancy = const [];
  List<Patient> _clients = const [];
  bool _loading = true;
  String? _error;
  int _roomFilterIndex = 0; // 0 = All, 1 = Occupied, 2 = Vacant

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _loadClients();
    });
  }

  SILRepository get _repo => ref.read(silRepositoryProvider);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final board = await _repo.getVacancies(widget.propertyId);
      final occupancy = await _repo.getOccupancy(propertyId: widget.propertyId);
      if (mounted) {
        setState(() {
          _board = board;
          _occupancy = occupancy.where((o) => o.status == 'active').toList();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadClients() async {
    try {
      final api = ref.read(app_providers.apiMethodProvider);
      final clients = await api.fetchClientData();
      // Only offer clients from the active organisation.
      final orgId = ref.read(app_providers.organizationIdProvider);
      final scoped = (orgId == null || orgId.isEmpty)
          ? clients
          : clients
                .where(
                  (c) => c.organizationId == null || c.organizationId == orgId,
                )
                .toList();
      if (mounted) setState(() => _clients = scoped);
    } catch (_) {}
  }

  Patient? _findClient(String clientId) {
    for (final client in _clients) {
      if (client.id != null && client.id == clientId) return client;
    }
    return null;
  }

  void _openRoster() {
    Navigator.of(context).pushNamed(
      Routes.silRoster,
      arguments: {
        'propertyId': widget.propertyId,
        'propertyName': widget.propertyName,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final board = _board;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'PROPERTY DETAIL',
        subtitle: widget.propertyName,
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: l10n.silPropertyRosterTooltip,
            icon: Icon(Icons.calendar_month_outlined, color: t.onPrimary),
            onPressed: _openRoster,
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : _error != null
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalNoticeBanner(message: _error!, isError: true),
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: l10n.retry,
                    outlined: true,
                    onPressed: _load,
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  if (board != null) ...[
                    _buildHeroPanel(t, l10n, board),
                    const SizedBox(height: 12),
                    _buildKpiStrip(t, l10n, board),
                    const SizedBox(height: 14),
                    Text(
                      'ROOM STATUS FILTER',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TerminalFilterBar(
                      labels: [
                        'ALL',
                        l10n.silPropertyOccupied,
                        l10n.silPropertyVacant,
                      ],
                      selectedIndex: _roomFilterIndex,
                      onSelected: (idx) =>
                          setState(() => _roomFilterIndex = idx),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ..._buildRoomsSection(context, t, l10n, board),
                ],
              ),
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: 'BUILD ROSTER',
                icon: Icons.calendar_month_outlined,
                onPressed: _openRoster,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TerminalActionButton(
                label: l10n.silPropertyOccupy,
                icon: Icons.person_add_alt,
                background: t.card,
                borderColor: t.line,
                foreground: t.text,
                onPressed: board == null
                    ? null
                    : () => _showCreateOccupancyDialog(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    SILVacancyBoard board,
  ) {
    final ratio = board.totalRooms > 0
        ? (board.occupiedCount / board.totalRooms).clamp(0.0, 1.0)
        : 0.0;
    final hasVacancy = board.vacantCount > 0;
    final accent = hasVacancy ? t.orange : t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.propertyName.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 21,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              TerminalStatusChip(
                label: hasVacancy ? 'VACANCY' : 'ACTIVE SIL',
                color: accent,
                filled: false,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'SIL RESIDENCE • ${(ratio * 100).round()}% OCCUPIED',
            style: t
                .mono(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: t.muted,
                  letterSpacing: 0.6,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'CAPACITY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                '${board.occupiedCount}/${board.totalRooms} BEDS',
                style: t
                    .mono(size: 11, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(value: ratio, color: accent, height: 8),
        ],
      ),
    );
  }

  Widget _buildKpiStrip(
    TerminalThemeContext t,
    AppLocalizations l10n,
    SILVacancyBoard board,
  ) {
    final hasVacancy = board.vacantCount > 0;
    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: l10n.silPropertyVacant,
            value: board.vacantCount.toString().padLeft(2, '0'),
            accent: hasVacancy ? t.error : t.lime,
            valueColor: hasVacancy ? t.orange : t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: l10n.silPropertyOccupied,
            value: board.occupiedCount.toString().padLeft(2, '0'),
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: l10n.silPropertyRooms,
            value: board.totalRooms.toString().padLeft(2, '0'),
            accent: t.line,
            valueColor: t.text,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRoomsSection(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    SILVacancyBoard? board,
  ) {
    if (board == null || board.rooms.isEmpty) {
      return [
        TerminalSectionBar(
          title: 'RESIDENT ROSTER',
          trailing: '00 SHOWN',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          color: t.card,
          borderColor: t.line,
          padding: const EdgeInsets.all(20),
          child: Text(
            l10n.silPropertyNoRooms,
            style: t.mono(size: 11.5, color: t.muted),
          ),
        ),
      ];
    }

    final filtered = board.rooms.where((room) {
      final isOccupied = _occupancy.any((o) => o.roomId == room.roomId);
      if (_roomFilterIndex == 1) return isOccupied;
      if (_roomFilterIndex == 2) return !isOccupied;
      return true;
    }).toList();

    return [
      TerminalSectionBar(
        title: 'RESIDENT ROSTER',
        trailing: '${filtered.length.toString().padLeft(2, '0')} ACTIVE',
        accent: t.lime,
      ),
      const SizedBox(height: 10),
      if (filtered.isEmpty)
        TerminalPanel(
          color: t.card,
          borderColor: t.line,
          padding: const EdgeInsets.all(20),
          child: Text(
            'NO ROOMS MATCH THIS FILTER.',
            style: t.mono(size: 11, color: t.muted, letterSpacing: 0.6),
          ),
        )
      else
        for (final room in filtered) ...[
          _buildRoomCard(context, t, l10n, room),
          const SizedBox(height: 10),
        ],
    ];
  }

  Widget _buildRoomCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    SILVacancyRoom room,
  ) {
    final occupancyMatches = _occupancy
        .where((o) => o.roomId == room.roomId)
        .toList();
    final occupied = occupancyMatches.isNotEmpty;
    final roomLabel = room.label.isNotEmpty ? room.label : 'Room';
    final resident = occupied
        ? _findClient(occupancyMatches.first.clientId)
        : null;
    final residentName = occupied ? _safePatientName(resident) : 'Vacant Room';
    final fundingLabel = occupied
        ? _formatFundingType(occupancyMatches.first.fundingType)
        : 'AVAILABLE FOR PLACEMENT';
    final accent = occupied ? t.lime : t.error;

    return TerminalPanel(
      color: t.card,
      borderColor: occupied ? t.line : t.error,
      borderWidth: occupied ? 1 : 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalMonogramTile(
                name: occupied ? residentName : '--',
                accent: accent,
                filled: !occupied,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      residentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: occupied ? t.text : t.error,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${roomLabel.toUpperCase()} • $fundingLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: occupied
                    ? l10n.silPropertyOccupied
                    : l10n.silPropertyVacant,
                color: accent,
                filled: !occupied,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (occupied) ...[
                TerminalActionButton(
                  label: l10n.silAbsencesAction,
                  icon: Icons.local_hospital_outlined,
                  outlined: true,
                  expand: false,
                  height: 34,
                  borderColor: t.orange,
                  foreground: t.orange,
                  onPressed: () => _showAbsences(
                    context,
                    occupancyMatches.first,
                    residentLabel: residentName,
                  ),
                ),
                const SizedBox(width: 8),
                TerminalActionButton(
                  label: l10n.silPropertyVacate,
                  icon: Icons.logout,
                  outlined: true,
                  expand: false,
                  height: 34,
                  borderColor: t.line,
                  foreground: t.text,
                  onPressed: () => _endOccupancy(occupancyMatches.first),
                ),
              ] else
                TerminalActionButton(
                  label: l10n.silPropertyOccupy,
                  icon: Icons.person_add_alt,
                  outlined: true,
                  expand: false,
                  height: 34,
                  borderColor: t.lime,
                  foreground: t.lime,
                  onPressed: () => _showCreateOccupancyDialog(
                    preselectedRoomId: room.roomId,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAbsences(
    BuildContext context,
    SILOccupancy occupancy, {
    required String residentLabel,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SilAbsenceSheet(
        occupancyId: occupancy.id,
        residentLabel: residentLabel,
      ),
    );
  }

  Future<void> _endOccupancy(SILOccupancy occupancy) async {
    try {
      await _repo.endOccupancy(occupancy.id, vacatedReason: 'vacated');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _showCreateOccupancyDialog({String? preselectedRoomId}) async {
    final l10n = AppLocalizations.of(context)!;
    if (_clients.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silPropertyNoClients)));
      return;
    }
    String? clientId = _clients
        .firstWhere((c) => c.id != null, orElse: () => _clients.first)
        .id;
    final vacantRooms = (_board?.rooms ?? [])
        .where((r) => !r.occupied)
        .toList();
    String? roomId =
        preselectedRoomId != null &&
            vacantRooms.any((r) => r.roomId == preselectedRoomId)
        ? preselectedRoomId
        : (vacantRooms.isNotEmpty ? vacantRooms.first.roomId : null);

    if (vacantRooms.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silPropertyNoVacantRooms)));
      return;
    }

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => BauhausDialog(
          tone: BauhausDialogTone.info,
          icon: Icons.person_add_alt,
          title: Text(l10n.silPropertyCreateOccupancy),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BauhausDropdownField<String>(
                label: l10n.client,
                initialValue: clientId,
                items: _clients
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
                label: l10n.silPropertyRoomLabel,
                initialValue: roomId,
                items: vacantRooms
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.roomId,
                        child: Text(r.label.isNotEmpty ? r.label : r.roomId),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => roomId = v),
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
                try {
                  await _repo.createOccupancy({
                    'propertyId': widget.propertyId,
                    'roomId': roomId,
                    'clientId': clientId,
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
        ),
      ),
    );

    if (created == true) await _load();
  }
}
