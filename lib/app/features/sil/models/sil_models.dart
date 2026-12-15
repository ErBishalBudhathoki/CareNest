import 'package:freezed_annotation/freezed_annotation.dart';

part 'sil_models.freezed.dart';
part 'sil_models.g.dart';

// ---------------------------------------------------------------------------
// Property
// ---------------------------------------------------------------------------

@freezed
abstract class SILAddress with _$SILAddress {
  const factory SILAddress({
    @Default('') String line1,
    @Default('') String line2,
    @Default('') String suburb,
    @Default('') String state,
    @Default('') String postcode,
    @Default('Australia') String country,
  }) = _SILAddress;

  factory SILAddress.fromJson(Map<String, dynamic> json) =>
      _$SILAddressFromJson(json);
}

@freezed
abstract class SILRoom with _$SILRoom {
  const factory SILRoom({
    required String roomId,
    @Default('') String label,
    @Default(true) bool vacant,
    @Default(<String>[]) List<String> accessibility,
  }) = _SILRoom;

  factory SILRoom.fromJson(Map<String, dynamic> json) =>
      _$SILRoomFromJson(json);
}

@freezed
abstract class SILProperty with _$SILProperty {
  const factory SILProperty({
    required String id,
    required String name,
    @Default('') String reference,
    @Default('house') String propertyType,
    @Default('basic') String silDesignCategory,
    @Default(0) int bedrooms,
    @Default(0) int maxOccupancy,
    @Default(true) bool active,
    @Default(<SILRoom>[]) List<SILRoom> rooms,
    @Default(<String>[]) List<String> amenities,
    SILAddress? address,
  }) = _SILProperty;

  factory SILProperty.fromJson(Map<String, dynamic> json) =>
      _$SILPropertyFromJson(json);
}

// ---------------------------------------------------------------------------
// Occupancy
// ---------------------------------------------------------------------------

@freezed
abstract class SILOccupancy with _$SILOccupancy {
  const factory SILOccupancy({
    required String id,
    required String propertyId,
    required String roomId,
    required String clientId,
    @Default('active') String status,
    @Default('plan_managed') String fundingType,
    String? startDate,
    String? endDate,
  }) = _SILOccupancy;

  factory SILOccupancy.fromJson(Map<String, dynamic> json) =>
      _$SILOccupancyFromJson(json);
}

@freezed
abstract class SILVacancyRoom with _$SILVacancyRoom {
  const factory SILVacancyRoom({
    required String roomId,
    @Default('') String label,
    @Default(false) bool occupied,
    @Default(<String>[]) List<String> accessibility,
  }) = _SILVacancyRoom;

  factory SILVacancyRoom.fromJson(Map<String, dynamic> json) =>
      _$SILVacancyRoomFromJson(json);
}

@freezed
abstract class SILVacancyBoard with _$SILVacancyBoard {
  const factory SILVacancyBoard({
    required String propertyId,
    @Default('') String propertyName,
    @Default(0) int totalRooms,
    @Default(0) int occupiedCount,
    @Default(0) int vacantCount,
    @Default(<SILVacancyRoom>[]) List<SILVacancyRoom> rooms,
  }) = _SILVacancyBoard;

  factory SILVacancyBoard.fromJson(Map<String, dynamic> json) =>
      _$SILVacancyBoardFromJson(json);
}

// ---------------------------------------------------------------------------
// Ratio rules
// ---------------------------------------------------------------------------

@freezed
abstract class SILRatioValue with _$SILRatioValue {
  const factory SILRatioValue({
    @Default(1) int staff,
    @Default(1) int participants,
  }) = _SILRatioValue;

  factory SILRatioValue.fromJson(Map<String, dynamic> json) =>
      _$SILRatioValueFromJson(json);
}

@freezed
abstract class SILRatioAppliesTo with _$SILRatioAppliesTo {
  const factory SILRatioAppliesTo({
    @Default(<String>[]) List<String> propertyIds,
    @Default(<String>[]) List<String> designCategories,
  }) = _SILRatioAppliesTo;

  factory SILRatioAppliesTo.fromJson(Map<String, dynamic> json) =>
      _$SILRatioAppliesToFromJson(json);
}

@freezed
abstract class SILRatioRule with _$SILRatioRule {
  const factory SILRatioRule({
    required String id,
    required String name,
    @Default(SILRatioValue()) SILRatioValue ratio,
    @Default('day') String shiftType,
    @Default(SILRatioAppliesTo()) SILRatioAppliesTo appliesTo,
    @Default(1) int minParticipants,
    @Default(0) int maxParticipants,
    @Default(true) bool isActive,
  }) = _SILRatioRule;

  factory SILRatioRule.fromJson(Map<String, dynamic> json) =>
      _$SILRatioRuleFromJson(json);
}

// ---------------------------------------------------------------------------
// Roster
// ---------------------------------------------------------------------------

@freezed
abstract class SILRosterEntry with _$SILRosterEntry {
  const factory SILRosterEntry({
    String? shiftId,
    @Default(<String>[]) List<String> clientIds,
    @Default(<String>[]) List<String> staffUserIds,
    @Default('day') String shiftType,
    @Default(1) int requiredStaff,
    @Default(0) int assignedStaff,
    @Default('ok') String compliance,
    String? startTime,
    String? endTime,
  }) = _SILRosterEntry;

  factory SILRosterEntry.fromJson(Map<String, dynamic> json) =>
      _$SILRosterEntryFromJson(json);
}

@freezed
abstract class SILRatioWarning with _$SILRatioWarning {
  const factory SILRatioWarning({
    @Default('') String role,
    @Default('') String message,
  }) = _SILRatioWarning;

  factory SILRatioWarning.fromJson(Map<String, dynamic> json) =>
      _$SILRatioWarningFromJson(json);
}

@freezed
abstract class SILRoster with _$SILRoster {
  const factory SILRoster({
    required String id,
    required String propertyId,
    @Default('draft') String status,
    String? weekStarting,
    @Default(<SILRosterEntry>[]) List<SILRosterEntry> entries,
    @Default(<SILRatioWarning>[]) List<SILRatioWarning> ratioWarnings,
  }) = _SILRoster;

  factory SILRoster.fromJson(Map<String, dynamic> json) =>
      _$SILRosterFromJson(json);
}

// ---------------------------------------------------------------------------
// Quote
// ---------------------------------------------------------------------------

@freezed
abstract class SILPriceValidation with _$SILPriceValidation {
  const factory SILPriceValidation({
    @Default(true) bool passed,
    double? capApplied,
    String? type,
    @Default(<String>[]) List<String> errors,
  }) = _SILPriceValidation;

  factory SILPriceValidation.fromJson(Map<String, dynamic> json) =>
      _$SILPriceValidationFromJson(json);
}

@freezed
abstract class SILQuoteLine with _$SILQuoteLine {
  const factory SILQuoteLine({
    required String supportNumber,
    @Default('') String supportName,
    @Default('day') String shiftType,
    @Default(0) double hoursPerWeek,
    @Default(0) double unitPrice,
    @Default('P2') String gstCode,
    @Default(0) double amount,
    @Default(<String>[]) List<String> days,
    @Default('') String startTime,
    @Default('') String endTime,
    @Default(SILPriceValidation()) SILPriceValidation priceValidation,
  }) = _SILQuoteLine;

  factory SILQuoteLine.fromJson(Map<String, dynamic> json) =>
      _$SILQuoteLineFromJson(json);
}

@freezed
abstract class SILQuoteTotals with _$SILQuoteTotals {
  const factory SILQuoteTotals({
    @Default(0) double weeklyHours,
    @Default(0) double weeklyAmount,
    @Default(0) double annualAmount,
  }) = _SILQuoteTotals;

  factory SILQuoteTotals.fromJson(Map<String, dynamic> json) =>
      _$SILQuoteTotalsFromJson(json);
}

/// Milestone 6.1: Digital E-Signature record for SIL Quotes
@freezed
abstract class SILQuoteSignature with _$SILQuoteSignature {
  const factory SILQuoteSignature({
    @Default('') String signedBy,
    @Default('participant') String signatoryRole,
    @Default('') String signatureData,
    String? signedAt,
    @Default('') String ipAddress,
  }) = _SILQuoteSignature;

  factory SILQuoteSignature.fromJson(Map<String, dynamic> json) =>
      _$SILQuoteSignatureFromJson(json);
}

@freezed
abstract class SILQuote with _$SILQuote {
  const factory SILQuote({
    required String id,
    required String clientId,
    String? propertyId,
    @Default('draft') String status,
    @Default('plan_managed') String fundingType,
    String? validUntil,
    @Default(<SILQuoteLine>[]) List<SILQuoteLine> lines,
    @Default(SILQuoteTotals()) SILQuoteTotals totals,
    String? rosterOfCareId,
    // Milestone 6.1: Digital e-signature metadata
    SILQuoteSignature? signature,
  }) = _SILQuote;

  factory SILQuote.fromJson(Map<String, dynamic> json) =>
      _$SILQuoteFromJson(json);
}

// ---------------------------------------------------------------------------
// Roster of care
// ---------------------------------------------------------------------------

@freezed
abstract class SILRocSupport with _$SILRocSupport {
  const factory SILRocSupport({
    required String supportNumber,
    @Default('') String supportName,
    @Default('day') String shiftType,
    @Default(0) double hoursPerWeek,
    @Default(0) double unitPrice,
    @Default('P2') String gstCode,
    @Default(0) double amount,
    @Default(<String>[]) List<String> days,
    @Default('') String startTime,
    @Default('') String endTime,
  }) = _SILRocSupport;

  factory SILRocSupport.fromJson(Map<String, dynamic> json) =>
      _$SILRocSupportFromJson(json);
}

@freezed
abstract class SILReviewSchedule with _$SILReviewSchedule {
  const factory SILReviewSchedule({
    @Default('quarterly') String cadence,
    String? nextReviewDate,
  }) = _SILReviewSchedule;

  factory SILReviewSchedule.fromJson(Map<String, dynamic> json) =>
      _$SILReviewScheduleFromJson(json);
}

@freezed
abstract class SILRosterOfCare with _$SILRosterOfCare {
  const factory SILRosterOfCare({
    required String id,
    required String clientId,
    String? propertyId,
    String? quoteId,
    @Default('draft') String status,
    String? effectiveFrom,
    String? effectiveTo,
    @Default(SILReviewSchedule()) SILReviewSchedule reviewSchedule,
    @Default(<SILRocSupport>[]) List<SILRocSupport> supports,
  }) = _SILRosterOfCare;

  factory SILRosterOfCare.fromJson(Map<String, dynamic> json) =>
      _$SILRosterOfCareFromJson(json);
}

// ---------------------------------------------------------------------------
// Roster-of-care invoice result
// ---------------------------------------------------------------------------

/// The stamped funding route of a generated invoice (`billing` block from the
/// backend). `artifact` is `claim_csv` for NDIA-managed work and
/// `invoice_pdf` otherwise.
class SILRosterOfCareBillingRoute {
  const SILRosterOfCareBillingRoute({
    this.fundingType = '',
    this.recipientType = '',
    this.artifact = '',
    this.planManagerStakeholderId,
  });

  final String fundingType;
  final String recipientType;
  final String artifact;
  final String? planManagerStakeholderId;

  bool get isClaim => artifact == 'claim_csv';

  factory SILRosterOfCareBillingRoute.fromJson(Map<String, dynamic> json) {
    return SILRosterOfCareBillingRoute(
      fundingType: json['fundingType']?.toString() ?? '',
      recipientType: json['recipientType']?.toString() ?? '',
      artifact: json['artifact']?.toString() ?? '',
      planManagerStakeholderId: json['planManagerStakeholderId']?.toString(),
    );
  }
}

/// Summary returned by `POST /api/sil/rosters-of-care/:id/invoice`.
class SILRosterOfCareInvoice {
  const SILRosterOfCareInvoice({
    required this.invoiceId,
    required this.invoiceNumber,
    this.billing,
    this.isIdempotentReplay,
  });

  final String invoiceId;
  final String invoiceNumber;
  final SILRosterOfCareBillingRoute? billing;
  // Milestone 7.1: Explicit flag indicating whether invoice was retrieved from an existing idempotent replay
  final bool? isIdempotentReplay;

  factory SILRosterOfCareInvoice.fromJson(Map<String, dynamic> json) {
    final billing = json['billing'];
    return SILRosterOfCareInvoice(
      invoiceId: json['invoiceId']?.toString() ?? '',
      invoiceNumber: json['invoiceNumber']?.toString() ?? '',
      billing: billing is Map
          ? SILRosterOfCareBillingRoute.fromJson(
              Map<String, dynamic>.from(billing),
            )
          : null,
      isIdempotentReplay: json['isIdempotentReplay'] == true,
    );
  }
}

// ---------------------------------------------------------------------------
// Service Agreement (Milestone 4.2 Consent Gate)
// ---------------------------------------------------------------------------

@freezed
abstract class SILServiceAgreement with _$SILServiceAgreement {
  const factory SILServiceAgreement({
    required String id,
    required String organizationId,
    required String clientId,
    String? propertyId,
    String? quoteId,
    String? rosterOfCareId,
    required String agreementNumber,
    @Default('sil') String agreementType,
    @Default('draft') String status,
    required String effectiveFrom,
    String? effectiveTo,
    String? signedAt,
    @Default('') String signedByName,
    @Default('participant') String signedByRole,
    @Default(0) double boardAndLodgingWeekly,
    @Default('') String notes,
    @Default('') String signedPdfUrl,
    @Default('') String customSource,
    @Default(<SILAgreementSection>[]) List<SILAgreementSection> sections,
    @Default(<SILAgreementHistoryEntry>[])
    List<SILAgreementHistoryEntry> history,
    @Default('') String state,
    SILAgreementCalculation? calculation,
    @Default('') String externalSignedPdfUrl,
    @Default(<String>[]) List<String> clauseLibraryIds,
  }) = _SILServiceAgreement;

  factory SILServiceAgreement.fromJson(Map<String, dynamic> json) =>
      _$SILServiceAgreementFromJson(_normalizeServiceAgreementJson(json));
}

/// One editable clause section stored on a custom agreement.
@freezed
abstract class SILAgreementSection with _$SILAgreementSection {
  const factory SILAgreementSection({
    @Default('') String key,
    @Default('') String title,
    @Default('') String body,
  }) = _SILAgreementSection;

  factory SILAgreementSection.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementSectionFromJson(json);
}

/// Audit entry in a custom agreement's history.
@freezed
abstract class SILAgreementHistoryEntry with _$SILAgreementHistoryEntry {
  const factory SILAgreementHistoryEntry({
    String? at,
    @Default('') String by,
    @Default('') String action,
    @Default('') String note,
  }) = _SILAgreementHistoryEntry;

  factory SILAgreementHistoryEntry.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementHistoryEntryFromJson(json);
}

/// Snapshot of one agreement line's public-holiday-resolved pricing.
@freezed
abstract class SILAgreementCalcLine with _$SILAgreementCalcLine {
  const factory SILAgreementCalcLine({
    @Default('') String supportNumber,
    @Default('') String supportName,
    @Default('day') String shiftType,
    @Default(<String>[]) List<String> days,
    @Default(0) double hoursPerWeek,
    @Default(0) double unitPrice,
    @Default('') String phSupportNumber,
    @Default('') String phSupportName,
    double? phUnitPrice,
    @Default('P2') String gstCode,
    @Default(0) double weeklyHours,
    @Default(0) double weeklyAmount,
    @Default(0) int baseOccurrences,
    @Default(0) int phOccurrences,
    @Default(0) double baseAmount,
    @Default(0) double phAmount,
    @Default(0) double periodAmount,
    @Default(0) double annualisedAmount,
    @Default(false) bool phFallback,
    @Default(false) bool phRated,
    @Default(false) bool unscheduled,
    @Default('') String overrideSource,
  }) = _SILAgreementCalcLine;

  factory SILAgreementCalcLine.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementCalcLineFromJson(json);
}

/// One scheduled date that fell on a public holiday and was PH-rated.
@freezed
abstract class SILAgreementPhOccurrence with _$SILAgreementPhOccurrence {
  const factory SILAgreementPhOccurrence({
    @Default('') String date,
    @Default('') String supportNumber,
    @Default('') String supportName,
    @Default('') String phSupportNumber,
    @Default(0) double baseUnitPrice,
    @Default(0) double phUnitPrice,
    @Default(0) double hours,
    @Default(0) int shifts,
    @Default(false) bool phFallback,
  }) = _SILAgreementPhOccurrence;

  factory SILAgreementPhOccurrence.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementPhOccurrenceFromJson(json);
}

@freezed
abstract class SILAgreementPeriod with _$SILAgreementPeriod {
  const factory SILAgreementPeriod({
    @Default('') String from,
    @Default('') String to,
  }) = _SILAgreementPeriod;

  factory SILAgreementPeriod.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementPeriodFromJson(json);
}

@freezed
abstract class SILAgreementTotals with _$SILAgreementTotals {
  const factory SILAgreementTotals({
    @Default(0) double weeklyHours,
    @Default(0) double weeklyAmount,
    @Default(0) int periodDays,
    @Default(52) double periodWeeks,
    @Default(52) double periodWeeksExact,
    @Default(1) double years,
    @Default(0) double periodAmount,
    @Default(0) double annualisedAmount,
    @Default(0) double baselineAnnualisedAmount,
    @Default(0) double gstAmount,
    @Default(true) bool gstFree,
    @Default(0) int phOccurrences,
    @Default(0) double boardAndLodgingWeekly,
    @Default(0) double boardAndLodgingPeriod,
    @Default('fortnightly') String paymentFrequency,
  }) = _SILAgreementTotals;

  factory SILAgreementTotals.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementTotalsFromJson(json);
}

/// Engine snapshot for a custom agreement (`ServiceAgreement.custom.calculation`).
@freezed
abstract class SILAgreementCalculation with _$SILAgreementCalculation {
  const factory SILAgreementCalculation({
    @Default('') String state,
    SILAgreementPeriod? period,
    @Default(<String>[]) List<String> holidays,
    @Default(<String>[]) List<String> holidaysInPeriod,
    @Default(<SILAgreementCalcLine>[]) List<SILAgreementCalcLine> lines,
    @Default(<SILAgreementPhOccurrence>[])
    List<SILAgreementPhOccurrence> phOccurrences,
    @Default(SILAgreementTotals()) SILAgreementTotals totals,
    @Default('prorata') String partialWeekPolicy,
    String? generatedAt,
  }) = _SILAgreementCalculation;

  factory SILAgreementCalculation.fromJson(Map<String, dynamic> json) =>
      _$SILAgreementCalculationFromJson(json);
}

/// Built-in starter clause set for a state (clause library endpoint).
@freezed
abstract class SILClauseStarter with _$SILClauseStarter {
  const factory SILClauseStarter({
    @Default('') String state,
    @Default('') String stateName,
    @Default('') String stateCode,
    @Default(<SILAgreementSection>[]) List<SILAgreementSection> clauses,
    @Default(<SILStateOption>[]) List<SILStateOption> states,
  }) = _SILClauseStarter;

  factory SILClauseStarter.fromJson(Map<String, dynamic> json) =>
      _$SILClauseStarterFromJson(json);
}

/// One organisation-owned reusable clause (clause library).
@freezed
abstract class SILClauseLibraryItem with _$SILClauseLibraryItem {
  const factory SILClauseLibraryItem({
    required String id,
    @Default('') String key,
    @Default('') String title,
    @Default('') String body,
    @Default('') String state,
    @Default(0) int order,
    @Default(true) bool isActive,
    @Default('') String createdBy,
    @Default('') String updatedBy,
    String? updatedAt,
  }) = _SILClauseLibraryItem;

  factory SILClauseLibraryItem.fromJson(Map<String, dynamic> json) =>
      _$SILClauseLibraryItemFromJson(json);
}

@freezed
abstract class SILStateOption with _$SILStateOption {
  const factory SILStateOption({
    required String code,
    @Default('') String name,
  }) = _SILStateOption;

  factory SILStateOption.fromJson(Map<String, dynamic> json) =>
      _$SILStateOptionFromJson(json);
}

/// Helper to normalize MongoDB _id and nested signedBy/contribution structures for SILServiceAgreement
Map<String, dynamic> _normalizeServiceAgreementJson(Map<String, dynamic> json) {
  final normalized = Map<String, dynamic>.from(json);
  normalized['id'] ??= json['_id']?.toString() ?? '';
  if (json['clientId'] is Map) {
    normalized['clientId'] =
        json['clientId']['_id']?.toString() ??
        json['clientId']['id']?.toString() ??
        '';
  } else {
    normalized['clientId'] = json['clientId']?.toString() ?? '';
  }
  if (json['propertyId'] is Map) {
    normalized['propertyId'] =
        json['propertyId']['_id']?.toString() ??
        json['propertyId']['id']?.toString();
  }
  if (json['quoteId'] is Map) {
    normalized['quoteId'] =
        json['quoteId']['_id']?.toString() ?? json['quoteId']['id']?.toString();
  }
  if (json['rosterOfCareId'] is Map) {
    normalized['rosterOfCareId'] =
        json['rosterOfCareId']['_id']?.toString() ??
        json['rosterOfCareId']['id']?.toString();
  }
  final signedBy = json['signedBy'] is Map ? json['signedBy'] as Map : null;
  if (signedBy != null) {
    normalized['signedByName'] =
        signedBy['name']?.toString() ?? normalized['signedByName'] ?? '';
    normalized['signedByRole'] =
        signedBy['role']?.toString() ??
        normalized['signedByRole'] ??
        'participant';
  }
  final contrib = json['participantContribution'] is Map
      ? json['participantContribution'] as Map
      : null;
  if (contrib != null) {
    normalized['boardAndLodgingWeekly'] =
        (contrib['boardAndLodgingWeekly'] as num?)?.toDouble() ?? 0.0;
  }
  final custom = json['custom'] is Map ? json['custom'] as Map : null;
  if (custom != null) {
    normalized['customSource'] = custom['source']?.toString() ?? '';
    normalized['sections'] = custom['sections'] is List
        ? custom['sections']
        : const <Map<String, dynamic>>[];
    normalized['history'] = custom['history'] is List
        ? custom['history']
        : const <Map<String, dynamic>>[];
    normalized['externalSignedPdfUrl'] =
        custom['externalSignedPdfUrl']?.toString() ?? '';
    normalized['clauseLibraryIds'] = custom['clauseLibraryIds'] is List
        ? (custom['clauseLibraryIds'] as List)
              .map((id) => id?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toList()
        : const <String>[];
    final calc = custom['calculation'] is Map
        ? custom['calculation'] as Map
        : null;
    if (calc != null) {
      normalized['calculation'] = Map<String, dynamic>.from(calc);
      normalized['state'] = calc['state']?.toString() ?? '';
    } else {
      normalized['calculation'] = null;
      normalized['state'] = '';
    }
  } else {
    normalized['customSource'] = '';
    normalized['sections'] = const <Map<String, dynamic>>[];
    normalized['history'] = const <Map<String, dynamic>>[];
    normalized['externalSignedPdfUrl'] = '';
    normalized['calculation'] = null;
    normalized['state'] = '';
  }
  return normalized;
}
