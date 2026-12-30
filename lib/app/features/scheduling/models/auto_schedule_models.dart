import 'package:flutter/foundation.dart';

class MatchFactor {
  final String name;
  final double score;
  final double weight;
  final String detail;

  const MatchFactor({
    required this.name,
    required this.score,
    required this.weight,
    required this.detail,
  });

  factory MatchFactor.fromJson(Map<String, dynamic> json) => MatchFactor(
    name: json['name']?.toString() ?? '',
    score: (json['score'] as num?)?.toDouble() ?? 0,
    weight: (json['weight'] as num?)?.toDouble() ?? 0,
    detail: json['detail']?.toString() ?? '',
  );
}

@immutable
class AutoScheduleSlot {
  final String slotId;
  final String kind; // 'assignment' | 'sil_shift'
  final String clientId;
  final String clientEmail;
  final String clientName;
  final String date;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final bool highIntensity;
  final String? shiftType;
  final int requiredStaffIndex;
  final Map<String, dynamic>? ndisItem;
  final String? employeeEmail;
  final String? employeeName;
  final double? score;
  final List<MatchFactor> factors;
  final List<String> warnings;
  final String status; // proposed | unfilled | approved | skipped
  final String skipReason;

  const AutoScheduleSlot({
    required this.slotId,
    required this.kind,
    required this.clientId,
    required this.clientEmail,
    required this.clientName,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 0,
    this.highIntensity = false,
    this.shiftType,
    this.requiredStaffIndex = 0,
    this.ndisItem,
    this.employeeEmail,
    this.employeeName,
    this.score,
    this.factors = const [],
    this.warnings = const [],
    this.status = 'unfilled',
    this.skipReason = '',
  });

  factory AutoScheduleSlot.fromJson(Map<String, dynamic> json) {
    final factors = (json['factors'] as List? ?? [])
        .whereType<Map>()
        .map((f) => MatchFactor.fromJson(Map<String, dynamic>.from(f)))
        .toList();
    return AutoScheduleSlot(
      slotId: json['slotId']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'assignment',
      clientId: json['clientId']?.toString() ?? '',
      clientEmail: json['clientEmail']?.toString() ?? '',
      clientName: json['clientName']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
      highIntensity: json['highIntensity'] == true,
      shiftType: json['shiftType']?.toString(),
      requiredStaffIndex: (json['requiredStaffIndex'] as num?)?.toInt() ?? 0,
      ndisItem: json['ndisItem'] is Map
          ? Map<String, dynamic>.from(json['ndisItem'] as Map)
          : null,
      employeeEmail:
          (json['employeeEmail']?.toString().trim().isNotEmpty ?? false)
          ? json['employeeEmail'].toString()
          : null,
      employeeName:
          (json['employeeName']?.toString().trim().isNotEmpty ?? false)
          ? json['employeeName'].toString()
          : null,
      score: (json['score'] as num?)?.toDouble(),
      factors: factors,
      warnings: (json['warnings'] as List? ?? [])
          .map((w) => w.toString())
          .toList(),
      status: json['status']?.toString() ?? 'unfilled',
      skipReason: json['skipReason']?.toString() ?? '',
    );
  }

  bool get isSil => kind == 'sil_shift';
  bool get isProposed => status == 'proposed';
  bool get isApproved => status == 'approved';
  bool get isUnfilled => status == 'unfilled';
  bool get isSkipped => status == 'skipped';

  String get supportLabel {
    final item = ndisItem;
    if (item != null) {
      final name = item['itemName'] ?? item['name'] ?? item['serviceName'];
      final number = item['itemNumber'] ?? item['supportItemNumber'];
      if (name != null && name.toString().trim().isNotEmpty) {
        return number != null && number.toString().trim().isNotEmpty
            ? '$name ($number)'
            : name.toString();
      }
      if (number != null && number.toString().trim().isNotEmpty) {
        return number.toString();
      }
    }
    if (shiftType != null && shiftType!.isNotEmpty) return shiftType!;
    return 'Support';
  }
}

@immutable
class AutoScheduleDraftModel {
  final String id;
  final String periodStart;
  final String periodEnd;
  final String status;
  final List<AutoScheduleSlot> slots;
  final int totalSlots;
  final int filledSlots;
  final int unfilledSlots;
  final int approvedSlots;
  final String createdBy;
  final String? createdAt;
  final String? approvedAt;

  const AutoScheduleDraftModel({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.status,
    required this.slots,
    required this.totalSlots,
    required this.filledSlots,
    required this.unfilledSlots,
    required this.approvedSlots,
    this.createdBy = '',
    this.createdAt,
    this.approvedAt,
  });

  factory AutoScheduleDraftModel.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    final slots = (json['slots'] as List? ?? [])
        .whereType<Map>()
        .map((s) => AutoScheduleSlot.fromJson(Map<String, dynamic>.from(s)))
        .toList();
    return AutoScheduleDraftModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      periodStart: json['periodStart']?.toString() ?? '',
      periodEnd: json['periodEnd']?.toString() ?? '',
      status: json['status']?.toString() ?? 'draft',
      slots: slots,
      totalSlots: (summary['totalSlots'] as num?)?.toInt() ?? slots.length,
      filledSlots:
          (summary['filledSlots'] as num?)?.toInt() ??
          slots.where((s) => s.isProposed).length,
      unfilledSlots:
          (summary['unfilledSlots'] as num?)?.toInt() ??
          slots.where((s) => s.isUnfilled).length,
      approvedSlots:
          (summary['approvedSlots'] as num?)?.toInt() ??
          slots.where((s) => s.isApproved).length,
      createdBy: json['createdBy']?.toString() ?? '',
      createdAt: json['createdAt']?.toString(),
      approvedAt: json['approvedAt']?.toString(),
    );
  }

  String get periodLabel {
    final start = periodStart.length >= 10
        ? periodStart.substring(0, 10)
        : periodStart;
    final end = periodEnd.length >= 10 ? periodEnd.substring(0, 10) : periodEnd;
    return '$start → $end';
  }

  bool get isEditable => status == 'draft' || status == 'partially_approved';
}

@immutable
class DemandPreview {
  final String from;
  final String to;
  final int total;
  final int gaps;
  final int covered;
  final List<Map<String, dynamic>> slots;

  const DemandPreview({
    required this.from,
    required this.to,
    required this.total,
    required this.gaps,
    required this.covered,
    this.slots = const [],
  });

  factory DemandPreview.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    return DemandPreview(
      from: json['from']?.toString() ?? '',
      to: json['to']?.toString() ?? '',
      total: (summary['total'] as num?)?.toInt() ?? 0,
      gaps: (summary['gaps'] as num?)?.toInt() ?? 0,
      covered: (summary['covered'] as num?)?.toInt() ?? 0,
      slots: (json['slots'] as List? ?? [])
          .whereType<Map>()
          .map((s) => Map<String, dynamic>.from(s))
          .toList(),
    );
  }
}

@immutable
class CandidateMatch {
  final String employeeId;
  final String employeeEmail;
  final String employeeName;
  final double score;
  final List<MatchFactor> factors;
  final List<String> warnings;

  const CandidateMatch({
    required this.employeeId,
    required this.employeeEmail,
    required this.employeeName,
    required this.score,
    this.factors = const [],
    this.warnings = const [],
  });

  factory CandidateMatch.fromJson(Map<String, dynamic> json) => CandidateMatch(
    employeeId: json['employeeId']?.toString() ?? '',
    employeeEmail: json['employeeEmail']?.toString() ?? '',
    employeeName: json['employeeName']?.toString() ?? '',
    score: (json['score'] as num?)?.toDouble() ?? 0,
    factors: (json['factors'] as List? ?? [])
        .whereType<Map>()
        .map((f) => MatchFactor.fromJson(Map<String, dynamic>.from(f)))
        .toList(),
    warnings: (json['warnings'] as List? ?? [])
        .map((w) => w.toString())
        .toList(),
  );
}

@immutable
class SlotCandidatesResult {
  final List<CandidateMatch> candidates;
  final String rejectionSummary;

  const SlotCandidatesResult({
    required this.candidates,
    this.rejectionSummary = '',
  });
}

@immutable
class ApprovalFailure {
  final String slotId;
  final String employeeEmail;
  final List<String> reasons;

  const ApprovalFailure({
    required this.slotId,
    required this.employeeEmail,
    required this.reasons,
  });

  factory ApprovalFailure.fromJson(Map<String, dynamic> json) =>
      ApprovalFailure(
        slotId: json['slotId']?.toString() ?? '',
        employeeEmail: json['employeeEmail']?.toString() ?? '',
        reasons: (json['reasons'] as List? ?? [])
            .map((r) => r.toString())
            .toList(),
      );
}

@immutable
class ApprovalResult {
  final int approvedCount;
  final List<ApprovalFailure> failures;
  final AutoScheduleDraftModel? draft;

  const ApprovalResult({
    required this.approvedCount,
    this.failures = const [],
    this.draft,
  });
}
