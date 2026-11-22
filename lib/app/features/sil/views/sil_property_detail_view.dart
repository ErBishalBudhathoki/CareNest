import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/views/sil_absence_sheet.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/shared/constants/bauhaus_design.dart';

/// Property detail: vacancy board + occupancy management (Phase 4).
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
      // B56: only offer clients from the active organisation. A foreign-org
      // client in this list was pre-selected and the occupancy POST then
      // failed with 403 CROSS_ORG_CLIENT.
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        // Standardized: Bauhaus primary AppBar matching "All Invoices" reference design
        title: Text(
          widget.propertyName,
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: BauhausDesign.primary,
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
        actions: [
          IconButton(
            tooltip: l10n.silPropertyRosterTooltip,
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => Navigator.of(context).pushNamed(
              Routes.silRoster,
              arguments: {
                'propertyId': widget.propertyId,
                'propertyName': widget.propertyName,
              },
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_board != null) _buildSummary(context, _board!),
                  const SizedBox(height: 16),
                  Text(
                    l10n.silPropertyRooms,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ..._buildRooms(context, _board),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.person_add_alt),
        label: Text(l10n.silPropertyOccupy),
        onPressed: _board == null ? null : _showCreateOccupancyDialog,
      ),
    );
  }

  Widget _buildSummary(BuildContext context, SILVacancyBoard board) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _stat(context, l10n.silPropertyRooms, '${board.totalRooms}'),
            _stat(context, l10n.silPropertyOccupied, '${board.occupiedCount}'),
            _stat(context, l10n.silPropertyVacant, '${board.vacantCount}'),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  List<Widget> _buildRooms(BuildContext context, SILVacancyBoard? board) {
    if (board == null || board.rooms.isEmpty) {
      return [Text(AppLocalizations.of(context)!.silPropertyNoRooms)];
    }
    return board.rooms.map((room) {
      final occupancy = _occupancy
          .where((o) => o.roomId == room.roomId)
          .toList();
      final occupied = occupancy.isNotEmpty;
      return Card(
        child: ListTile(
          leading: Icon(
            occupied ? Icons.bed : Icons.bed_outlined,
            color: occupied ? Theme.of(context).colorScheme.primary : null,
          ),
          title: Text(room.label.isNotEmpty ? room.label : room.roomId),
          subtitle: Text(
            occupied
                ? AppLocalizations.of(context)!.silPropertyOccupied
                : AppLocalizations.of(context)!.silPropertyVacant,
          ),
          trailing: occupied
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: AppLocalizations.of(context)!.silAbsencesAction,
                      icon: const Icon(Icons.local_hospital_outlined),
                      onPressed: () => _showAbsences(
                        context,
                        occupancy.first,
                        residentLabel: room.label.isNotEmpty
                            ? room.label
                            : room.roomId,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _endOccupancy(occupancy.first),
                      child: Text(
                        AppLocalizations.of(context)!.silPropertyVacate,
                      ),
                    ),
                  ],
                )
              : null,
        ),
      );
    }).toList();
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

  Future<void> _showCreateOccupancyDialog() async {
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
    String? roomId = vacantRooms.isNotEmpty ? vacantRooms.first.roomId : null;

    if (vacantRooms.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silPropertyNoVacantRooms)));
      return;
    }

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: Text(l10n.silPropertyCreateOccupancy),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: clientId,
                decoration: InputDecoration(labelText: l10n.client),
                items: _clients
                    .where((c) => c.id != null)
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.clientName ??
                              '${c.clientFirstName ?? ''} ${c.clientLastName ?? ''}'
                                  .trim(),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => clientId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: roomId,
                decoration: InputDecoration(
                  labelText: l10n.silPropertyRoomLabel,
                ),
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
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await _repo.createOccupancy({
                    'propertyId': widget.propertyId,
                    'roomId': roomId,
                    'clientId': clientId,
                  });
                  if (dialogContext.mounted)
                    Navigator.of(dialogContext).pop(true);
                } catch (e) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(
                      dialogContext,
                    ).showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: Text(l10n.silCreate),
            ),
          ],
        ),
      ),
    );

    if (created == true) await _load();
  }
}
