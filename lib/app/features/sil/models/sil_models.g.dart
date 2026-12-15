// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sil_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SILAddress _$SILAddressFromJson(Map<String, dynamic> json) => _SILAddress(
  line1: json['line1'] as String? ?? '',
  line2: json['line2'] as String? ?? '',
  suburb: json['suburb'] as String? ?? '',
  state: json['state'] as String? ?? '',
  postcode: json['postcode'] as String? ?? '',
  country: json['country'] as String? ?? 'Australia',
);

Map<String, dynamic> _$SILAddressToJson(_SILAddress instance) =>
    <String, dynamic>{
      'line1': instance.line1,
      'line2': instance.line2,
      'suburb': instance.suburb,
      'state': instance.state,
      'postcode': instance.postcode,
      'country': instance.country,
    };

_SILRoom _$SILRoomFromJson(Map<String, dynamic> json) => _SILRoom(
  roomId: json['roomId'] as String,
  label: json['label'] as String? ?? '',
  vacant: json['vacant'] as bool? ?? true,
  accessibility:
      (json['accessibility'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$SILRoomToJson(_SILRoom instance) => <String, dynamic>{
  'roomId': instance.roomId,
  'label': instance.label,
  'vacant': instance.vacant,
  'accessibility': instance.accessibility,
};

_SILProperty _$SILPropertyFromJson(Map<String, dynamic> json) => _SILProperty(
  id: json['id'] as String,
  name: json['name'] as String,
  reference: json['reference'] as String? ?? '',
  propertyType: json['propertyType'] as String? ?? 'house',
  silDesignCategory: json['silDesignCategory'] as String? ?? 'basic',
  bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
  maxOccupancy: (json['maxOccupancy'] as num?)?.toInt() ?? 0,
  active: json['active'] as bool? ?? true,
  rooms:
      (json['rooms'] as List<dynamic>?)
          ?.map((e) => SILRoom.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILRoom>[],
  amenities:
      (json['amenities'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  address: json['address'] == null
      ? null
      : SILAddress.fromJson(json['address'] as Map<String, dynamic>),
);

Map<String, dynamic> _$SILPropertyToJson(_SILProperty instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'reference': instance.reference,
      'propertyType': instance.propertyType,
      'silDesignCategory': instance.silDesignCategory,
      'bedrooms': instance.bedrooms,
      'maxOccupancy': instance.maxOccupancy,
      'active': instance.active,
      'rooms': instance.rooms,
      'amenities': instance.amenities,
      'address': instance.address,
    };

_SILOccupancy _$SILOccupancyFromJson(Map<String, dynamic> json) =>
    _SILOccupancy(
      id: json['id'] as String,
      propertyId: json['propertyId'] as String,
      roomId: json['roomId'] as String,
      clientId: json['clientId'] as String,
      status: json['status'] as String? ?? 'active',
      fundingType: json['fundingType'] as String? ?? 'plan_managed',
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
    );

Map<String, dynamic> _$SILOccupancyToJson(_SILOccupancy instance) =>
    <String, dynamic>{
      'id': instance.id,
      'propertyId': instance.propertyId,
      'roomId': instance.roomId,
      'clientId': instance.clientId,
      'status': instance.status,
      'fundingType': instance.fundingType,
      'startDate': instance.startDate,
      'endDate': instance.endDate,
    };

_SILVacancyRoom _$SILVacancyRoomFromJson(Map<String, dynamic> json) =>
    _SILVacancyRoom(
      roomId: json['roomId'] as String,
      label: json['label'] as String? ?? '',
      occupied: json['occupied'] as bool? ?? false,
      accessibility:
          (json['accessibility'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$SILVacancyRoomToJson(_SILVacancyRoom instance) =>
    <String, dynamic>{
      'roomId': instance.roomId,
      'label': instance.label,
      'occupied': instance.occupied,
      'accessibility': instance.accessibility,
    };

_SILVacancyBoard _$SILVacancyBoardFromJson(Map<String, dynamic> json) =>
    _SILVacancyBoard(
      propertyId: json['propertyId'] as String,
      propertyName: json['propertyName'] as String? ?? '',
      totalRooms: (json['totalRooms'] as num?)?.toInt() ?? 0,
      occupiedCount: (json['occupiedCount'] as num?)?.toInt() ?? 0,
      vacantCount: (json['vacantCount'] as num?)?.toInt() ?? 0,
      rooms:
          (json['rooms'] as List<dynamic>?)
              ?.map((e) => SILVacancyRoom.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SILVacancyRoom>[],
    );

Map<String, dynamic> _$SILVacancyBoardToJson(_SILVacancyBoard instance) =>
    <String, dynamic>{
      'propertyId': instance.propertyId,
      'propertyName': instance.propertyName,
      'totalRooms': instance.totalRooms,
      'occupiedCount': instance.occupiedCount,
      'vacantCount': instance.vacantCount,
      'rooms': instance.rooms,
    };

_SILRatioValue _$SILRatioValueFromJson(Map<String, dynamic> json) =>
    _SILRatioValue(
      staff: (json['staff'] as num?)?.toInt() ?? 1,
      participants: (json['participants'] as num?)?.toInt() ?? 1,
    );

Map<String, dynamic> _$SILRatioValueToJson(_SILRatioValue instance) =>
    <String, dynamic>{
      'staff': instance.staff,
      'participants': instance.participants,
    };

_SILRatioAppliesTo _$SILRatioAppliesToFromJson(Map<String, dynamic> json) =>
    _SILRatioAppliesTo(
      propertyIds:
          (json['propertyIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      designCategories:
          (json['designCategories'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$SILRatioAppliesToToJson(_SILRatioAppliesTo instance) =>
    <String, dynamic>{
      'propertyIds': instance.propertyIds,
      'designCategories': instance.designCategories,
    };

_SILRatioRule _$SILRatioRuleFromJson(Map<String, dynamic> json) =>
    _SILRatioRule(
      id: json['id'] as String,
      name: json['name'] as String,
      ratio: json['ratio'] == null
          ? const SILRatioValue()
          : SILRatioValue.fromJson(json['ratio'] as Map<String, dynamic>),
      shiftType: json['shiftType'] as String? ?? 'day',
      appliesTo: json['appliesTo'] == null
          ? const SILRatioAppliesTo()
          : SILRatioAppliesTo.fromJson(
              json['appliesTo'] as Map<String, dynamic>,
            ),
      minParticipants: (json['minParticipants'] as num?)?.toInt() ?? 1,
      maxParticipants: (json['maxParticipants'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );

Map<String, dynamic> _$SILRatioRuleToJson(_SILRatioRule instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'ratio': instance.ratio,
      'shiftType': instance.shiftType,
      'appliesTo': instance.appliesTo,
      'minParticipants': instance.minParticipants,
      'maxParticipants': instance.maxParticipants,
      'isActive': instance.isActive,
    };

_SILRosterEntry _$SILRosterEntryFromJson(Map<String, dynamic> json) =>
    _SILRosterEntry(
      shiftId: json['shiftId'] as String?,
      clientIds:
          (json['clientIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      staffUserIds:
          (json['staffUserIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      shiftType: json['shiftType'] as String? ?? 'day',
      requiredStaff: (json['requiredStaff'] as num?)?.toInt() ?? 1,
      assignedStaff: (json['assignedStaff'] as num?)?.toInt() ?? 0,
      compliance: json['compliance'] as String? ?? 'ok',
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
    );

Map<String, dynamic> _$SILRosterEntryToJson(_SILRosterEntry instance) =>
    <String, dynamic>{
      'shiftId': instance.shiftId,
      'clientIds': instance.clientIds,
      'staffUserIds': instance.staffUserIds,
      'shiftType': instance.shiftType,
      'requiredStaff': instance.requiredStaff,
      'assignedStaff': instance.assignedStaff,
      'compliance': instance.compliance,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
    };

_SILRatioWarning _$SILRatioWarningFromJson(Map<String, dynamic> json) =>
    _SILRatioWarning(
      role: json['role'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );

Map<String, dynamic> _$SILRatioWarningToJson(_SILRatioWarning instance) =>
    <String, dynamic>{'role': instance.role, 'message': instance.message};

_SILRoster _$SILRosterFromJson(Map<String, dynamic> json) => _SILRoster(
  id: json['id'] as String,
  propertyId: json['propertyId'] as String,
  status: json['status'] as String? ?? 'draft',
  weekStarting: json['weekStarting'] as String?,
  entries:
      (json['entries'] as List<dynamic>?)
          ?.map((e) => SILRosterEntry.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILRosterEntry>[],
  ratioWarnings:
      (json['ratioWarnings'] as List<dynamic>?)
          ?.map((e) => SILRatioWarning.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILRatioWarning>[],
);

Map<String, dynamic> _$SILRosterToJson(_SILRoster instance) =>
    <String, dynamic>{
      'id': instance.id,
      'propertyId': instance.propertyId,
      'status': instance.status,
      'weekStarting': instance.weekStarting,
      'entries': instance.entries,
      'ratioWarnings': instance.ratioWarnings,
    };

_SILPriceValidation _$SILPriceValidationFromJson(Map<String, dynamic> json) =>
    _SILPriceValidation(
      passed: json['passed'] as bool? ?? true,
      capApplied: (json['capApplied'] as num?)?.toDouble(),
      type: json['type'] as String?,
      errors:
          (json['errors'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

Map<String, dynamic> _$SILPriceValidationToJson(_SILPriceValidation instance) =>
    <String, dynamic>{
      'passed': instance.passed,
      'capApplied': instance.capApplied,
      'type': instance.type,
      'errors': instance.errors,
    };

_SILQuoteLine _$SILQuoteLineFromJson(Map<String, dynamic> json) =>
    _SILQuoteLine(
      supportNumber: json['supportNumber'] as String,
      supportName: json['supportName'] as String? ?? '',
      shiftType: json['shiftType'] as String? ?? 'day',
      hoursPerWeek: (json['hoursPerWeek'] as num?)?.toDouble() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      gstCode: json['gstCode'] as String? ?? 'P2',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      days:
          (json['days'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const <String>[],
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      priceValidation: json['priceValidation'] == null
          ? const SILPriceValidation()
          : SILPriceValidation.fromJson(
              json['priceValidation'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$SILQuoteLineToJson(_SILQuoteLine instance) =>
    <String, dynamic>{
      'supportNumber': instance.supportNumber,
      'supportName': instance.supportName,
      'shiftType': instance.shiftType,
      'hoursPerWeek': instance.hoursPerWeek,
      'unitPrice': instance.unitPrice,
      'gstCode': instance.gstCode,
      'amount': instance.amount,
      'days': instance.days,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'priceValidation': instance.priceValidation,
    };

_SILQuoteTotals _$SILQuoteTotalsFromJson(Map<String, dynamic> json) =>
    _SILQuoteTotals(
      weeklyHours: (json['weeklyHours'] as num?)?.toDouble() ?? 0,
      weeklyAmount: (json['weeklyAmount'] as num?)?.toDouble() ?? 0,
      annualAmount: (json['annualAmount'] as num?)?.toDouble() ?? 0,
    );

Map<String, dynamic> _$SILQuoteTotalsToJson(_SILQuoteTotals instance) =>
    <String, dynamic>{
      'weeklyHours': instance.weeklyHours,
      'weeklyAmount': instance.weeklyAmount,
      'annualAmount': instance.annualAmount,
    };

_SILQuoteSignature _$SILQuoteSignatureFromJson(Map<String, dynamic> json) =>
    _SILQuoteSignature(
      signedBy: json['signedBy'] as String? ?? '',
      signatoryRole: json['signatoryRole'] as String? ?? 'participant',
      signatureData: json['signatureData'] as String? ?? '',
      signedAt: json['signedAt'] as String?,
      ipAddress: json['ipAddress'] as String? ?? '',
    );

Map<String, dynamic> _$SILQuoteSignatureToJson(_SILQuoteSignature instance) =>
    <String, dynamic>{
      'signedBy': instance.signedBy,
      'signatoryRole': instance.signatoryRole,
      'signatureData': instance.signatureData,
      'signedAt': instance.signedAt,
      'ipAddress': instance.ipAddress,
    };

_SILQuote _$SILQuoteFromJson(Map<String, dynamic> json) => _SILQuote(
  id: json['id'] as String,
  clientId: json['clientId'] as String,
  propertyId: json['propertyId'] as String?,
  status: json['status'] as String? ?? 'draft',
  fundingType: json['fundingType'] as String? ?? 'plan_managed',
  validUntil: json['validUntil'] as String?,
  lines:
      (json['lines'] as List<dynamic>?)
          ?.map((e) => SILQuoteLine.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILQuoteLine>[],
  totals: json['totals'] == null
      ? const SILQuoteTotals()
      : SILQuoteTotals.fromJson(json['totals'] as Map<String, dynamic>),
  rosterOfCareId: json['rosterOfCareId'] as String?,
  signature: json['signature'] == null
      ? null
      : SILQuoteSignature.fromJson(json['signature'] as Map<String, dynamic>),
);

Map<String, dynamic> _$SILQuoteToJson(_SILQuote instance) => <String, dynamic>{
  'id': instance.id,
  'clientId': instance.clientId,
  'propertyId': instance.propertyId,
  'status': instance.status,
  'fundingType': instance.fundingType,
  'validUntil': instance.validUntil,
  'lines': instance.lines,
  'totals': instance.totals,
  'rosterOfCareId': instance.rosterOfCareId,
  'signature': instance.signature,
};

_SILRocSupport _$SILRocSupportFromJson(Map<String, dynamic> json) =>
    _SILRocSupport(
      supportNumber: json['supportNumber'] as String,
      supportName: json['supportName'] as String? ?? '',
      shiftType: json['shiftType'] as String? ?? 'day',
      hoursPerWeek: (json['hoursPerWeek'] as num?)?.toDouble() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      gstCode: json['gstCode'] as String? ?? 'P2',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      days:
          (json['days'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const <String>[],
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
    );

Map<String, dynamic> _$SILRocSupportToJson(_SILRocSupport instance) =>
    <String, dynamic>{
      'supportNumber': instance.supportNumber,
      'supportName': instance.supportName,
      'shiftType': instance.shiftType,
      'hoursPerWeek': instance.hoursPerWeek,
      'unitPrice': instance.unitPrice,
      'gstCode': instance.gstCode,
      'amount': instance.amount,
      'days': instance.days,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
    };

_SILReviewSchedule _$SILReviewScheduleFromJson(Map<String, dynamic> json) =>
    _SILReviewSchedule(
      cadence: json['cadence'] as String? ?? 'quarterly',
      nextReviewDate: json['nextReviewDate'] as String?,
    );

Map<String, dynamic> _$SILReviewScheduleToJson(_SILReviewSchedule instance) =>
    <String, dynamic>{
      'cadence': instance.cadence,
      'nextReviewDate': instance.nextReviewDate,
    };

_SILRosterOfCare _$SILRosterOfCareFromJson(Map<String, dynamic> json) =>
    _SILRosterOfCare(
      id: json['id'] as String,
      clientId: json['clientId'] as String,
      propertyId: json['propertyId'] as String?,
      quoteId: json['quoteId'] as String?,
      status: json['status'] as String? ?? 'draft',
      effectiveFrom: json['effectiveFrom'] as String?,
      effectiveTo: json['effectiveTo'] as String?,
      reviewSchedule: json['reviewSchedule'] == null
          ? const SILReviewSchedule()
          : SILReviewSchedule.fromJson(
              json['reviewSchedule'] as Map<String, dynamic>,
            ),
      supports:
          (json['supports'] as List<dynamic>?)
              ?.map((e) => SILRocSupport.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SILRocSupport>[],
    );

Map<String, dynamic> _$SILRosterOfCareToJson(_SILRosterOfCare instance) =>
    <String, dynamic>{
      'id': instance.id,
      'clientId': instance.clientId,
      'propertyId': instance.propertyId,
      'quoteId': instance.quoteId,
      'status': instance.status,
      'effectiveFrom': instance.effectiveFrom,
      'effectiveTo': instance.effectiveTo,
      'reviewSchedule': instance.reviewSchedule,
      'supports': instance.supports,
    };

_SILServiceAgreement _$SILServiceAgreementFromJson(
  Map<String, dynamic> json,
) => _SILServiceAgreement(
  id: json['id'] as String,
  organizationId: json['organizationId'] as String,
  clientId: json['clientId'] as String,
  propertyId: json['propertyId'] as String?,
  quoteId: json['quoteId'] as String?,
  rosterOfCareId: json['rosterOfCareId'] as String?,
  agreementNumber: json['agreementNumber'] as String,
  agreementType: json['agreementType'] as String? ?? 'sil',
  status: json['status'] as String? ?? 'draft',
  effectiveFrom: json['effectiveFrom'] as String,
  effectiveTo: json['effectiveTo'] as String?,
  signedAt: json['signedAt'] as String?,
  signedByName: json['signedByName'] as String? ?? '',
  signedByRole: json['signedByRole'] as String? ?? 'participant',
  boardAndLodgingWeekly:
      (json['boardAndLodgingWeekly'] as num?)?.toDouble() ?? 0,
  notes: json['notes'] as String? ?? '',
  signedPdfUrl: json['signedPdfUrl'] as String? ?? '',
  customSource: json['customSource'] as String? ?? '',
  sections:
      (json['sections'] as List<dynamic>?)
          ?.map((e) => SILAgreementSection.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILAgreementSection>[],
  history:
      (json['history'] as List<dynamic>?)
          ?.map(
            (e) => SILAgreementHistoryEntry.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <SILAgreementHistoryEntry>[],
  state: json['state'] as String? ?? '',
  calculation: json['calculation'] == null
      ? null
      : SILAgreementCalculation.fromJson(
          json['calculation'] as Map<String, dynamic>,
        ),
  externalSignedPdfUrl: json['externalSignedPdfUrl'] as String? ?? '',
  clauseLibraryIds:
      (json['clauseLibraryIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$SILServiceAgreementToJson(
  _SILServiceAgreement instance,
) => <String, dynamic>{
  'id': instance.id,
  'organizationId': instance.organizationId,
  'clientId': instance.clientId,
  'propertyId': instance.propertyId,
  'quoteId': instance.quoteId,
  'rosterOfCareId': instance.rosterOfCareId,
  'agreementNumber': instance.agreementNumber,
  'agreementType': instance.agreementType,
  'status': instance.status,
  'effectiveFrom': instance.effectiveFrom,
  'effectiveTo': instance.effectiveTo,
  'signedAt': instance.signedAt,
  'signedByName': instance.signedByName,
  'signedByRole': instance.signedByRole,
  'boardAndLodgingWeekly': instance.boardAndLodgingWeekly,
  'notes': instance.notes,
  'signedPdfUrl': instance.signedPdfUrl,
  'customSource': instance.customSource,
  'sections': instance.sections,
  'history': instance.history,
  'state': instance.state,
  'calculation': instance.calculation,
  'externalSignedPdfUrl': instance.externalSignedPdfUrl,
  'clauseLibraryIds': instance.clauseLibraryIds,
};

_SILAgreementSection _$SILAgreementSectionFromJson(Map<String, dynamic> json) =>
    _SILAgreementSection(
      key: json['key'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );

Map<String, dynamic> _$SILAgreementSectionToJson(
  _SILAgreementSection instance,
) => <String, dynamic>{
  'key': instance.key,
  'title': instance.title,
  'body': instance.body,
};

_SILAgreementHistoryEntry _$SILAgreementHistoryEntryFromJson(
  Map<String, dynamic> json,
) => _SILAgreementHistoryEntry(
  at: json['at'] as String?,
  by: json['by'] as String? ?? '',
  action: json['action'] as String? ?? '',
  note: json['note'] as String? ?? '',
);

Map<String, dynamic> _$SILAgreementHistoryEntryToJson(
  _SILAgreementHistoryEntry instance,
) => <String, dynamic>{
  'at': instance.at,
  'by': instance.by,
  'action': instance.action,
  'note': instance.note,
};

_SILAgreementCalcLine _$SILAgreementCalcLineFromJson(
  Map<String, dynamic> json,
) => _SILAgreementCalcLine(
  supportNumber: json['supportNumber'] as String? ?? '',
  supportName: json['supportName'] as String? ?? '',
  shiftType: json['shiftType'] as String? ?? 'day',
  days:
      (json['days'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  hoursPerWeek: (json['hoursPerWeek'] as num?)?.toDouble() ?? 0,
  unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
  phSupportNumber: json['phSupportNumber'] as String? ?? '',
  phSupportName: json['phSupportName'] as String? ?? '',
  phUnitPrice: (json['phUnitPrice'] as num?)?.toDouble(),
  gstCode: json['gstCode'] as String? ?? 'P2',
  weeklyHours: (json['weeklyHours'] as num?)?.toDouble() ?? 0,
  weeklyAmount: (json['weeklyAmount'] as num?)?.toDouble() ?? 0,
  baseOccurrences: (json['baseOccurrences'] as num?)?.toInt() ?? 0,
  phOccurrences: (json['phOccurrences'] as num?)?.toInt() ?? 0,
  baseAmount: (json['baseAmount'] as num?)?.toDouble() ?? 0,
  phAmount: (json['phAmount'] as num?)?.toDouble() ?? 0,
  periodAmount: (json['periodAmount'] as num?)?.toDouble() ?? 0,
  annualisedAmount: (json['annualisedAmount'] as num?)?.toDouble() ?? 0,
  phFallback: json['phFallback'] as bool? ?? false,
  phRated: json['phRated'] as bool? ?? false,
  unscheduled: json['unscheduled'] as bool? ?? false,
  overrideSource: json['overrideSource'] as String? ?? '',
);

Map<String, dynamic> _$SILAgreementCalcLineToJson(
  _SILAgreementCalcLine instance,
) => <String, dynamic>{
  'supportNumber': instance.supportNumber,
  'supportName': instance.supportName,
  'shiftType': instance.shiftType,
  'days': instance.days,
  'hoursPerWeek': instance.hoursPerWeek,
  'unitPrice': instance.unitPrice,
  'phSupportNumber': instance.phSupportNumber,
  'phSupportName': instance.phSupportName,
  'phUnitPrice': instance.phUnitPrice,
  'gstCode': instance.gstCode,
  'weeklyHours': instance.weeklyHours,
  'weeklyAmount': instance.weeklyAmount,
  'baseOccurrences': instance.baseOccurrences,
  'phOccurrences': instance.phOccurrences,
  'baseAmount': instance.baseAmount,
  'phAmount': instance.phAmount,
  'periodAmount': instance.periodAmount,
  'annualisedAmount': instance.annualisedAmount,
  'phFallback': instance.phFallback,
  'phRated': instance.phRated,
  'unscheduled': instance.unscheduled,
  'overrideSource': instance.overrideSource,
};

_SILAgreementPhOccurrence _$SILAgreementPhOccurrenceFromJson(
  Map<String, dynamic> json,
) => _SILAgreementPhOccurrence(
  date: json['date'] as String? ?? '',
  supportNumber: json['supportNumber'] as String? ?? '',
  supportName: json['supportName'] as String? ?? '',
  phSupportNumber: json['phSupportNumber'] as String? ?? '',
  baseUnitPrice: (json['baseUnitPrice'] as num?)?.toDouble() ?? 0,
  phUnitPrice: (json['phUnitPrice'] as num?)?.toDouble() ?? 0,
  hours: (json['hours'] as num?)?.toDouble() ?? 0,
  shifts: (json['shifts'] as num?)?.toInt() ?? 0,
  phFallback: json['phFallback'] as bool? ?? false,
);

Map<String, dynamic> _$SILAgreementPhOccurrenceToJson(
  _SILAgreementPhOccurrence instance,
) => <String, dynamic>{
  'date': instance.date,
  'supportNumber': instance.supportNumber,
  'supportName': instance.supportName,
  'phSupportNumber': instance.phSupportNumber,
  'baseUnitPrice': instance.baseUnitPrice,
  'phUnitPrice': instance.phUnitPrice,
  'hours': instance.hours,
  'shifts': instance.shifts,
  'phFallback': instance.phFallback,
};

_SILAgreementPeriod _$SILAgreementPeriodFromJson(Map<String, dynamic> json) =>
    _SILAgreementPeriod(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
    );

Map<String, dynamic> _$SILAgreementPeriodToJson(_SILAgreementPeriod instance) =>
    <String, dynamic>{'from': instance.from, 'to': instance.to};

_SILAgreementTotals _$SILAgreementTotalsFromJson(Map<String, dynamic> json) =>
    _SILAgreementTotals(
      weeklyHours: (json['weeklyHours'] as num?)?.toDouble() ?? 0,
      weeklyAmount: (json['weeklyAmount'] as num?)?.toDouble() ?? 0,
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 0,
      periodWeeks: (json['periodWeeks'] as num?)?.toDouble() ?? 52,
      periodWeeksExact: (json['periodWeeksExact'] as num?)?.toDouble() ?? 52,
      years: (json['years'] as num?)?.toDouble() ?? 1,
      periodAmount: (json['periodAmount'] as num?)?.toDouble() ?? 0,
      annualisedAmount: (json['annualisedAmount'] as num?)?.toDouble() ?? 0,
      baselineAnnualisedAmount:
          (json['baselineAnnualisedAmount'] as num?)?.toDouble() ?? 0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? 0,
      gstFree: json['gstFree'] as bool? ?? true,
      phOccurrences: (json['phOccurrences'] as num?)?.toInt() ?? 0,
      boardAndLodgingWeekly:
          (json['boardAndLodgingWeekly'] as num?)?.toDouble() ?? 0,
      boardAndLodgingPeriod:
          (json['boardAndLodgingPeriod'] as num?)?.toDouble() ?? 0,
      paymentFrequency: json['paymentFrequency'] as String? ?? 'fortnightly',
    );

Map<String, dynamic> _$SILAgreementTotalsToJson(_SILAgreementTotals instance) =>
    <String, dynamic>{
      'weeklyHours': instance.weeklyHours,
      'weeklyAmount': instance.weeklyAmount,
      'periodDays': instance.periodDays,
      'periodWeeks': instance.periodWeeks,
      'periodWeeksExact': instance.periodWeeksExact,
      'years': instance.years,
      'periodAmount': instance.periodAmount,
      'annualisedAmount': instance.annualisedAmount,
      'baselineAnnualisedAmount': instance.baselineAnnualisedAmount,
      'gstAmount': instance.gstAmount,
      'gstFree': instance.gstFree,
      'phOccurrences': instance.phOccurrences,
      'boardAndLodgingWeekly': instance.boardAndLodgingWeekly,
      'boardAndLodgingPeriod': instance.boardAndLodgingPeriod,
      'paymentFrequency': instance.paymentFrequency,
    };

_SILAgreementCalculation _$SILAgreementCalculationFromJson(
  Map<String, dynamic> json,
) => _SILAgreementCalculation(
  state: json['state'] as String? ?? '',
  period: json['period'] == null
      ? null
      : SILAgreementPeriod.fromJson(json['period'] as Map<String, dynamic>),
  holidays:
      (json['holidays'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  holidaysInPeriod:
      (json['holidaysInPeriod'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  lines:
      (json['lines'] as List<dynamic>?)
          ?.map((e) => SILAgreementCalcLine.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <SILAgreementCalcLine>[],
  phOccurrences:
      (json['phOccurrences'] as List<dynamic>?)
          ?.map(
            (e) => SILAgreementPhOccurrence.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <SILAgreementPhOccurrence>[],
  totals: json['totals'] == null
      ? const SILAgreementTotals()
      : SILAgreementTotals.fromJson(json['totals'] as Map<String, dynamic>),
  partialWeekPolicy: json['partialWeekPolicy'] as String? ?? 'prorata',
  generatedAt: json['generatedAt'] as String?,
);

Map<String, dynamic> _$SILAgreementCalculationToJson(
  _SILAgreementCalculation instance,
) => <String, dynamic>{
  'state': instance.state,
  'period': instance.period,
  'holidays': instance.holidays,
  'holidaysInPeriod': instance.holidaysInPeriod,
  'lines': instance.lines,
  'phOccurrences': instance.phOccurrences,
  'totals': instance.totals,
  'partialWeekPolicy': instance.partialWeekPolicy,
  'generatedAt': instance.generatedAt,
};

_SILClauseStarter _$SILClauseStarterFromJson(Map<String, dynamic> json) =>
    _SILClauseStarter(
      state: json['state'] as String? ?? '',
      stateName: json['stateName'] as String? ?? '',
      stateCode: json['stateCode'] as String? ?? '',
      clauses:
          (json['clauses'] as List<dynamic>?)
              ?.map(
                (e) => SILAgreementSection.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <SILAgreementSection>[],
      states:
          (json['states'] as List<dynamic>?)
              ?.map((e) => SILStateOption.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SILStateOption>[],
    );

Map<String, dynamic> _$SILClauseStarterToJson(_SILClauseStarter instance) =>
    <String, dynamic>{
      'state': instance.state,
      'stateName': instance.stateName,
      'stateCode': instance.stateCode,
      'clauses': instance.clauses,
      'states': instance.states,
    };

_SILClauseLibraryItem _$SILClauseLibraryItemFromJson(
  Map<String, dynamic> json,
) => _SILClauseLibraryItem(
  id: json['id'] as String,
  key: json['key'] as String? ?? '',
  title: json['title'] as String? ?? '',
  body: json['body'] as String? ?? '',
  state: json['state'] as String? ?? '',
  order: (json['order'] as num?)?.toInt() ?? 0,
  isActive: json['isActive'] as bool? ?? true,
  createdBy: json['createdBy'] as String? ?? '',
  updatedBy: json['updatedBy'] as String? ?? '',
  updatedAt: json['updatedAt'] as String?,
);

Map<String, dynamic> _$SILClauseLibraryItemToJson(
  _SILClauseLibraryItem instance,
) => <String, dynamic>{
  'id': instance.id,
  'key': instance.key,
  'title': instance.title,
  'body': instance.body,
  'state': instance.state,
  'order': instance.order,
  'isActive': instance.isActive,
  'createdBy': instance.createdBy,
  'updatedBy': instance.updatedBy,
  'updatedAt': instance.updatedAt,
};

_SILStateOption _$SILStateOptionFromJson(Map<String, dynamic> json) =>
    _SILStateOption(
      code: json['code'] as String,
      name: json['name'] as String? ?? '',
    );

Map<String, dynamic> _$SILStateOptionToJson(_SILStateOption instance) =>
    <String, dynamic>{'code': instance.code, 'name': instance.name};
