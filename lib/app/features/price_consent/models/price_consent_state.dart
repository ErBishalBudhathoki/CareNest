import 'package:freezed_annotation/freezed_annotation.dart';

part 'price_consent_state.freezed.dart';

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

int? _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '');
}

ConsentActor? _asActor(dynamic v) =>
    v is Map<String, dynamic> ? ConsentActor.fromMap(v) : null;

/// Who did something (admin actor or responding participant).
@freezed
abstract class ConsentActor with _$ConsentActor {
  const factory ConsentActor({String? userId, String? email, String? name}) =
      _ConsentActor;

  static ConsentActor fromMap(Map<String, dynamic> json) => ConsentActor(
    userId: json['userId'] as String?,
    email: json['email'] as String?,
    name: json['name'] as String?,
  );
}

/// Per-campaign consent tally shown on the campaign list.
@freezed
abstract class ConsentSummary with _$ConsentSummary {
  const factory ConsentSummary({
    @Default(0) int total,
    @Default(0) int consented,
    @Default(0) int declined,
    @Default(0) int pending,
    @Default(0) int noResponse,
  }) = _ConsentSummary;

  static ConsentSummary fromMap(Map<String, dynamic> json) => ConsentSummary(
    total: _asInt(json['total']) ?? 0,
    consented: _asInt(json['consented']) ?? 0,
    declined: _asInt(json['declined']) ?? 0,
    pending: _asInt(json['pending']) ?? 0,
    noResponse: _asInt(json['no_response']) ?? 0,
  );
}

/// A price-change campaign (NDIA participant-agreement event).
@freezed
abstract class PriceChangeCampaignItem with _$PriceChangeCampaignItem {
  const factory PriceChangeCampaignItem({
    required String id,
    required String title,
    required String description,
    DateTime? effectiveDate,
    @Default('business_decision') String source,
    @Default(<String>[]) List<String> supportItemNumbers,
    @Default(<String>[]) List<String> affectedClientIds,
    @Default('draft') String status,
    @Default(ConsentSummary()) ConsentSummary consentSummary,
    ConsentActor? createdBy,
    ConsentActor? sentBy,
    DateTime? sentAt,
    ConsentActor? closedBy,
    DateTime? closedAt,
    String? closeReason,
    DateTime? createdAt,
  }) = _PriceChangeCampaignItem;

  // Freezed requires a private constructor when the class declares members.
  const PriceChangeCampaignItem._();

  static PriceChangeCampaignItem fromMap(Map<String, dynamic> json) {
    final summary = json['consentSummary'];
    return PriceChangeCampaignItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      effectiveDate: _asDate(json['effectiveDate']),
      source: (json['source'] ?? 'business_decision').toString(),
      supportItemNumbers: _asStringList(json['supportItemNumbers']),
      affectedClientIds: _asStringList(json['affectedClientIds']),
      status: (json['status'] ?? 'draft').toString(),
      consentSummary: summary is Map<String, dynamic>
          ? ConsentSummary.fromMap(summary)
          : const ConsentSummary(),
      createdBy: _asActor(json['createdBy']),
      sentBy: _asActor(json['sentBy']),
      sentAt: _asDate(json['sentAt']),
      closedBy: _asActor(json['closedBy']),
      closedAt: _asDate(json['closedAt']),
      closeReason: json['closeReason'] as String?,
      createdAt: _asDate(json['createdAt']),
    );
  }
}

/// One participant's consent record inside a campaign detail.
@freezed
abstract class ConsentRow with _$ConsentRow {
  const factory ConsentRow({
    required String id,
    required String clientId,
    String? clientName,
    @Default('pending') String status,
    String? method,
    DateTime? consentedAt,
    DateTime? respondedAt,
    DateTime? notifiedAt,
    ConsentActor? recordedBy,
    String? evidenceNote,
  }) = _ConsentRow;

  static ConsentRow fromMap(Map<String, dynamic> json) => ConsentRow(
    id: (json['_id'] ?? json['id'] ?? '').toString(),
    clientId: (json['clientId'] ?? '').toString(),
    clientName: json['clientName'] as String?,
    status: (json['status'] ?? 'pending').toString(),
    method: json['method'] as String?,
    consentedAt: _asDate(json['consentedAt']),
    respondedAt: _asDate(json['respondedAt']),
    notifiedAt: _asDate(json['notifiedAt']),
    recordedBy: _asActor(json['recordedBy']),
    evidenceNote: json['evidenceNote'] as String?,
  );
}

/// Campaign + its consent rows.
@freezed
abstract class CampaignDetail with _$CampaignDetail {
  const factory CampaignDetail({
    required PriceChangeCampaignItem campaign,
    @Default(<ConsentRow>[]) List<ConsentRow> consents,
  }) = _CampaignDetail;

  static CampaignDetail fromMap(Map<String, dynamic> json) {
    final campaign = json['campaign'];
    final consents = json['consents'];
    return CampaignDetail(
      campaign: campaign is Map<String, dynamic>
          ? PriceChangeCampaignItem.fromMap(campaign)
          : throw const FormatException('campaign missing'),
      consents: consents is List
          ? consents
                .whereType<Map<String, dynamic>>()
                .map(ConsentRow.fromMap)
                .toList()
          : const [],
    );
  }
}

/// A price change in scope for the logged-in participant (client portal).
@freezed
abstract class MyPriceChange with _$MyPriceChange {
  const factory MyPriceChange({
    required String id,
    required String title,
    required String description,
    DateTime? effectiveDate,
    @Default(<String>[]) List<String> supportItemNumbers,
    @Default('sent') String status,
    ConsentRow? myConsent,
  }) = _MyPriceChange;

  const MyPriceChange._();

  String get myStatus => myConsent?.status ?? 'pending';
  bool get needsResponse => myStatus == 'pending' || myStatus == 'no_response';

  static MyPriceChange fromMap(Map<String, dynamic> json) {
    final my = json['myConsent'];
    return MyPriceChange(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      effectiveDate: _asDate(json['effectiveDate']),
      supportItemNumbers: _asStringList(json['supportItemNumbers']),
      status: (json['status'] ?? 'sent').toString(),
      myConsent: my is Map<String, dynamic> ? ConsentRow.fromMap(my) : null,
    );
  }
}

/// Admin-side view state.
@freezed
abstract class PriceConsentState with _$PriceConsentState {
  const factory PriceConsentState({
    @Default(<PriceChangeCampaignItem>[])
    List<PriceChangeCampaignItem> campaigns,
    @Default(false) bool isLoading,
    @Default(false) bool isMutating,
    String? error,
    CampaignDetail? detail,
    @Default(false) bool detailLoading,
  }) = _PriceConsentState;
}

/// Participant-side view state.
@freezed
abstract class ClientPriceConsentState with _$ClientPriceConsentState {
  const factory ClientPriceConsentState({
    @Default(<MyPriceChange>[]) List<MyPriceChange> myChanges,
    @Default(false) bool isLoading,
    @Default(false) bool isMutating,
    String? error,
  }) = _ClientPriceConsentState;
}
