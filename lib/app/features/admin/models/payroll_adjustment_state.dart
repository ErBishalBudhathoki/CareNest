import 'package:freezed_annotation/freezed_annotation.dart';

part 'payroll_adjustment_state.freezed.dart';

// Defensive parsers — API payloads can contain nulls/strings for numbers.
double? _asDouble(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  return double.tryParse(v.toString());
}

DateTime? _asDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

List<String> _asStringList(dynamic v) {
  if (v is! List) return const [];
  return v.map((e) => e.toString()).toList();
}

PayrollActor? _asActor(dynamic v) =>
    v is Map<String, dynamic> ? PayrollActor.fromMap(v) : null;

@freezed
abstract class PayrollActor with _$PayrollActor {
  const factory PayrollActor({String? userId, String? email, String? name}) =
      _PayrollActor;

  // Hand-written defensive parsing (API payloads can contain nulls/strings).
  // A static, not a factory — keeps freezed/json_serializable from
  // generating serialization hooks we don't want.
  static PayrollActor fromMap(Map<String, dynamic> json) => PayrollActor(
    userId: json['userId'] as String?,
    email: json['email'] as String?,
    name: json['name'] as String?,
  );
}

/// One employee's row in an adjustment's audit snapshot.
@freezed
abstract class PayrollAffectedEntry with _$PayrollAffectedEntry {
  const factory PayrollAffectedEntry({
    required String employeeId,
    String? employeeName,
    String? employeeEmail,
    String? payPoint,
    @Default('applied') String status,
    String? skipReason,
    double? beforePayRate,
    double? afterPayRate,
    double? newBaseRate,
    String? overrideEffectiveFrom,
  }) = _PayrollAffectedEntry;

  static PayrollAffectedEntry fromMap(Map<String, dynamic> json) {
    final before = json['before'] as Map<String, dynamic>?;
    final after = json['after'] as Map<String, dynamic>?;
    return PayrollAffectedEntry(
      employeeId: (json['employeeId'] ?? '').toString(),
      employeeName: json['employeeName'] as String?,
      employeeEmail: json['employeeEmail'] as String?,
      payPoint: json['payPoint'] as String?,
      status: (json['status'] ?? 'applied').toString(),
      skipReason: json['skipReason'] as String?,
      beforePayRate: _asDouble(before?['payRate']),
      afterPayRate: _asDouble(after?['payRate']),
      newBaseRate: _asDouble(after?['newBaseRate']),
      overrideEffectiveFrom: after?['overrideEffectiveFrom']?.toString(),
    );
  }
}

/// A payroll adjustment: the full when/who/why/what audit record.
@freezed
abstract class PayrollAdjustmentItem with _$PayrollAdjustmentItem {
  const factory PayrollAdjustmentItem({
    required String id,
    required String name,
    required double percentRaise,
    DateTime? effectiveDate,
    required String reason,
    @Default('business_decision') String source,
    @Default('draft') String status,
    @Default('all') String scopeMode,
    @Default(<String>[]) List<String> scopeEmployeeIds,
    @Default(<String>[]) List<String> scopeLevels,
    @Default(<PayrollAffectedEntry>[]) List<PayrollAffectedEntry> affected,
    PayrollActor? createdBy,
    PayrollActor? appliedBy,
    DateTime? appliedAt,
    PayrollActor? revertedBy,
    DateTime? revertedAt,
    String? revertReason,
    DateTime? createdAt,
  }) = _PayrollAdjustmentItem;

  static PayrollAdjustmentItem fromMap(Map<String, dynamic> json) {
    final scope = json['scope'] as Map<String, dynamic>?;
    return PayrollAdjustmentItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      percentRaise: _asDouble(json['percentRaise']) ?? 0,
      effectiveDate: _asDate(json['effectiveDate']),
      reason: (json['reason'] ?? '').toString(),
      source: (json['source'] ?? 'business_decision').toString(),
      status: (json['status'] ?? 'draft').toString(),
      scopeMode: (scope?['mode'] ?? 'all').toString(),
      scopeEmployeeIds: _asStringList(scope?['employeeIds']),
      scopeLevels: _asStringList(scope?['levels']),
      affected: (json['affected'] is List)
          ? (json['affected'] as List)
                .whereType<Map<String, dynamic>>()
                .map(PayrollAffectedEntry.fromMap)
                .toList()
          : const [],
      createdBy: _asActor(json['createdBy']),
      appliedBy: _asActor(json['appliedBy']),
      appliedAt: _asDate(json['appliedAt']),
      revertedBy: _asActor(json['revertedBy']),
      revertedAt: _asDate(json['revertedAt']),
      revertReason: json['revertReason'] as String?,
      createdAt: _asDate(json['createdAt']),
    );
  }

  // Freezed requires a private constructor when the class declares members.
  const PayrollAdjustmentItem._();

  int get appliedCount => affected.where((e) => e.status == 'applied').length;
}

/// One row of a no-write preview ("who would this raise affect?").
@freezed
abstract class PayrollPreviewRow with _$PayrollPreviewRow {
  const factory PayrollPreviewRow({
    required String employeeId,
    String? employeeName,
    String? employeeEmail,
    String? payPoint,
    double? currentBaseRate,
    double? projectedBaseRate,
    @Default(false) bool raisesLegacyRates,
  }) = _PayrollPreviewRow;

  static PayrollPreviewRow fromMap(Map<String, dynamic> json) =>
      PayrollPreviewRow(
        employeeId: (json['employeeId'] ?? '').toString(),
        employeeName: json['employeeName'] as String?,
        employeeEmail: json['employeeEmail'] as String?,
        payPoint: json['payPoint'] as String?,
        currentBaseRate: _asDouble(json['currentBaseRate']),
        projectedBaseRate: _asDouble(json['projectedBaseRate']),
        raisesLegacyRates: json['raisesLegacyRates'] == true,
      );
}

/// Per-employee cost-model benchmark row.
@freezed
abstract class PayrollBenchmarkRow with _$PayrollBenchmarkRow {
  const factory PayrollBenchmarkRow({
    required String employeeId,
    String? employeeName,
    String? payPoint,
    String? dswLevel,
    String? dswLabel,
    double? modelStandardHourlyRate,
    double? modelCostPerBillableHour,
    double? currentBaseRate,
    double? rateVsModelStandard,
    double? headroom,
    double? headroomPct,
    @Default(false) bool belowCost,
    String? referenceItemName,
    double? referenceCap,
    String? note,
  }) = _PayrollBenchmarkRow;

  static PayrollBenchmarkRow fromMap(Map<String, dynamic> json) {
    final ref = json['referenceItem'] as Map<String, dynamic>?;
    return PayrollBenchmarkRow(
      employeeId: (json['employeeId'] ?? '').toString(),
      employeeName: json['employeeName'] as String?,
      payPoint: json['payPoint'] as String?,
      dswLevel: json['dswLevel'] as String?,
      dswLabel: json['dswLabel'] as String?,
      modelStandardHourlyRate: _asDouble(json['modelStandardHourlyRate']),
      modelCostPerBillableHour: _asDouble(json['modelCostPerBillableHour']),
      currentBaseRate: _asDouble(json['currentBaseRate']),
      rateVsModelStandard: _asDouble(json['rateVsModelStandard']),
      headroom: _asDouble(json['headroom']),
      headroomPct: _asDouble(json['headroomPct']),
      belowCost: json['belowCost'] == true,
      referenceItemName: ref?['supportItemName'] as String?,
      referenceCap: _asDouble(ref?['nationalCap']),
      note: json['note'] as String?,
    );
  }
}

@freezed
abstract class PayrollBenchmarkLevel with _$PayrollBenchmarkLevel {
  const factory PayrollBenchmarkLevel({
    required String level,
    @Default(0) int count,
    double? modelCostPerBillableHour,
  }) = _PayrollBenchmarkLevel;

  static PayrollBenchmarkLevel fromMap(Map<String, dynamic> json) =>
      PayrollBenchmarkLevel(
        level: (json['level'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        modelCostPerBillableHour: _asDouble(json['modelCostPerBillableHour']),
      );
}

@freezed
abstract class PayrollBenchmarkSummary with _$PayrollBenchmarkSummary {
  const factory PayrollBenchmarkSummary({
    String? modelVersion,
    String? referenceItemName,
    double? referenceCap,
    @Default(0) int workforceSize,
    @Default(0) int benchmarked,
    @Default(0) int unmapped,
    @Default(0) int belowCostCount,
    double? averageHeadroom,
    @Default(<PayrollBenchmarkLevel>[]) List<PayrollBenchmarkLevel> byLevel,
    @Default(<PayrollBenchmarkRow>[]) List<PayrollBenchmarkRow> employees,
  }) = _PayrollBenchmarkSummary;

  static PayrollBenchmarkSummary fromMap(Map<String, dynamic> json) {
    final ref = json['referenceItem'] as Map<String, dynamic>?;
    return PayrollBenchmarkSummary(
      modelVersion: json['modelVersion'] as String?,
      referenceItemName: ref?['supportItemName'] as String?,
      referenceCap: _asDouble(ref?['nationalCap']),
      workforceSize: (json['workforceSize'] as num?)?.toInt() ?? 0,
      benchmarked: (json['benchmarked'] as num?)?.toInt() ?? 0,
      unmapped: (json['unmapped'] as num?)?.toInt() ?? 0,
      belowCostCount: (json['belowCostCount'] as num?)?.toInt() ?? 0,
      averageHeadroom: _asDouble(json['averageHeadroom']),
      byLevel: (json['byLevel'] is List)
          ? (json['byLevel'] as List)
                .whereType<Map<String, dynamic>>()
                .map(PayrollBenchmarkLevel.fromMap)
                .toList()
          : const [],
      employees: (json['employees'] is List)
          ? (json['employees'] as List)
                .whereType<Map<String, dynamic>>()
                .map(PayrollBenchmarkRow.fromMap)
                .toList()
          : const [],
    );
  }
}

@freezed
abstract class PayrollAdjustmentState with _$PayrollAdjustmentState {
  const factory PayrollAdjustmentState({
    @Default(<PayrollAdjustmentItem>[]) List<PayrollAdjustmentItem> adjustments,
    @Default(false) bool isLoading,
    @Default(false) bool isMutating,
    String? error,
    @Default(<PayrollPreviewRow>[]) List<PayrollPreviewRow> previewRows,
    @Default(false) bool previewLoading,
    PayrollBenchmarkSummary? benchmark,
    @Default(false) bool benchmarkLoading,
  }) = _PayrollAdjustmentState;
}
