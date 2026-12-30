import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AddHolidayScreen extends ConsumerStatefulWidget {
  final Function(Map<String, String>) addHoliday;
  final List<dynamic> holidays;

  const AddHolidayScreen({
    super.key,
    required this.addHoliday,
    required this.holidays,
  });

  @override
  ConsumerState<AddHolidayScreen> createState() => _AddHolidayScreenState();
}

class _AddHolidayScreenState extends ConsumerState<AddHolidayScreen> {
  static const List<String> _auStates = <String>[
    'NSW',
    'VIC',
    'QLD',
    'WA',
    'SA',
    'TAS',
    'NT',
    'ACT',
  ];

  final TextEditingController _holidayController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _dayController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  DateTime? _selectedDate;
  final Set<String> _selectedStates = <String>{};
  bool _isLoading = false;

  @override
  void dispose() {
    _holidayController.dispose();
    _dateController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showBauhausDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
        _dayController.text = DateFormat('EEEE').format(picked);
      });
    }
  }

  void _toggleState(String code) {
    setState(() {
      if (_selectedStates.contains(code)) {
        _selectedStates.remove(code);
      } else {
        _selectedStates.add(code);
      }
    });
  }

  String _financialYearLabel() {
    final reference = _selectedDate ?? DateTime.now();
    final startYear = reference.month >= 7
        ? reference.year
        : reference.year - 1;
    final endYearShort = ((startYear + 1) % 100).toString().padLeft(2, '0');
    return 'FY $startYear–$endYearShort';
  }

  String _impactSummary() {
    final scope = _selectedStates.isEmpty
        ? 'ALL STATES'
        : (_auStates.where(_selectedStates.contains).join(', '));
    if (_selectedDate != null) {
      final dateLabel = DateFormat(
        'EEE dd MMM yyyy',
      ).format(_selectedDate!).toUpperCase();
      return '$dateLabel · $scope — PUBLIC HOLIDAY NDIS RATE OVERRIDE APPLIES';
    }
    return 'SCOPE: $scope — SELECT A DATE TO STAGE ENTRY. PUBLIC HOLIDAY NDIS PENALTY RATES APPLY';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Add Holiday',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.onPrimary,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  'NDIS // SCHADS',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // System ready telemetry strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border.all(color: t.lime, width: 1.5),
                ),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, color: t.onPrimaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SYSTEM READY // RATE OVERRIDE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: t.onPrimaryContainer,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _financialYearLabel(),
                      style: t
                          .mono(
                            size: 10.5,
                            weight: FontWeight.w800,
                            color: t.onPrimaryContainer,
                            letterSpacing: 0.6,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Main form panel
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FieldLabel(text: 'HOLIDAY NAME', color: t.muted, t: t),
                    const SizedBox(height: 6),
                    BauhausTextField(
                      controller: _holidayController,
                      hintText: 'e.g., Boxing Day',
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a holiday name';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _FieldLabel(text: 'DATE', color: t.muted, t: t),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _selectDate(context),
                      behavior: HitTestBehavior.opaque,
                      child: AbsorbPointer(
                        child: BauhausTextField(
                          controller: _dateController,
                          hintText: 'SELECT DATE',
                          readOnly: true,
                          prefixIcon: Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: t.lime,
                          ),
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '24H',
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please select a date';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),

                    if (_selectedDate != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: t.card,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Row(
                          children: [
                            Container(width: 6, height: 6, color: t.lime),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                DateFormat(
                                  'EEE dd MMM yyyy',
                                ).format(_selectedDate!).toUpperCase(),
                                style: t
                                    .mono(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: t.text,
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
                              'INDEXED',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.lime,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    _FieldLabel(text: 'DAY OF WEEK', color: t.muted, t: t),
                    const SizedBox(height: 6),
                    BauhausTextField(
                      controller: _dayController,
                      hintText: 'Auto-filled based on date',
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Day will be auto-filled';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(
                          child: _FieldLabel(
                            text: 'AUSTRALIAN STATE / TERRITORY',
                            color: t.muted,
                            t: t,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _selectedStates.isEmpty
                              ? 'ALL STATES'
                              : '${_selectedStates.length} SELECTED',
                          style: t
                              .mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.lime,
                                letterSpacing: 0.6,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildStateGrid(t),
                    const SizedBox(height: 8),
                    Text(
                      'Optional jurisdiction tag · custom holidays apply to your organisation.',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Roster impact telemetry notice
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.orange, width: 1.5),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: t.orange,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ROSTER IMPACT TELEMETRY',
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: t.orange,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _impactSummary(),
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: t.text,
                              height: 1.4,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'SAVE HOLIDAY',
          height: 50,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _addHolidayItem,
        ),
      ),
    );
  }

  Widget _buildStateGrid(TerminalThemeContext t) {
    Widget chip(String code) {
      final selected = _selectedStates.contains(code);
      final bg = selected ? t.lime : t.card;
      final fg = selected ? terminalInkOn(bg) : t.text;
      final border = selected ? t.lime : t.line;

      return Expanded(
        child: Material(
          color: bg,
          child: InkWell(
            onTap: () => _toggleState(code),
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: border, width: selected ? 1.5 : 1),
              ),
              child: Text(
                code,
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w800,
                  color: fg,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            chip(_auStates[0]),
            const SizedBox(width: 8),
            chip(_auStates[1]),
            const SizedBox(width: 8),
            chip(_auStates[2]),
            const SizedBox(width: 8),
            chip(_auStates[3]),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            chip(_auStates[4]),
            const SizedBox(width: 8),
            chip(_auStates[5]),
            const SizedBox(width: 8),
            chip(_auStates[6]),
            const SizedBox(width: 8),
            chip(_auStates[7]),
          ],
        ),
      ],
    );
  }

  void _addHolidayItem() async {
    final apiMethod = ref.read(apiMethodProvider);
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final String holiday = _holidayController.text.trim();
    final String date = _dateController.text.trim();
    final String day = _dayController.text.trim();
    final String states = _auStates.where(_selectedStates.contains).join(',');

    final Map<String, String> newHoliday = {
      'Holiday': holiday,
      'Date': date,
      'Day': day,
      if (states.isNotEmpty) 'States': states,
    };

    try {
      var ins = await apiMethod.addHolidayItem(newHoliday);

      if (ins['status'] == 'success' && mounted) {
        debugPrint("Holiday Added");

        widget.addHoliday(newHoliday);

        if (mounted) {
          final t = TerminalTheme.forContext(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'HOLIDAY CREATED SUCCESSFULLY',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
              backgroundColor: t.panel,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
                side: BorderSide(color: t.lime, width: 1.5),
              ),
            ),
          );
          Navigator.pop(context);
        }
      } else {
        debugPrint("Holiday Not Added ${ins['message']}");
        throw Exception('Failed to add holiday');
      }
    } catch (e) {
      if (mounted) {
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'FAILED TO ADD HOLIDAY',
              style: t.mono(
                size: 11,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.6,
              ),
            ),
            backgroundColor: t.panel,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.error, width: 1.5),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final Color color;
  final TerminalThemeContext t;

  const _FieldLabel({required this.text, required this.color, required this.t});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.mono(
        size: 10.5,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: 0.8,
      ),
    );
  }
}
