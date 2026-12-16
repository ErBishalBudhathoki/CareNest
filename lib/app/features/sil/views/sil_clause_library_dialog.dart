import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/viewmodels/sil_viewmodels.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

const _auStates = ['NSW', 'VIC', 'QLD', 'WA', 'SA', 'TAS', 'ACT', 'NT'];

/// Organisation clause library manager (owner/admin): create, edit, deactivate
/// and import the built-in starter set. Clauses are templates; inserting one
/// into an agreement copies the text into that agreement, so edits here never
/// change a drafted or signed agreement.
Future<void> showSilClauseLibraryDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _SilClauseLibraryDialog(),
  );
}

/// Picker used by the agreement wizard: returns the clause to insert (its text
/// is snapshotted into the agreement by the caller).
Future<SILClauseLibraryItem?> showSilClauseInsertDialog(
  BuildContext context, {
  Set<String> alreadyInsertedIds = const {},
  Set<String> alreadyInsertedTitles = const {},
}) {
  return showDialog<SILClauseLibraryItem>(
    context: context,
    builder: (_) => _SilClauseInsertDialog(
      alreadyInsertedIds: alreadyInsertedIds,
      alreadyInsertedTitles: alreadyInsertedTitles,
    ),
  );
}

class _SilClauseLibraryDialog extends ConsumerStatefulWidget {
  const _SilClauseLibraryDialog();

  @override
  ConsumerState<_SilClauseLibraryDialog> createState() =>
      _SilClauseLibraryDialogState();
}

class _SilClauseLibraryDialogState
    extends ConsumerState<_SilClauseLibraryDialog> {
  String? _status;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(silClauseLibraryViewModelProvider.notifier).load();
    });
  }

  void _showStatus(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = isError;
    });
  }

  Future<void> _openEditor({SILClauseLibraryItem? clause}) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _status = null);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ClauseEditorDialog(clause: clause),
    );
    if (!mounted || saved != true) return;
    _showStatus(l10n.silClauseLibrarySaved);
  }

  Future<void> _importStarter() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _status = null);
    final state = await showDialog<String?>(
      context: context,
      builder: (_) => const _StarterImportDialog(),
    );
    if (!mounted || state == null) return;
    final result = await ref
        .read(silClauseLibraryViewModelProvider.notifier)
        .importStarter(stateCode: state.isEmpty ? null : state);
    if (!mounted) return;
    if (result == null) {
      _showStatus(
        ref.read(silClauseLibraryViewModelProvider).error ??
            l10n.silClauseLibrarySaveFailed,
        isError: true,
      );
      return;
    }
    _showStatus(
      l10n.silClauseLibraryImportDone(result.created, result.skipped),
    );
  }

  Future<void> _deactivate(SILClauseLibraryItem clause) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _status = null);
    final ok = await ref
        .read(silClauseLibraryViewModelProvider.notifier)
        .deactivate(clause.id);
    if (!mounted) return;
    _showStatus(
      ok ? l10n.silClauseLibraryDeactivated : l10n.silClauseLibrarySaveFailed,
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(silClauseLibraryViewModelProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;

    return AlertDialog(
      title: Text(l10n.silClauseLibraryTitle),
      content: SizedBox(
        width: 420,
        height: maxHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.silClauseLibraryDesc,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BauhausDesign.space2),
            Wrap(
              spacing: BauhausDesign.space2,
              runSpacing: BauhausDesign.space2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                BauhausActionButton(
                  text: l10n.silClauseLibraryNew,
                  icon: Icons.add,
                  isSmall: true,
                  onPressed: () => _openEditor(),
                ),
                BauhausActionButton(
                  text: l10n.silClauseLibraryImportStarter,
                  icon: Icons.download_outlined,
                  isSmall: true,
                  isOutlined: true,
                  onPressed: _importStarter,
                ),
                BauhausChip(
                  label: l10n.silClauseLibraryShowInactive,
                  isSmall: true,
                  isSelected: state.includeInactive,
                  onTap: () => ref
                      .read(silClauseLibraryViewModelProvider.notifier)
                      .load(includeInactive: !state.includeInactive),
                ),
              ],
            ),
            if (_status != null) ...[
              const SizedBox(height: BauhausDesign.space2),
              Text(
                _status!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _statusIsError
                      ? colorScheme.error
                      : colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: BauhausDesign.space2),
            Expanded(
              child: state.isLoading && state.items.isEmpty
                  ? const BauhausLoadingState()
                  : state.items.isEmpty
                  ? BauhausEmptyState(
                      title: l10n.silClauseLibraryEmpty,
                      message: l10n.silClauseLibraryImportHint,
                      icon: Icons.library_books_outlined,
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: state.items.length,
                      itemBuilder: (context, index) {
                        final clause = state.items[index];
                        return BauhausCard(
                          margin: const EdgeInsets.only(
                            bottom: BauhausDesign.space2,
                          ),
                          padding: const EdgeInsets.all(BauhausDesign.space3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      clause.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  BauhausChip(
                                    label: clause.state.isEmpty
                                        ? l10n.silClauseLibraryAllStates
                                        : clause.state,
                                    isSmall: true,
                                  ),
                                  if (!clause.isActive)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: BauhausDesign.space1,
                                      ),
                                      child: BauhausChip(
                                        label: l10n.silStatusInactive,
                                        isSmall: true,
                                      ),
                                    ),
                                  BauhausIconButton(
                                    icon: Icons.edit_outlined,
                                    tooltip: l10n.silClauseLibraryEdit,
                                    onPressed: () =>
                                        _openEditor(clause: clause),
                                  ),
                                  if (clause.isActive)
                                    BauhausIconButton(
                                      icon: Icons.block_outlined,
                                      tooltip: l10n.silClauseLibraryDelete,
                                      onPressed: () => _deactivate(clause),
                                    ),
                                ],
                              ),
                              const SizedBox(height: BauhausDesign.space1),
                              Text(
                                clause.body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.silAgreementClose),
        ),
      ],
    );
  }
}

class _ClauseEditorDialog extends ConsumerStatefulWidget {
  const _ClauseEditorDialog({this.clause});
  final SILClauseLibraryItem? clause;

  @override
  ConsumerState<_ClauseEditorDialog> createState() =>
      _ClauseEditorDialogState();
}

class _ClauseEditorDialogState extends ConsumerState<_ClauseEditorDialog> {
  late final TextEditingController _titleCtrl = TextEditingController(
    text: widget.clause?.title ?? '',
  );
  late final TextEditingController _bodyCtrl = TextEditingController(
    text: widget.clause?.body ?? '',
  );
  late String _state = widget.clause?.state ?? '';
  late bool _active = widget.clause?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await ref.read(silClauseLibraryViewModelProvider.notifier).save({
      'title': _titleCtrl.text.trim(),
      'body': _bodyCtrl.text.trim(),
      'state': _state,
      'isActive': _active,
    }, id: widget.clause?.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error =
            ref.read(silClauseLibraryViewModelProvider).error ??
            l10n.silClauseLibrarySaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(
        widget.clause == null
            ? l10n.silClauseLibraryNew
            : l10n.silClauseLibraryEdit,
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BauhausTextField(
                controller: _titleCtrl,
                label: l10n.silClauseLibraryTitleLabel,
              ),
              const SizedBox(height: BauhausDesign.space2),
              BauhausTextField(
                controller: _bodyCtrl,
                label: l10n.silClauseLibraryBodyLabel,
                maxLines: 6,
              ),
              const SizedBox(height: BauhausDesign.space2),
              DropdownButtonFormField<String>(
                initialValue: _state,
                decoration: InputDecoration(
                  labelText: l10n.silClauseLibraryStateLabel,
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(l10n.silClauseLibraryAllStates),
                  ),
                  for (final s in _auStates)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _state = v ?? ''),
              ),
              CheckboxListTile(
                value: _active,
                onChanged: (v) => setState(() => _active = v ?? true),
                title: Text(l10n.silStatusActive),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        BauhausActionButton(
          text: l10n.save,
          isLoading: _saving,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _StarterImportDialog extends StatefulWidget {
  const _StarterImportDialog();

  @override
  State<_StarterImportDialog> createState() => _StarterImportDialogState();
}

class _StarterImportDialogState extends State<_StarterImportDialog> {
  String _state = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.silClauseLibraryImportStarter),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.silClauseLibraryImportHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BauhausDesign.space3),
            DropdownButtonFormField<String>(
              initialValue: _state,
              decoration: InputDecoration(
                labelText: l10n.silClauseLibraryStateLabel,
              ),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(l10n.silClauseLibraryAllStates),
                ),
                for (final s in _auStates)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => _state = v ?? ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.cancel),
        ),
        BauhausActionButton(
          text: l10n.silClauseLibraryImportStarter,
          onPressed: () => Navigator.of(context).pop(_state),
        ),
      ],
    );
  }
}

class _SilClauseInsertDialog extends ConsumerStatefulWidget {
  const _SilClauseInsertDialog({
    required this.alreadyInsertedIds,
    required this.alreadyInsertedTitles,
  });
  final Set<String> alreadyInsertedIds;
  final Set<String> alreadyInsertedTitles;

  @override
  ConsumerState<_SilClauseInsertDialog> createState() =>
      _SilClauseInsertDialogState();
}

class _SilClauseInsertDialogState
    extends ConsumerState<_SilClauseInsertDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(silClauseLibraryViewModelProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(silClauseLibraryViewModelProvider);
    final items = state.items.where((c) => c.isActive).toList();

    return AlertDialog(
      title: Text(l10n.silClauseLibraryInsertTitle),
      content: SizedBox(
        width: 420,
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: items.isEmpty
            ? BauhausEmptyState(
                title: l10n.silClauseLibraryNoActive,
                message: l10n.silClauseLibraryDesc,
                icon: Icons.library_books_outlined,
              )
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final clause = items[index];
                  final inserted =
                      widget.alreadyInsertedIds.contains(clause.id) ||
                      widget.alreadyInsertedTitles.contains(
                        clause.title.trim(),
                      );
                  return BauhausCard(
                    margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    onTap: inserted
                        ? null
                        : () => Navigator.of(context).pop(clause),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                clause.title,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                clause.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (inserted)
                          BauhausChip(
                            label: l10n.silClauseLibraryInserted,
                            isSmall: true,
                          )
                        else
                          const Icon(Icons.add_circle_outline),
                      ],
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
