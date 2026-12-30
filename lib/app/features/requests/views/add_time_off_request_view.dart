import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/requests/viewmodels/config_viewmodel.dart';
import 'package:carenest/app/features/requests/viewmodels/requests_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AddTimeOffRequestView extends StatelessWidget {
  final String email;

  const AddTimeOffRequestView({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddTimeOffRequestBody(email: email),
    );
  }
}

class _AddTimeOffRequestBody extends ConsumerStatefulWidget {
  final String email;

  const _AddTimeOffRequestBody({required this.email});

  @override
  ConsumerState<_AddTimeOffRequestBody> createState() =>
      _AddTimeOffRequestViewState();
}

class _AddTimeOffRequestViewState
    extends ConsumerState<_AddTimeOffRequestBody> {
  final TextEditingController _noteController = TextEditingController();
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();
  String? selectedType;
  bool _showNoteField = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return Dialog(
          backgroundColor: Colors.transparent,
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.lime,
            borderWidth: 1.5,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16),
                    border: Border.all(color: t.lime, width: 1.5),
                  ),
                  child: Icon(Icons.check_rounded, color: t.lime, size: 32),
                ),
                const SizedBox(height: 14),
                Text(
                  AppLocalizations.of(context)!.requestSent.toUpperCase(),
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppLocalizations.of(context)!.requestSentMessage,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                TerminalActionButton(
                  label: "I'm done",
                  background: t.lime,
                  foreground: terminalInkOn(t.lime),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (selectedType == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.pleaseSelectLeaveType),
          ),
        );
      }
      return;
    }

    if (endDate.isBefore(startDate)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.endDateBeforeStartDate),
          ),
        );
      }
      return;
    }

    setState(() => _isSubmitting = true);

    final details = {
      'timeOffType': selectedType,
      'starts': startDate.toIso8601String(),
      'ends': endDate.toIso8601String(),
    };

    final success = await ref
        .read(requestsViewModelProvider.notifier)
        .createRequest('Time Off', details, _noteController.text);

    if (mounted) setState(() => _isSubmitting = false);

    if (success) {
      if (mounted) _showSuccessDialog();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.failedToCreateRequest),
          ),
        );
      }
    }
  }

  Widget _dateTile(
    BuildContext context, {
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('dd/MM/yyyy').format(date),
                      style: t
                          .mono(
                            size: 13,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.calendar_today_rounded, size: 16, color: t.lime),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final leaveTypesAsync = ref.watch(leaveTypesProvider);
    final daySpan =
        DateTime(endDate.year, endDate.month, endDate.day)
            .difference(
              DateTime(startDate.year, startDate.month, startDate.day),
            )
            .inDays +
        1;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.line, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: t.lime,
              border: Border(bottom: BorderSide(color: t.line, width: 2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.requestTypeTimeOff.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.onPrimary,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        'LEAVE // REQUEST',
                        style: t.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: t.onPrimary.withValues(alpha: 0.8),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: t.onPrimary, size: 22),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TerminalSectionBar(
                    title: '01 // ${l10n.leaveTypeLabel}',
                    trailing: 'REQUIRED',
                    accent: t.lime,
                  ),
                  const SizedBox(height: 10),
                  leaveTypesAsync.when(
                    data: (types) {
                      if (selectedType == null && types.isNotEmpty) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && selectedType == null) {
                            setState(() => selectedType = types.first.name);
                          }
                        });
                      }

                      if (types.isEmpty) {
                        return TerminalPanel(
                          borderColor: t.line,
                          child: Text(
                            l10n.selectLeaveType,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        );
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 8.0;
                          final tileWidth =
                              (constraints.maxWidth - spacing) / 2;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final type in types)
                                SizedBox(
                                  width: tileWidth,
                                  child: Material(
                                    color: selectedType == type.name
                                        ? t.lime
                                        : t.card,
                                    child: InkWell(
                                      onTap: () => setState(
                                        () => selectedType = type.name,
                                      ),
                                      child: Container(
                                        height: 44,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: selectedType == type.name
                                                ? t.lime
                                                : t.line,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          type.name.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.mono(
                                            size: 11,
                                            weight: FontWeight.w800,
                                            color: selectedType == type.name
                                                ? terminalInkOn(t.lime)
                                                : t.muted,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      );
                    },
                    loading: () => Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: t.lime,
                        ),
                      ),
                    ),
                    error: (_, _) => TerminalNoticeBanner(
                      message: l10n.errorLoadingTypes,
                      isError: true,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TerminalSectionBar(
                    title: '02 // DATE RANGE',
                    trailing: daySpan > 0
                        ? '$daySpan DAY${daySpan == 1 ? '' : 'S'}'
                        : 'INVALID',
                    accent: t.cobalt,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _dateTile(
                          context,
                          label: l10n.fromLabel,
                          date: startDate,
                          onTap: () async {
                            final date = await showBauhausDatePicker(
                              context: context,
                              initialDate: startDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() {
                                startDate = date;
                                if (endDate.isBefore(startDate)) {
                                  endDate = startDate;
                                }
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _dateTile(
                          context,
                          label: l10n.toLabel,
                          date: endDate,
                          onTap: () async {
                            final date = await showBauhausDatePicker(
                              context: context,
                              initialDate: endDate,
                              firstDate: startDate,
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() => endDate = date);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TerminalPanel(
                    color: t.orange.withValues(alpha: t.isLight ? 0.08 : 0.1),
                    borderColor: t.orange,
                    stripeColor: t.orange,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: t.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "All requests will be sent for a manager's approval",
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w600,
                              color: t.text,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TerminalSectionBar(
                    title: '03 // REASON & NOTES',
                    trailing: 'OPTIONAL',
                    accent: t.muted,
                  ),
                  const SizedBox(height: 10),
                  if (!_showNoteField)
                    TerminalActionButton(
                      label: 'Add a note',
                      icon: Icons.edit_outlined,
                      outlined: true,
                      borderColor: t.line,
                      foreground: t.text,
                      height: 40,
                      onPressed: () {
                        setState(() => _showNoteField = true);
                      },
                    )
                  else
                    BauhausTextField(
                      controller: _noteController,
                      label: "Note",
                      hintText: 'Type your note here...',
                      maxLines: 4,
                    ),
                ],
              ),
            ),
          ),
          TerminalBottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: BauhausActionButton(
                    text: "Cancel",
                    onPressed: () => Navigator.pop(context),
                    variant: BauhausActionVariant.neutral,
                    isOutlined: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TerminalActionButton(
                    label: "Send for approval",
                    icon: Icons.arrow_forward_rounded,
                    background: t.lime,
                    foreground: terminalInkOn(t.lime),
                    height: 46,
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
