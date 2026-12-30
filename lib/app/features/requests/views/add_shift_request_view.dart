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

class AddShiftRequestView extends StatelessWidget {
  final String email;

  const AddShiftRequestView({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddShiftRequestBody(email: email),
    );
  }
}

class _AddShiftRequestBody extends ConsumerStatefulWidget {
  final String email;

  const _AddShiftRequestBody({required this.email});

  @override
  ConsumerState<_AddShiftRequestBody> createState() =>
      _AddShiftRequestViewState();
}

class _AddShiftRequestViewState extends ConsumerState<_AddShiftRequestBody> {
  final TextEditingController _noteController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  DateTime? endDate;
  TimeOfDay startTime = TimeOfDay.now();
  TimeOfDay endTime = TimeOfDay.now();
  bool _showNoteField = false;
  bool _isSubmitting = false;
  String? selectedJob;

  @override
  void initState() {
    super.initState();
    endDate = selectedDate;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// Rolls the end time to the next day when the user picked the same date and
  /// an end time before the start (e.g. SIL night shifts 22:00 -> 02:00).
  DateTime _applyOvernight(DateTime start, DateTime end) {
    final endDay = endDate ?? selectedDate;
    final sameDay =
        endDay.year == selectedDate.year &&
        endDay.month == selectedDate.month &&
        endDay.day == selectedDate.day;
    if (sameDay && end.isBefore(start)) {
      return end.add(const Duration(days: 1));
    }
    return end;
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
                  label: AppLocalizations.of(context)!.imDone,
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
    if (selectedJob == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.pleaseSelectJob),
          ),
        );
      }
      return;
    }

    setState(() => _isSubmitting = true);

    final start = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      startTime.hour,
      startTime.minute,
    );

    final endDateTime = endDate ?? selectedDate;
    var end = DateTime(
      endDateTime.year,
      endDateTime.month,
      endDateTime.day,
      endTime.hour,
      endTime.minute,
    );
    end = _applyOvernight(start, end);

    if (end.isBefore(start)) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.endTimeBeforeStartTime),
          ),
        );
      }
      return;
    }

    final details = {
      'job': selectedJob,
      'starts': start.toIso8601String(),
      'ends': end.toIso8601String(),
    };

    final success = await ref
        .read(requestsViewModelProvider.notifier)
        .createRequest(
          AppLocalizations.of(context)!.requestTypeShift,
          details,
          _noteController.text,
        );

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

  Widget _pickerTile(
    BuildContext context, {
    required IconData icon,
    required String value,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.bg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15, color: t.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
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
    final jobRolesAsync = ref.watch(jobRolesProvider);

    final start = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      startTime.hour,
      startTime.minute,
    );

    final endDateTime = endDate ?? selectedDate;
    var end = DateTime(
      endDateTime.year,
      endDateTime.month,
      endDateTime.day,
      endTime.hour,
      endTime.minute,
    );
    end = _applyOvernight(start, end);

    final duration = end.difference(start);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final totalHoursStr = duration.isNegative
        ? l10n.invalidDuration
        : '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';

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
                        l10n.addShift.toUpperCase(),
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
                        'NDIS // SHIFT',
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
                  TerminalPanel(
                    borderColor: t.line,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalSectionBar(
                          title: '01 // SHIFT WINDOW',
                          trailing: 'REQUIRED',
                          accent: t.lime,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.startsLabel.toUpperCase(),
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _pickerTile(
                                context,
                                icon: Icons.calendar_today_rounded,
                                value: DateFormat(
                                  'dd/MM/yyyy',
                                ).format(selectedDate),
                                onTap: () async {
                                  final date = await showBauhausDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime.now().subtract(
                                      const Duration(days: 30),
                                    ),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 365),
                                    ),
                                  );
                                  if (date != null) {
                                    setState(() {
                                      selectedDate = date;
                                      if (endDate != null &&
                                          endDate!.isBefore(date)) {
                                        endDate = date;
                                      }
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _pickerTile(
                                context,
                                icon: Icons.schedule_rounded,
                                value: startTime.format(context),
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: startTime,
                                    builder: (context, child) => child!,
                                  );
                                  if (time != null) {
                                    setState(() => startTime = time);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.endsLabel.toUpperCase(),
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _pickerTile(
                                context,
                                icon: Icons.calendar_today_rounded,
                                value: DateFormat(
                                  'dd/MM/yyyy',
                                ).format(endDate ?? selectedDate),
                                onTap: () async {
                                  final date = await showBauhausDatePicker(
                                    context: context,
                                    initialDate: endDate ?? selectedDate,
                                    firstDate: selectedDate,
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
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _pickerTile(
                                context,
                                icon: Icons.schedule_rounded,
                                value: endTime.format(context),
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: endTime,
                                    builder: (context, child) => child!,
                                  );
                                  if (time != null) {
                                    setState(() => endTime = time);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: (duration.isNegative ? t.error : t.lime)
                                .withValues(alpha: t.isLight ? 0.14 : 0.14),
                            border: Border.all(
                              color: duration.isNegative ? t.error : t.lime,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.totalHours.toUpperCase(),
                                  style: t.mono(
                                    size: 10.5,
                                    weight: FontWeight.w800,
                                    color: duration.isNegative
                                        ? t.error
                                        : t.lime,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              Text(
                                totalHoursStr,
                                style: t
                                    .mono(
                                      size: 13,
                                      weight: FontWeight.w800,
                                      color: duration.isNegative
                                          ? t.error
                                          : t.text,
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TerminalPanel(
                    borderColor: t.line,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalSectionBar(
                          title: '02 // ${l10n.jobLabel}',
                          trailing: 'REQUIRED',
                          accent: t.cobalt,
                        ),
                        const SizedBox(height: 10),
                        jobRolesAsync.when(
                          data: (roles) {
                            if (selectedJob == null && roles.isNotEmpty) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && selectedJob == null) {
                                  setState(
                                    () => selectedJob = roles.first.title,
                                  );
                                }
                              });
                            }

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: t.bg,
                                border: Border.all(color: t.line, width: 1.5),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedJob,
                                  isExpanded: true,
                                  dropdownColor: t.panel,
                                  iconEnabledColor: t.lime,
                                  hint: Text(
                                    l10n.selectJob,
                                    style: t.mono(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: t.muted,
                                    ),
                                  ),
                                  items: roles.map((role) {
                                    return DropdownMenuItem(
                                      value: role.title,
                                      child: Text(
                                        role.title,
                                        style: t.mono(
                                          size: 12,
                                          weight: FontWeight.w600,
                                          color: t.text,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    setState(() => selectedJob = val);
                                  },
                                ),
                              ),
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
                            message: l10n.errorLoadingRoles,
                            isError: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TerminalPanel(
                    borderColor: t.line,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalSectionBar(
                          title: '03 // NOTES',
                          trailing: 'OPTIONAL',
                          accent: t.muted,
                        ),
                        const SizedBox(height: 10),
                        if (!_showNoteField)
                          TerminalActionButton(
                            label: l10n.addNote,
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
                            label: l10n.noteLabel,
                            hintText: l10n.typeNoteHint,
                            maxLines: 4,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.requestApprovalInfo,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w500,
                      color: t.muted,
                      fontStyle: FontStyle.italic,
                    ),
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
                    text: l10n.cancelButton,
                    onPressed: () => Navigator.pop(context),
                    variant: BauhausActionVariant.neutral,
                    isOutlined: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TerminalActionButton(
                    label: l10n.sendForApproval,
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
