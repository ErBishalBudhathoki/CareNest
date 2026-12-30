import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/viewmodels/sil_viewmodels.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

const _auStates = ['NSW', 'VIC', 'QLD', 'WA', 'SA', 'TAS', 'ACT', 'NT'];

String _clauseDisplayCode(SILClauseLibraryItem clause, int index) {
  final raw = clause.key.trim();
  if (raw.isNotEmpty) {
    return raw.toUpperCase();
  }
  return 'SIL-${(index + 1).toString().padLeft(2, '0')}';
}

Color _clauseTagColor(TerminalThemeContext t, SILClauseLibraryItem clause) {
  if (!clause.isActive) return t.error;
  return clause.state.isEmpty ? t.orange : t.cobalt;
}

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
  String _selectedStateFilter = 'ALL';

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
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(silClauseLibraryViewModelProvider);

    final availableStates = <String>{
      'ALL',
      for (final c in state.items)
        if (c.state.isNotEmpty) c.state,
    }.toList();

    final visibleItems = _selectedStateFilter == 'ALL'
        ? state.items
        : state.items.where((c) => c.state == _selectedStateFilter).toList();

    return BauhausDialog(
      tone: BauhausDialogTone.primary,
      icon: Icons.library_books_outlined,
      title: Text(l10n.silClauseLibraryTitle),
      scrollable: false,
      content: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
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
                BauhausActionButton(
                  text: l10n.silClauseLibraryShowInactive,
                  icon: state.includeInactive
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  isSmall: true,
                  isOutlined: !state.includeInactive,
                  onPressed: () => ref
                      .read(silClauseLibraryViewModelProvider.notifier)
                      .load(includeInactive: !state.includeInactive),
                ),
              ],
            ),
            if (availableStates.length > 2) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < availableStates.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      _StateFilterChip(
                        label: availableStates[i],
                        selected: _selectedStateFilter == availableStates[i],
                        onTap: () => setState(
                          () => _selectedStateFilter = availableStates[i],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_status != null) ...[
              const SizedBox(height: 10),
              TerminalNoticeBanner(
                message: _status!,
                isError: _statusIsError,
                label: _statusIsError ? 'ERROR' : 'OK',
              ),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: state.isLoading && state.items.isEmpty
                  ? const BauhausLoadingState()
                  : visibleItems.isEmpty
                  ? BauhausEmptyState(
                      title: l10n.silClauseLibraryEmpty,
                      message: l10n.silClauseLibraryImportHint,
                      icon: Icons.library_books_outlined,
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: visibleItems.length,
                      itemBuilder: (context, index) {
                        final clause = visibleItems[index];
                        final tagColor = _clauseTagColor(t, clause);
                        return TerminalPanel(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: t.card,
                          borderColor: clause.isActive ? t.line : t.error,
                          borderWidth: 1.5,
                          stripeColor: clause.isActive ? t.lime : t.error,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      clause.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.display(
                                        size: 14,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _SquareActionIcon(
                                    icon: Icons.edit_outlined,
                                    tooltip: l10n.silClauseLibraryEdit,
                                    color: t.text,
                                    onTap: () => _openEditor(clause: clause),
                                  ),
                                  if (clause.isActive) ...[
                                    const SizedBox(width: 6),
                                    _SquareActionIcon(
                                      icon: Icons.block_outlined,
                                      tooltip: l10n.silClauseLibraryDelete,
                                      color: t.error,
                                      onTap: () => _deactivate(clause),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  TerminalStatusChip(
                                    label: clause.state.isEmpty
                                        ? l10n.silClauseLibraryAllStates
                                        : clause.state,
                                    color: tagColor,
                                    filled: true,
                                    fontSize: 9,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'ID: ${_clauseDisplayCode(clause, index)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.mono(
                                        size: 9.5,
                                        weight: FontWeight.w700,
                                        color: t.muted,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  if (!clause.isActive) ...[
                                    const SizedBox(width: 6),
                                    TerminalStatusChip(
                                      label: l10n.silStatusInactive,
                                      color: t.error,
                                      filled: false,
                                      fontSize: 9,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                clause.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                  height: 1.35,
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
        BauhausActionButton(
          text: l10n.silAgreementClose,
          isOutlined: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _StateFilterChip extends StatelessWidget {
  const _StateFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? t.lime : t.card,
          border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
        ),
        child: Text(
          label.toUpperCase(),
          style: t.mono(
            size: 10,
            weight: FontWeight.w800,
            color: selected ? terminalInkOn(t.lime) : t.muted,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }
}

class _SquareActionIcon extends StatelessWidget {
  const _SquareActionIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
      ),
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
    return BauhausDialog(
      tone: BauhausDialogTone.info,
      icon: widget.clause == null ? Icons.add : Icons.edit_outlined,
      title: Text(
        widget.clause == null
            ? l10n.silClauseLibraryNew
            : l10n.silClauseLibraryEdit,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BauhausTextField(
            controller: _titleCtrl,
            label: l10n.silClauseLibraryTitleLabel,
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausTextField(
            controller: _bodyCtrl,
            label: l10n.silClauseLibraryBodyLabel,
            maxLines: 6,
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausDropdownField<String>(
            label: l10n.silClauseLibraryStateLabel,
            initialValue: _state,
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
          const SizedBox(height: BauhausDesign.space3),
          BauhausCheckboxTile(
            value: _active,
            onChanged: (v) => setState(() => _active = v),
            label: l10n.silStatusActive,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            TerminalNoticeBanner(message: _error!, isError: true),
          ],
        ],
      ),
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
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
    final t = TerminalTheme.forContext(context);
    return BauhausDialog(
      tone: BauhausDialogTone.info,
      icon: Icons.download_outlined,
      title: Text(l10n.silClauseLibraryImportStarter),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalPanel(
            color: t.card,
            borderColor: t.cobalt,
            stripeColor: t.cobalt,
            padding: const EdgeInsets.all(10),
            child: Text(
              l10n.silClauseLibraryImportHint,
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausDropdownField<String>(
            label: l10n.silClauseLibraryStateLabel,
            initialValue: _state,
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
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(null),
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
  final TextEditingController _searchCtrl = TextEditingController();
  String _stateFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(silClauseLibraryViewModelProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(silClauseLibraryViewModelProvider);
    final activeItems = state.items.where((c) => c.isActive).toList();
    final stateOptions = <String>{
      'ALL',
      for (final c in activeItems)
        if (c.state.isNotEmpty) c.state,
    }.toList();
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = activeItems.where((c) {
      if (_stateFilter != 'ALL' && c.state != _stateFilter) return false;
      if (query.isEmpty) return true;
      return c.title.toLowerCase().contains(query) ||
          c.body.toLowerCase().contains(query) ||
          c.key.toLowerCase().contains(query);
    }).toList();

    return BauhausDialog(
      tone: BauhausDialogTone.primary,
      icon: Icons.library_books_outlined,
      title: Text(l10n.silClauseLibraryInsertTitle),
      scrollable: false,
      content: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.58,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SIL // ${activeItems.length.toString().padLeft(2, '0')} ACTIVE TEMPLATES',
              style: t
                  .mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              style: t.mono(size: 11.5, weight: FontWeight.w600, color: t.text),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search, size: 17, color: t.muted),
                hintText: 'SEARCH CLAUSE TITLE OR KEYWORD...',
                hintStyle: t.mono(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
                isDense: true,
                filled: true,
                fillColor: t.card,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.line, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.lime, width: 1.5),
                ),
              ),
            ),
            if (stateOptions.length > 1) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < stateOptions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      _StateFilterChip(
                        label: stateOptions[i],
                        selected: _stateFilter == stateOptions[i],
                        onTap: () =>
                            setState(() => _stateFilter = stateOptions[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? BauhausEmptyState(
                      title: l10n.silClauseLibraryNoActive,
                      message: l10n.silClauseLibraryDesc,
                      icon: Icons.library_books_outlined,
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final clause = filtered[index];
                        final inserted =
                            widget.alreadyInsertedIds.contains(clause.id) ||
                            widget.alreadyInsertedTitles.contains(
                              clause.title.trim(),
                            );
                        final tagColor = _clauseTagColor(t, clause);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: inserted
                                ? null
                                : () => Navigator.of(context).pop(clause),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: inserted
                                    ? t.primaryContainer.withValues(
                                        alpha: t.isLight ? 0.35 : 0.65,
                                      )
                                    : t.card,
                                border: Border.all(
                                  color: inserted ? t.lime : t.line,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            TerminalStatusChip(
                                              label: clause.state.isEmpty
                                                  ? l10n.silClauseLibraryAllStates
                                                  : clause.state,
                                              color: tagColor,
                                              filled: true,
                                              fontSize: 8.5,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 2,
                                                  ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                'ID: ${_clauseDisplayCode(clause, index)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: t.mono(
                                                  size: 9,
                                                  weight: FontWeight.w700,
                                                  color: t.muted,
                                                  letterSpacing: 0.6,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          clause.title,
                                          style: t.display(
                                            size: 13.5,
                                            weight: FontWeight.w800,
                                            color: t.text,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          clause.body,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.mono(
                                            size: 10.5,
                                            weight: FontWeight.w500,
                                            color: t.muted,
                                            height: 1.35,
                                          ),
                                        ),
                                        if (inserted) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: t.primaryContainer,
                                              border: Border.all(
                                                color: t.lime,
                                                width: 1,
                                              ),
                                            ),
                                            child: Text(
                                              l10n.silClauseLibraryInserted,
                                              style: t.mono(
                                                size: 9.5,
                                                weight: FontWeight.w800,
                                                color: t.onPrimaryContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: inserted ? t.lime : t.panel,
                                      border: Border.all(
                                        color: inserted ? t.lime : t.line,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      inserted ? Icons.check : Icons.add,
                                      size: 15,
                                      color: inserted
                                          ? terminalInkOn(t.lime)
                                          : t.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
