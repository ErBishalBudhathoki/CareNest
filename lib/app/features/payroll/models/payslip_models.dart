/// Persisted payslip record returned by `/api/payroll/payslips`.
class Payslip {
  final String id;
  final String organizationId;
  final String employeeId;
  final String employeeEmail;
  final String firstName;
  final String lastName;
  final String employmentType;
  final double baseRate;
  final String payFrequency;
  final String periodStart;
  final String periodEnd;
  final String payDate;
  final String periodKey;
  final Map<String, dynamic> earnings;
  final Map<String, dynamic> allowances;
  final double grossPay;
  final double paygTax;
  final double superannuation;
  final double netPay;
  final String superFund;
  final String superMemberNumber;
  final String employerName;
  final String employerAbn;
  final Map<String, dynamic> ytd;
  final Map<String, dynamic> leave;
  final List<String> anomalies;
  final String status;
  final String generatedBy;
  final DateTime? generatedAt;

  const Payslip({
    required this.id,
    required this.organizationId,
    required this.employeeId,
    required this.employeeEmail,
    required this.firstName,
    required this.lastName,
    required this.employmentType,
    required this.baseRate,
    required this.payFrequency,
    required this.periodStart,
    required this.periodEnd,
    required this.payDate,
    required this.periodKey,
    required this.earnings,
    required this.allowances,
    required this.grossPay,
    required this.paygTax,
    required this.superannuation,
    required this.netPay,
    required this.superFund,
    required this.superMemberNumber,
    required this.employerName,
    required this.employerAbn,
    required this.ytd,
    required this.leave,
    required this.anomalies,
    required this.status,
    required this.generatedBy,
    this.generatedAt,
  });

  factory Payslip.fromJson(Map<String, dynamic> json) {
    double num_(dynamic value) => (value as num?)?.toDouble() ?? 0;
    Map<String, dynamic> map_(dynamic value) =>
        (value as Map?)?.cast<String, dynamic>() ?? const {};
    final employer = map_(json['employer']);
    return Payslip(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      organizationId: json['organizationId']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeEmail: json['employeeEmail']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      employmentType: json['employmentType']?.toString() ?? '',
      baseRate: num_(json['baseRate']),
      payFrequency: json['payFrequency']?.toString() ?? 'fortnightly',
      periodStart: _dateKey(json['periodStart']),
      periodEnd: _dateKey(json['periodEnd']),
      payDate: _dateKey(json['payDate']),
      periodKey: json['periodKey']?.toString() ?? '',
      earnings: map_(json['earnings']),
      allowances: map_(json['allowances']),
      grossPay: num_(json['grossPay']),
      paygTax: num_(json['paygTax']),
      superannuation: num_(json['superannuation']),
      netPay: num_(json['netPay']),
      superFund: json['superFund']?.toString() ?? '',
      superMemberNumber: json['superMemberNumber']?.toString() ?? '',
      employerName: employer['name']?.toString() ?? '',
      employerAbn: employer['abn']?.toString() ?? '',
      ytd: map_(json['ytd']),
      leave: map_(json['leave']),
      anomalies:
          (json['anomalies'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      status: json['status']?.toString() ?? 'issued',
      generatedBy: json['generatedBy']?.toString() ?? '',
      generatedAt: DateTime.tryParse(json['generatedAt']?.toString() ?? ''),
    );
  }

  String get employeeName =>
      [firstName, lastName].where((p) => p.isNotEmpty).join(' ').trim();

  String get periodLabel => '$periodStart → $periodEnd';

  double _earning(String key) => (earnings[key] as num?)?.toDouble() ?? 0;
  double _allowance(String key) => (allowances[key] as num?)?.toDouble() ?? 0;
  double _ytd(String key) => (ytd[key] as num?)?.toDouble() ?? 0;
  double _leave(String key) => (leave[key] as num?)?.toDouble() ?? 0;

  List<PayslipLine> get earningLines {
    const categories = <(String, String, String, String)>[
      ('ordinary', 'Ordinary', 'ordinaryHours', 'ordinaryPay'),
      ('afternoon', 'Afternoon shift', 'afternoonHours', 'afternoonPay'),
      ('night', 'Night shift', 'nightHours', 'nightPay'),
      ('saturday', 'Saturday', 'saturdayHours', 'saturdayPay'),
      ('sunday', 'Sunday', 'sundayHours', 'sundayPay'),
      (
        'publicHoliday',
        'Public holiday',
        'publicHolidayHours',
        'publicHolidayPay',
      ),
      ('overtime15', 'Overtime (first 2h)', 'overtime15Hours', 'overtime15Pay'),
      ('overtime20', 'Overtime (after 2h)', 'overtime20Hours', 'overtime20Pay'),
      (
        'weeklyOvertime',
        'Weekly overtime',
        'weeklyOvertimeHours',
        'weeklyOvertimePay',
      ),
    ];
    return [
      for (final (_, label, hoursKey, payKey) in categories)
        if (_earning(hoursKey) > 0 || _earning(payKey) > 0)
          PayslipLine(
            label: label,
            hours: _earning(hoursKey),
            amount: _earning(payKey),
          ),
    ];
  }

  List<PayslipLine> get allowanceLines => [
    if (_allowance('meal') > 0)
      PayslipLine(label: 'Meal allowance', amount: _allowance('meal')),
    if (_allowance('sleepover') > 0)
      PayslipLine(
        label: 'Sleepover allowance',
        amount: _allowance('sleepover'),
      ),
    if (_allowance('firstAid') > 0)
      PayslipLine(label: 'First aid allowance', amount: _allowance('firstAid')),
  ];

  double get totalHours => _earning('totalHours');
  double get ytdGross => _ytd('gross');
  double get ytdTax => _ytd('tax');
  double get ytdSuper => _ytd('super');
  double get annualLeaveBalance => _leave('annualBalance');
  double get personalLeaveBalance => _leave('personalBalance');
  double get annualLeaveTaken => _leave('annualTaken');
  double get personalLeaveTaken => _leave('personalTaken');
  double get annualLeaveAccrued => _leave('annualAccrued');
  double get personalLeaveAccrued => _leave('personalAccrued');

  static String _dateKey(dynamic value) {
    if (value == null) return '';
    final text = value.toString();
    if (text.length >= 10 && text[4] == '-') return text.substring(0, 10);
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;
    final month = parsed.month.toString().padLeft(2, '0');
    final day = parsed.day.toString().padLeft(2, '0');
    return '${parsed.year}-$month-$day';
  }
}

class PayslipLine {
  final String label;
  final double hours;
  final double amount;

  const PayslipLine({
    required this.label,
    this.hours = 0,
    required this.amount,
  });
}

class PayslipGenerationSummary {
  final int employees;
  final int payslipsGenerated;
  final int skipped;
  final double totalHours;
  final double totalGrossPay;
  final double totalTax;
  final double totalSuper;
  final double totalNetPay;

  const PayslipGenerationSummary({
    required this.employees,
    required this.payslipsGenerated,
    required this.skipped,
    required this.totalHours,
    required this.totalGrossPay,
    required this.totalTax,
    required this.totalSuper,
    required this.totalNetPay,
  });

  factory PayslipGenerationSummary.fromJson(Map<String, dynamic> json) {
    int int_(String key) => (json[key] as num?)?.toInt() ?? 0;
    double num_(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return PayslipGenerationSummary(
      employees: int_('employees'),
      payslipsGenerated: int_('payslipsGenerated'),
      skipped: int_('skipped'),
      totalHours: num_('totalHours'),
      totalGrossPay: num_('totalGrossPay'),
      totalTax: num_('totalTax'),
      totalSuper: num_('totalSuper'),
      totalNetPay: num_('totalNetPay'),
    );
  }
}
