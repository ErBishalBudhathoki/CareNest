import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/features/training_compliance/models/compliance_checklist.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _ComplianceChecklistViewBody extends ConsumerStatefulWidget {
  const _ComplianceChecklistViewBody();

  @override
  ConsumerState<_ComplianceChecklistViewBody> createState() =>
      _ComplianceChecklistViewState();
}

class _ComplianceChecklistViewState
    extends ConsumerState<_ComplianceChecklistViewBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(complianceViewModelProvider.notifier).loadChecklists();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(complianceViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.complianceChecklistsTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: TerminalTheme.primary),
            )
          : state.checklists.isEmpty
          ? Center(
              child: Text(
                AppLocalizations.of(context)!.noChecklistsMessage,
                style: TerminalTheme.textTheme(context).bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.checklists.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) {
                final checklist = state.checklists[index];
                return _buildChecklistCard(context, checklist);
              },
            ),
    );
  }

  Widget _buildChecklistCard(
    BuildContext context,
    ComplianceChecklist checklist,
  ) {
    final isCompleted = checklist.userStatus?.isCompleted ?? false;
    final totalItems = checklist.items.length;
    final completedItems =
        checklist.userStatus?.itemsStatus.values.where((v) => v).length ?? 0;

    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  checklist.title,
                  style: TerminalTheme.textTheme(context).titleMedium,
                ),
              ),
              if (isCompleted)
                const Icon(
                  Icons.verified,
                  color: TerminalTheme.success,
                  size: 24,
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            checklist.description,
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          const SizedBox(height: BauhausDesign.space3),
          LinearProgressIndicator(
            value: totalItems > 0 ? completedItems / totalItems : 0,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.outline.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(
              isCompleted ? TerminalTheme.success : TerminalTheme.accent,
            ),
            minHeight: 8,
            borderRadius: BorderRadius.zero,
          ),
          const SizedBox(height: BauhausDesign.space3),
          SizedBox(
            width: double.infinity,
            child: BauhausButton(
              text: isCompleted
                  ? AppLocalizations.of(context)!.viewButton
                  : AppLocalizations.of(context)!.startChecklistButton,
              backgroundColor: isCompleted
                  ? TerminalTheme.secondary
                  : TerminalTheme.primary,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChecklistDetailView(checklist: checklist),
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

class _ChecklistDetailViewBody extends ConsumerStatefulWidget {
  final ComplianceChecklist checklist;

  const _ChecklistDetailViewBody({required this.checklist});

  @override
  ConsumerState<_ChecklistDetailViewBody> createState() =>
      _ChecklistDetailViewState();
}

class _ChecklistDetailViewState extends ConsumerState<_ChecklistDetailViewBody> {
  late Map<String, bool> _itemsStatus;

  @override
  void initState() {
    super.initState();
    _itemsStatus = Map.from(widget.checklist.userStatus?.itemsStatus ?? {});
    // Initialize missing items as false
    for (var item in widget.checklist.items) {
      if (!_itemsStatus.containsKey(item.id ?? item.text)) {
        _itemsStatus[item.id ?? item.text] = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.checklist.title,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: widget.checklist.items.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final item = widget.checklist.items[index];
                final itemId = item.id ?? item.text;
                final isChecked = _itemsStatus[itemId] ?? false;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space2,
                    vertical: BauhausDesign.space1,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onPrimary,
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      BauhausCheckbox(
                        value: isChecked,
                        activeColor: TerminalTheme.success,
                        onChanged: (val) {
                          setState(() {
                            _itemsStatus[itemId] = val ?? false;
                          });
                        },
                      ),
                      const SizedBox(width: BauhausDesign.space2),
                      Expanded(
                        child: Text(
                          item.text,
                          style: TerminalTheme.textTheme(context).bodyLarge,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: BauhausButton(
              text: AppLocalizations.of(context)!.saveProgressButton,
              onPressed: () async {
                final isCompleted = widget.checklist.items.every((item) {
                  final itemId = item.id ?? item.text;
                  // If required, must be checked. Assuming all required for now or check isRequired
                  return !item.isRequired || (_itemsStatus[itemId] ?? false);
                });

                final l10n = AppLocalizations.of(context)!;
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                final saved = await ref
                    .read(complianceViewModelProvider.notifier)
                    .updateChecklistStatus(
                      widget.checklist.id!,
                      _itemsStatus,
                      isCompleted,
                    );
                // B47: confirm the save instead of closing silently; stay open on failure.
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      saved
                          ? l10n.checklistProgressSaved
                          : l10n.checklistProgressSaveFailed,
                    ),
                  ),
                );
                if (saved && mounted) navigator.pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ComplianceChecklistView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ComplianceChecklistView extends StatelessWidget {


  const ComplianceChecklistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ComplianceChecklistViewBody(),
    );
  }
}



/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ChecklistDetailView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ChecklistDetailView extends StatelessWidget {
  final ComplianceChecklist checklist;

  const ChecklistDetailView({super.key, required this.checklist});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ChecklistDetailViewBody(checklist: checklist),
    );
  }
}
