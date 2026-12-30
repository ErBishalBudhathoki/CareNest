import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/earnings/repositories/earnings_repository.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/pricing/constants/schads_rate_constants.dart';
import 'package:carenest/app/features/pricing/viewmodels/employee_pay_rate_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final RegExp _mongoIdRegex = RegExp(r'^[a-fA-F0-9]{24}$');

class EmployeePayRateView extends ConsumerStatefulWidget {
  final String organizationId;
  final String adminEmail;

  const EmployeePayRateView({
    super.key,
    required this.organizationId,
    required this.adminEmail,
  });

  @override
  ConsumerState<EmployeePayRateView> createState() =>
      _EmployeePayRateViewState();
}

class _EmployeePayRateViewState extends ConsumerState<EmployeePayRateView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _baseRateController = TextEditingController();
  final TextEditingController _standardHoursController =
      TextEditingController();

  // Expanded Rate Controllers
  final TextEditingController _saturdayRateController = TextEditingController();
  final TextEditingController _sundayRateController = TextEditingController();
  final TextEditingController _publicHolidayRateController =
      TextEditingController();
  final TextEditingController _overtimeRateController =
      TextEditingController(); // First 2h
  final TextEditingController _overtimeRate2Controller =
      TextEditingController(); // After 2h
  final TextEditingController _eveningShiftRateController =
      TextEditingController(); // Afternoon Shift
  final TextEditingController _nightShiftRateController =
      TextEditingController(); // Night Shift

  String _payType = 'Hourly';
  String? _selectedLevel;
  String? _selectedPayPoint;
  String? _selectedStream;
  String? _selectedEmploymentType;
  List<String> _selectedAllowances = [];

  // Phase 1 (F1.2): standard ordinary hours per day used by the SCHADS engine
  // for the daily overtime threshold.
  int _standardHoursPerDay = 8;

  String? _activeUserId;
  User? _selectedUser;
  String? _rateWarning;
  void Function(VoidCallback fn)? _dialogSetState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshEmployees(showLoading: true);
    });
  }

  @override
  void dispose() {
    _baseRateController.dispose();
    _standardHoursController.dispose();
    _saturdayRateController.dispose();
    _sundayRateController.dispose();
    _publicHolidayRateController.dispose();
    _overtimeRateController.dispose();
    _overtimeRate2Controller.dispose();
    _eveningShiftRateController.dispose();
    _nightShiftRateController.dispose();
    super.dispose();
  }

  String _displayName(User user) {
    final cleaned = user.name.trim();
    if (cleaned.isNotEmpty &&
        !cleaned.contains('@') &&
        !_mongoIdRegex.hasMatch(cleaned)) {
      return cleaned;
    }
    return 'Employee';
  }

  String _userKey(User user) {
    if (user.id.trim().isNotEmpty) return user.id.trim();
    return user.email.trim();
  }

  String _roleBadge(User user) {
    final jobRole = user.jobRole?.trim();
    if (jobRole != null &&
        jobRole.isNotEmpty &&
        !jobRole.contains('@') &&
        !_mongoIdRegex.hasMatch(jobRole)) {
      return jobRole.toUpperCase();
    }
    final stream = user.stream?.trim();
    if (stream != null && stream.isNotEmpty) {
      if (stream.toLowerCase().contains('social')) return 'SUPPORT WORKER';
      if (stream.toLowerCase().contains('disability'))
        return 'DISABILITY CARER';
      if (stream.toLowerCase().contains('aged')) return 'AGED CARER';
      return stream.toUpperCase();
    }
    final orgRole = user.organizationRole?.trim();
    if (orgRole != null &&
        orgRole.isNotEmpty &&
        !orgRole.contains('@') &&
        !_mongoIdRegex.hasMatch(orgRole)) {
      return orgRole.toUpperCase();
    }
    return 'SUPPORT WORKER';
  }

  Future<void> _refreshEmployees({bool showLoading = false}) async {
    await ref
        .read(employeePayRateViewModelProvider(widget.organizationId).notifier)
        .fetchEmployees(showLoading: showLoading);
  }

  void _updateUi(VoidCallback updates) {
    final localSetState = _dialogSetState;
    if (localSetState != null) {
      localSetState(updates);
      return;
    }
    if (!mounted) return;
    setState(updates);
  }

  void _selectUser(User user, {bool openEditor = true}) {
    setState(() {
      _activeUserId = _userKey(user);
      _selectedUser = user;
      _baseRateController.text = user.payRate != 0.0
          ? user.payRate.toString()
          : '';
      _payType = user.payType ?? 'Hourly';

      _selectedStream = _normalizeStream(user.stream);

      _selectedLevel = null;
      if (_selectedStream != null && user.classificationLevel != null) {
        final levels =
            SchadsRateConstants.levelsForStream[_selectedStream] ?? [];
        if (levels.contains(user.classificationLevel)) {
          _selectedLevel = user.classificationLevel;
        }
      }

      _selectedPayPoint = null;
      if (_selectedStream != null &&
          _selectedLevel != null &&
          user.payPoint != null) {
        final points = SchadsRateConstants.getPayPoints(
          _selectedStream!,
          _selectedLevel!,
        );
        if (points.contains(user.payPoint)) {
          _selectedPayPoint = user.payPoint;
        }
      }

      _selectedEmploymentType = user.employmentType ?? 'Permanent';
      _selectedAllowances = List<String>.from(user.activeAllowances);
      _standardHoursPerDay = user.standardHoursPerDay ?? 8;
      _standardHoursController.text = _standardHoursPerDay.toString();
      _rateWarning = null;

      final rates = user.detailedRates;
      _saturdayRateController.text = rates?.saturdayRate.toString() ?? '';
      _sundayRateController.text = rates?.sundayRate.toString() ?? '';
      _publicHolidayRateController.text =
          rates?.publicHolidayRate.toString() ?? '';
      _overtimeRateController.text = rates?.overtimeRate.toString() ?? '';
      _overtimeRate2Controller.text = rates?.overtimeRate2.toString() ?? '';
      _eveningShiftRateController.text =
          rates?.eveningShiftRate.toString() ?? '';
      _nightShiftRateController.text = rates?.nightShiftRate.toString() ?? '';

      var hasZeroRates = false;
      if (rates != null) {
        if (rates.saturdayRate <= 0 || rates.sundayRate <= 0) {
          hasZeroRates = true;
        }
      }

      if ((rates == null || hasZeroRates) && user.payRate > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _calculateSchadsRates();
        });
      }
    });
    if (openEditor) {
      _showEditDialog();
    }
  }

  String? _normalizeStream(String? stream) {
    if (stream == null) return null;
    final trimmed = stream.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    for (final option in SchadsRateConstants.streams) {
      if (option.toLowerCase() == lower) return option;
    }
    return trimmed;
  }

  // Auto-fill logic based on SCHADS multipliers
  void _calculateSchadsRates() {
    final baseText = _baseRateController.text;
    if (baseText.isEmpty) return;

    final base = double.tryParse(baseText);
    if (base == null) return;

    final isCasual = _selectedEmploymentType == 'Casual';

    // Standard SCHADS multipliers (Permanent):
    // Saturday: 150% (1.5x)
    // Sunday: 200% (2.0x)
    // Public Holiday: 250% (2.5x)
    // Overtime (First 2h): 150% (1.5x)
    // Overtime (After 2h): 200% (2.0x)
    // Afternoon Shift (Evening): 112.5% (1.125x)
    // Night Shift: 115% (1.15x)
    double satMult = 1.5;
    double sunMult = 2.0;
    double phMult = 2.5;
    double ot1Mult = 1.5;
    double ot2Mult = 2.0;
    double eveningMult = 1.125;
    double nightMult = 1.15;

    if (isCasual) {
      satMult = 1.75 / 1.25; // 1.4
      sunMult = 2.25 / 1.25; // 1.8
      phMult = 2.75 / 1.25; // 2.2
      eveningMult = 1.375 / 1.25; // 1.1
      nightMult = 1.40 / 1.25; // 1.12
      ot1Mult = 1.75 / 1.25; // 1.4
      ot2Mult = 2.25 / 1.25; // 1.8
    }

    _saturdayRateController.text = (base * satMult).toStringAsFixed(2);
    _sundayRateController.text = (base * sunMult).toStringAsFixed(2);
    _publicHolidayRateController.text = (base * phMult).toStringAsFixed(2);
    _overtimeRateController.text = (base * ot1Mult).toStringAsFixed(2);
    _overtimeRate2Controller.text = (base * ot2Mult).toStringAsFixed(2);
    _eveningShiftRateController.text = (base * eveningMult).toStringAsFixed(2);
    _nightShiftRateController.text = (base * nightMult).toStringAsFixed(2);
  }

  Future<void> _saveRate() async {
    if (!_formKey.currentState!.validate()) return;

    final baseRate = double.tryParse(_baseRateController.text);
    if (baseRate == null || _selectedUser == null) return;

    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    // Use rootNavigator: true because showDialog defaults to root navigator.
    Navigator.of(context, rootNavigator: true).pop();

    try {
      final repository = ref.read(earningsRepositoryProvider);

      final rates = RatesModel(
        baseRate: baseRate,
        saturdayRate: double.tryParse(_saturdayRateController.text) ?? 0,
        sundayRate: double.tryParse(_sundayRateController.text) ?? 0,
        publicHolidayRate:
            double.tryParse(_publicHolidayRateController.text) ?? 0,
        overtimeRate: double.tryParse(_overtimeRateController.text) ?? 0,
        overtimeRate2: double.tryParse(_overtimeRate2Controller.text) ?? 0,
        nightShiftRate: double.tryParse(_nightShiftRateController.text) ?? 0,
        eveningShiftRate:
            double.tryParse(_eveningShiftRateController.text) ?? 0,
      );

      await repository.setPayRate(
        _selectedUser!.email,
        baseRate,
        _payType,
        rates,
        _selectedLevel,
        _selectedPayPoint,
        _selectedStream,
        _selectedEmploymentType,
        _selectedAllowances,
        widget.organizationId,
        widget.adminEmail,
        _standardHoursPerDay,
      );

      if (mounted) {
        final bg = t.lime;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: bg,
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            content: Text(
              l10n.payRatesUpdatedSuccess,
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(bg),
              ),
            ),
          ),
        );
      }

      await _refreshEmployees(showLoading: false);
    } catch (e) {
      if (mounted) {
        final bg = t.error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: bg,
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            content: Text(
              l10n.errorUpdatingRate(e.toString()),
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(bg),
              ),
            ),
          ),
        );
      }
    }
  }

  void _updateRateFromClassification() {
    if (_selectedStream != null &&
        _selectedLevel != null &&
        _selectedPayPoint != null) {
      final key = '$_selectedStream - $_selectedLevel - $_selectedPayPoint';
      final rate = SchadsRateConstants.rates[key];
      if (rate != null) {
        final finalRate = _selectedEmploymentType == 'Casual'
            ? rate * 1.25
            : rate;

        _updateUi(() {
          _baseRateController.text = finalRate.toStringAsFixed(2);
          _rateWarning = null;
        });
        _calculateSchadsRates();
      }
    }

    // Always recalculate when employment type changes even if classification
    // is incomplete.
    _calculateSchadsRates();
  }

  void _showEditDialog() {
    if (_selectedUser == null) return;
    final displayName = _displayName(_selectedUser!);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, dialogSetState) {
            _dialogSetState = dialogSetState;
            final l10n = AppLocalizations.of(dialogContext)!;
            final t = TerminalTheme.forContext(dialogContext);

            return BauhausDialog(
              maxWidth: 680,
              tone: BauhausDialogTone.primary,
              icon: Icons.badge_outlined,
              title: Text(l10n.setPayRatesTitle(displayName.toUpperCase())),
              content: _buildPayRateForm(dialogContext, t, l10n),
              actions: [
                TerminalActionButton(
                  label: l10n.cancelAction,
                  outlined: true,
                  expand: false,
                  height: 40,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
                TerminalActionButton(
                  label: l10n.saveRatesAction,
                  icon: Icons.save_outlined,
                  expand: false,
                  height: 40,
                  background: t.cobalt,
                  borderColor: t.line,
                  foreground: terminalInkOn(t.cobalt),
                  onPressed: _saveRate,
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      _dialogSetState = null;
    });
  }

  InputDecoration _terminalInputDecoration(
    TerminalThemeContext t, {
    required String label,
    String? helperText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: t.line, width: 1.5),
    );
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      isDense: true,
      filled: true,
      fillColor: t.panel,
      labelStyle: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
      floatingLabelStyle: t.mono(
        size: 11,
        weight: FontWeight.w800,
        color: t.lime,
      ),
      helperStyle: t.mono(size: 10, weight: FontWeight.w500, color: t.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.lime, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.error, width: 2),
      ),
    );
  }

  Widget _buildPayRateForm(
    BuildContext dialogContext,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final levels = _selectedStream == null
        ? const <String>[]
        : (SchadsRateConstants.levelsForStream[_selectedStream!] ??
              const <String>[]);
    final payPoints = (_selectedStream == null || _selectedLevel == null)
        ? const <String>[]
        : SchadsRateConstants.getPayPoints(_selectedStream!, _selectedLevel!);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: l10n.classificationEmploymentSection,
            accent: t.lime,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedStream,
            dropdownColor: t.panel,
            icon: Icon(Icons.expand_more, color: t.text),
            style: t.display(
              size: 13.5,
              weight: FontWeight.w600,
              color: t.text,
            ),
            decoration: _terminalInputDecoration(t, label: l10n.streamLabel),
            isExpanded: true,
            items: SchadsRateConstants.streams
                .map(
                  (s) => DropdownMenuItem<String>(
                    value: s,
                    child: Text(
                      s,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              _updateUi(() {
                _selectedStream = _normalizeStream(val);
                _selectedLevel = null;
                _selectedPayPoint = null;
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedEmploymentType,
            dropdownColor: t.panel,
            icon: Icon(Icons.expand_more, color: t.text),
            style: t.display(
              size: 13.5,
              weight: FontWeight.w600,
              color: t.text,
            ),
            decoration: _terminalInputDecoration(
              t,
              label: l10n.employmentTypeLabel,
            ),
            isExpanded: true,
            items: SchadsRateConstants.employmentTypes
                .map(
                  (type) => DropdownMenuItem<String>(
                    value: type,
                    child: Text(
                      type,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              _updateUi(() {
                _selectedEmploymentType = val;
              });
              _updateRateFromClassification();
            },
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _standardHoursController,
            label: 'Standard hours per day',
            hintText: '8',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (val) {
              final parsed = int.tryParse(val.trim());
              if (parsed != null && parsed > 0) {
                _standardHoursPerDay = parsed;
              }
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Ordinary hours before overtime applies (SCHADS).',
            style: t.mono(size: 10, weight: FontWeight.w500, color: t.muted),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedLevel,
                  dropdownColor: t.panel,
                  icon: Icon(Icons.expand_more, color: t.text),
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: _terminalInputDecoration(
                    t,
                    label: l10n.levelLabel,
                    helperText: _selectedStream == null
                        ? l10n.selectStreamFirstHint
                        : null,
                  ),
                  isExpanded: true,
                  items: levels
                      .map(
                        (level) => DropdownMenuItem<String>(
                          value: level,
                          child: Text(
                            level,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 13.5,
                              weight: FontWeight.w600,
                              color: t.text,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _selectedStream == null
                      ? null
                      : (val) {
                          _updateUi(() {
                            _selectedLevel = val;
                            _selectedPayPoint = null;
                            _rateWarning = null;
                          });
                        },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedPayPoint,
                  dropdownColor: t.panel,
                  icon: Icon(Icons.expand_more, color: t.text),
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: _terminalInputDecoration(
                    t,
                    label: l10n.payPointLabel,
                    helperText:
                        (_selectedStream == null || _selectedLevel == null)
                        ? l10n.selectLevelFirstHint
                        : null,
                  ),
                  isExpanded: true,
                  items: payPoints
                      .map(
                        (pp) => DropdownMenuItem<String>(
                          value: pp,
                          child: Text(
                            pp,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 13.5,
                              weight: FontWeight.w600,
                              color: t.text,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (_selectedStream == null || _selectedLevel == null)
                      ? null
                      : (val) {
                          _updateUi(() {
                            _selectedPayPoint = val;
                          });
                          _updateRateFromClassification();
                        },
                ),
              ),
            ],
          ),
          if (_rateWarning != null) ...[
            const SizedBox(height: 12),
            TerminalNoticeBanner(message: _rateWarning!, label: 'WARN'),
          ],
          const SizedBox(height: 18),
          TerminalSectionBar(title: l10n.baseRateSection, accent: t.lime),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _baseRateController,
                  label: l10n.baseRateHourlyLabel,
                  onChanged: (_) => _calculateSchadsRates(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _payType,
                  dropdownColor: t.panel,
                  icon: Icon(Icons.expand_more, color: t.text),
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: _terminalInputDecoration(
                    t,
                    label: l10n.payTypeLabel,
                  ),
                  isExpanded: true,
                  items: [
                    DropdownMenuItem<String>(
                      value: 'Hourly',
                      child: Text(
                        l10n.hourlyLabel,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                      ),
                    ),
                    DropdownMenuItem<String>(
                      value: 'Salary',
                      child: Text(
                        l10n.salaryLabel,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) _updateUi(() => _payType = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TerminalSectionBar(title: l10n.penaltyRatesSection, accent: t.orange),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _saturdayRateController,
                  label: l10n.saturdayPenaltyLabel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _sundayRateController,
                  label: l10n.sundayPenaltyLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _publicHolidayRateController,
                  label: l10n.publicHolidayPenaltyLabel,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _eveningShiftRateController,
                  label: l10n.eveningShiftLabel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _nightShiftRateController,
                  label: l10n.nightShiftLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TerminalSectionBar(title: l10n.overtimeSection, accent: t.cobalt),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _overtimeRateController,
                  label: l10n.overtimeFirst2hLabel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumericRateField(
                  t: t,
                  l10n: l10n,
                  controller: _overtimeRate2Controller,
                  label: l10n.overtimeAfter2hLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TerminalSectionBar(title: l10n.allowancesSection, accent: t.lime),
          const SizedBox(height: 8),
          ...SchadsRateConstants.allowances.keys.map((allowance) {
            final isSelected = _selectedAllowances.contains(allowance);
            final rate = SchadsRateConstants.allowances[allowance];
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: BauhausCheckboxTile(
                value: isSelected,
                activeColor: t.lime,
                label: '$allowance — \$${(rate ?? 0).toStringAsFixed(2)}',
                onChanged: (checked) {
                  _updateUi(() {
                    if (checked) {
                      if (!_selectedAllowances.contains(allowance)) {
                        _selectedAllowances.add(allowance);
                      }
                    } else {
                      _selectedAllowances.remove(allowance);
                    }
                  });
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildNumericRateField({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required TextEditingController controller,
    required String label,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      style: t
          .mono(size: 13, weight: FontWeight.w700, color: t.text)
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      decoration: _terminalInputDecoration(t, label: label),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return l10n.requiredField;
        }
        if (double.tryParse(value) == null) {
          return l10n.invalidValue;
        }
        return null;
      },
    );
  }

  User? _resolveActiveUser(List<User> employees) {
    if (employees.isEmpty) return null;
    if (_activeUserId != null) {
      for (final user in employees) {
        if (_userKey(user) == _activeUserId) return user;
      }
    }
    return employees.first;
  }

  String _classificationLabel(User user) {
    final parts = <String>[];
    final level = user.classificationLevel?.trim();
    final payPoint = user.payPoint?.trim();
    if (level != null && level.isNotEmpty) parts.add(level.toUpperCase());
    if (payPoint != null && payPoint.isNotEmpty) {
      final compactPoint = payPoint.replaceAll(
        RegExp(r'^Pay Point\s+', caseSensitive: false),
        'PP ',
      );
      parts.add(compactPoint.toUpperCase());
    }
    if (parts.isEmpty) return 'NOT SET';
    return parts.join(' • ');
  }

  String _employmentLabel(User user) {
    final raw = (user.employmentType ?? '').trim();
    if (raw.isEmpty) return 'PERMANENT';
    if (raw.toLowerCase() == 'casual') return 'CASUAL (+25%)';
    return raw.toUpperCase();
  }

  double _penaltyPreview(
    User user, {
    required double? saved,
    required double permMult,
    required double casualMult,
  }) {
    if (saved != null && saved > 0) return saved;
    if (user.payRate <= 0) return 0;
    final isCasual = (user.employmentType ?? '').toLowerCase() == 'casual';
    return user.payRate * (isCasual ? casualMult : permMult);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final employeeState = ref.watch(
      employeePayRateViewModelProvider(widget.organizationId),
    );
    final employees = employeeState.employees;
    final activeUser = _resolveActiveUser(employees);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'PAY RATES',
        centerTitle: false,
        actions: [
          Center(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'SCHADS // 25-26',
                  maxLines: 1,
                  softWrap: false,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.6,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: employeeState.isLoading
          ? Center(
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LOADING PAY RATES...',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : employeeState.error != null
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalNoticeBanner(
                    message: employeeState.error!,
                    label: 'ERROR',
                  ),
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: 'RETRY',
                    icon: Icons.refresh,
                    onPressed: () => _refreshEmployees(showLoading: true),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () => _refreshEmployees(showLoading: false),
              child: employees.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      children: [
                        TerminalPanel(
                          color: t.panel,
                          borderColor: t.line,
                          stripeColor: t.orange,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NO EMPLOYEES FOUND',
                                style: t.display(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Add support workers to configure SCHADS classifications and penalty multipliers.',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                      children: [
                        _buildWorkerSelectorStrip(t, employees, activeUser),
                        const SizedBox(height: 20),
                        if (activeUser != null) ...[
                          _buildClassificationSection(t, l10n, activeUser),
                          const SizedBox(height: 20),
                          _buildPenaltyRatesSection(t, activeUser),
                          if (activeUser.activeAllowances.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            _buildAllowancesSection(t, activeUser),
                          ],
                        ],
                      ],
                    ),
            ),
      bottomNavigationBar: employees.isEmpty
          ? null
          : TerminalBottomActionBar(
              child: TerminalActionButton(
                label: 'UPDATE RATES',
                onPressed: activeUser == null
                    ? null
                    : () => _selectUser(activeUser, openEditor: true),
              ),
            ),
    );
  }

  Widget _buildWorkerSelectorStrip(
    TerminalThemeContext t,
    List<User> employees,
    User? activeUser,
  ) {
    final activeKey = activeUser == null ? null : _userKey(activeUser);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'SELECT WORKER',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              '${employees.length} ACTIVE',
              style: t
                  .mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.6,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: employees.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final user = employees[index];
              final isActive = _userKey(user) == activeKey;
              final name = _displayName(user).toUpperCase();
              final role = _roleBadge(user);

              final cardBg = isActive ? t.primaryContainer : t.panel;
              final borderColor = isActive ? t.lime : t.line;
              final nameColor = isActive ? t.onPrimaryContainer : t.text;
              final ledColor = isActive ? t.lime : t.line;
              final badgeBg = isActive ? t.lime : t.card;
              final badgeFg = isActive ? terminalInkOn(t.lime) : t.muted;

              return Material(
                color: cardBg,
                child: InkWell(
                  onTap: () => _selectUser(user, openEditor: true),
                  child: Container(
                    width: 176,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: borderColor,
                        width: isActive ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 14,
                                  weight: FontWeight.w800,
                                  color: nameColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(width: 8, height: 8, color: ledColor),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            border: isActive
                                ? null
                                : Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w800,
                              color: badgeFg,
                              letterSpacing: 0.5,
                            ),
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
    );
  }

  Widget _buildClassificationSection(
    TerminalThemeContext t,
    AppLocalizations l10n,
    User user,
  ) {
    final hasRate = user.payRate > 0;
    final unitSuffix = user.payType == 'Salary' ? '/ YR' : '/ HR';
    final statusLabel = hasRate ? 'VERIFIED' : 'UNSET';
    final statusColor = hasRate ? t.cobalt : t.orange;
    final hours = user.standardHoursPerDay ?? 8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '01 // RATE CLASSIFICATION',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              statusLabel,
              style: t.mono(
                size: 11,
                weight: FontWeight.w800,
                color: statusColor,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _classificationRow(
                t: t,
                label: 'SCHADS LEVEL',
                value: _classificationLabel(user),
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 10),
              _classificationRow(
                t: t,
                label: 'EMPLOYMENT TYPE',
                value: _employmentLabel(user),
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 10),
              _classificationRow(
                t: t,
                label: 'ORDINARY HOURS',
                value: '$hours HRS / DAY',
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'BASE RATE',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        hasRate
                            ? '\$${user.payRate.toStringAsFixed(2)} $unitSuffix'
                            : l10n.notSetLabel.toUpperCase(),
                        maxLines: 1,
                        style: t
                            .mono(
                              size: 24,
                              weight: FontWeight.w800,
                              color: hasRate ? t.lime : t.orange,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              height: 1.05,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _classificationRow({
    required TerminalThemeContext t,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Text(
          label,
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 12, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }

  Widget _buildPenaltyRatesSection(TerminalThemeContext t, User user) {
    final isCasual = (user.employmentType ?? '').toLowerCase() == 'casual';
    final rates = user.detailedRates;

    final entries = <_PenaltyEntry>[
      _PenaltyEntry(
        title: 'SATURDAY',
        multiplier: isCasual ? '1.40X' : '1.50X',
        amount: _penaltyPreview(
          user,
          saved: rates?.saturdayRate,
          permMult: 1.5,
          casualMult: 1.75 / 1.25,
        ),
        stripe: t.lime,
        chipColor: t.lime,
        filledChip: false,
        amountColor: t.text,
      ),
      _PenaltyEntry(
        title: 'SUNDAY',
        multiplier: isCasual ? '1.80X' : '2.00X',
        amount: _penaltyPreview(
          user,
          saved: rates?.sundayRate,
          permMult: 2.0,
          casualMult: 2.25 / 1.25,
        ),
        stripe: t.lime,
        chipColor: t.lime,
        filledChip: false,
        amountColor: t.text,
      ),
      _PenaltyEntry(
        title: 'PUBLIC HOLIDAY',
        multiplier: isCasual ? '2.20X' : '2.50X',
        amount: _penaltyPreview(
          user,
          saved: rates?.publicHolidayRate,
          permMult: 2.5,
          casualMult: 2.75 / 1.25,
        ),
        stripe: t.orange,
        chipColor: t.orange,
        filledChip: true,
        amountColor: t.orange,
      ),
      _PenaltyEntry(
        title: 'EVENING (18:00–22:00)',
        multiplier: isCasual ? '1.10X' : '1.125X',
        amount: _penaltyPreview(
          user,
          saved: rates?.eveningShiftRate,
          permMult: 1.125,
          casualMult: 1.375 / 1.25,
        ),
        stripe: t.cobalt,
        chipColor: t.text,
        filledChip: false,
        amountColor: t.text,
      ),
      _PenaltyEntry(
        title: 'NIGHT (22:00–06:00)',
        multiplier: isCasual ? '1.12X' : '1.15X',
        amount: _penaltyPreview(
          user,
          saved: rates?.nightShiftRate,
          permMult: 1.15,
          casualMult: 1.40 / 1.25,
        ),
        stripe: t.cobalt,
        chipColor: t.text,
        filledChip: false,
        amountColor: t.text,
      ),
      _PenaltyEntry(
        title: 'OVERTIME (FIRST 2H)',
        multiplier: isCasual ? '1.40X' : '1.50X',
        amount: _penaltyPreview(
          user,
          saved: rates?.overtimeRate,
          permMult: 1.5,
          casualMult: 1.75 / 1.25,
        ),
        stripe: t.orange,
        chipColor: t.orange,
        filledChip: false,
        amountColor: t.text,
      ),
      _PenaltyEntry(
        title: 'OVERTIME (AFTER 2H)',
        multiplier: isCasual ? '1.80X' : '2.00X',
        amount: _penaltyPreview(
          user,
          saved: rates?.overtimeRate2,
          permMult: 2.0,
          casualMult: 2.25 / 1.25,
        ),
        stripe: t.orange,
        chipColor: t.orange,
        filledChip: false,
        amountColor: t.text,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '02 // PENALTY RATES',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              'MULTIPLIER',
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildPenaltyCard(t, entries[i]),
        ],
      ],
    );
  }

  Widget _buildPenaltyCard(TerminalThemeContext t, _PenaltyEntry entry) {
    final badgeBg = entry.filledChip ? entry.chipColor : t.panel;
    final badgeFg = entry.filledChip
        ? terminalInkOn(entry.chipColor)
        : entry.chipColor;
    final badgeBorder = entry.filledChip ? entry.chipColor : t.line;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: entry.stripe,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    border: Border.all(color: badgeBorder, width: 1),
                  ),
                  child: Text(
                    entry.multiplier,
                    style: t
                        .mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: badgeFg,
                          letterSpacing: 0.5,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            entry.amount > 0
                ? '\$${entry.amount.toStringAsFixed(2)} / HR'
                : '-- / HR',
            style: t
                .mono(
                  size: 13,
                  weight: FontWeight.w800,
                  color: entry.amount > 0 ? entry.amountColor : t.muted,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildAllowancesSection(TerminalThemeContext t, User user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '03 // ACTIVE ALLOWANCES',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              '${user.activeAllowances.length} SET',
              style: t.mono(
                size: 11,
                weight: FontWeight.w800,
                color: t.lime,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: user.activeAllowances.map((name) {
              final rate = SchadsRateConstants.allowances[name];
              final label = rate != null
                  ? '$name • \$${rate.toStringAsFixed(2)}'
                  : name;
              return TerminalStatusChip(
                label: label,
                color: t.lime,
                fontSize: 9.5,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _PenaltyEntry {
  final String title;
  final String multiplier;
  final double amount;
  final Color stripe;
  final Color chipColor;
  final bool filledChip;
  final Color amountColor;

  const _PenaltyEntry({
    required this.title,
    required this.multiplier,
    required this.amount,
    required this.stripe,
    required this.chipColor,
    required this.filledChip,
    required this.amountColor,
  });
}
