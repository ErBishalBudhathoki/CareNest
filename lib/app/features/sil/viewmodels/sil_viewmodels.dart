import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';

/// The repositories surface server messages as `Exception: <message>`. These
/// strings are shown to support coordinators in snack bars, so drop the Dart
/// noise and keep the message the API actually wrote.
String silErrorMessage(Object error) {
  if (error is SILConsentRequiredException) {
    return error.message;
  }
  final text = error.toString();
  return text.startsWith('Exception: ') ? text.substring(11) : text;
}

// ---------------------------------------------------------------------------
// Properties + occupancy
// ---------------------------------------------------------------------------

class SILPropertiesState {
  final bool isLoading;
  final String? error;
  final List<SILProperty> properties;
  final List<SILOccupancy> occupancy;
  final SILVacancyBoard? vacancyBoard;

  SILPropertiesState({
    this.isLoading = false,
    this.error,
    this.properties = const [],
    this.occupancy = const [],
    this.vacancyBoard,
  });

  SILPropertiesState copyWith({
    bool? isLoading,
    String? error,
    List<SILProperty>? properties,
    List<SILOccupancy>? occupancy,
    SILVacancyBoard? vacancyBoard,
  }) {
    return SILPropertiesState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      properties: properties ?? this.properties,
      occupancy: occupancy ?? this.occupancy,
      vacancyBoard: vacancyBoard ?? this.vacancyBoard,
    );
  }
}

class SILPropertiesViewModel extends Notifier<SILPropertiesState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILPropertiesState build() {
    ref.watch(silRepositoryProvider);
    return SILPropertiesState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final properties = await _repository.getProperties();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, properties: properties);
    } catch (e) {
      debugPrint('Error loading SIL properties: $e');
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadVacancies(String propertyId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final board = await _repository.getVacancies(propertyId);
      final occupancy = await _repository.getOccupancy(propertyId: propertyId);
      state = state.copyWith(
        isLoading: false,
        vacancyBoard: board,
        occupancy: occupancy,
      );
    } catch (e) {
      debugPrint('Error loading SIL vacancies: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> createProperty(Map<String, dynamic> body) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.createProperty(body);
      await load();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> createOccupancy(Map<String, dynamic> body) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.createOccupancy(body);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> endOccupancy(
    String id, {
    String? endDate,
    String? vacatedReason,
    String? newRoomId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.endOccupancy(
        id,
        endDate: endDate,
        vacatedReason: vacatedReason,
        newRoomId: newRoomId,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final silPropertiesViewModelProvider =
    NotifierProvider<SILPropertiesViewModel, SILPropertiesState>(
      SILPropertiesViewModel.new,
    );

// ---------------------------------------------------------------------------
// Roster
// ---------------------------------------------------------------------------

class SILRosterState {
  final bool isLoading;
  final String? error;
  final SILRoster? roster;

  SILRosterState({this.isLoading = false, this.error, this.roster});

  SILRosterState copyWith({bool? isLoading, String? error, SILRoster? roster}) {
    return SILRosterState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      roster: roster ?? this.roster,
    );
  }
}

class SILRosterViewModel extends Notifier<SILRosterState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILRosterState build() {
    ref.watch(silRepositoryProvider);
    return SILRosterState();
  }

  Future<void> load({
    required String propertyId,
    required String weekStarting,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final roster = await _repository.getRoster(
        propertyId: propertyId,
        weekStarting: weekStarting,
      );
      state = state.copyWith(isLoading: false, roster: roster);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> buildRoster({
    required String propertyId,
    required String weekStarting,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final roster = await _repository.buildRoster(
        propertyId: propertyId,
        weekStarting: weekStarting,
      );
      state = state.copyWith(isLoading: false, roster: roster);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> publish() async {
    final roster = state.roster;
    if (roster == null) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final published = await _repository.publishRoster(roster.id);
      state = state.copyWith(isLoading: false, roster: published);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final silRosterViewModelProvider =
    NotifierProvider<SILRosterViewModel, SILRosterState>(
      SILRosterViewModel.new,
    );

// ---------------------------------------------------------------------------
// Quotes
// ---------------------------------------------------------------------------

class SILQuoteState {
  final bool isLoading;
  final String? error;
  final List<SILQuote> quotes;

  SILQuoteState({this.isLoading = false, this.error, this.quotes = const []});

  SILQuoteState copyWith({
    bool? isLoading,
    String? error,
    List<SILQuote>? quotes,
  }) {
    return SILQuoteState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      quotes: quotes ?? this.quotes,
    );
  }
}

class SILQuoteViewModel extends Notifier<SILQuoteState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILQuoteState build() {
    ref.watch(silRepositoryProvider);
    return SILQuoteState();
  }

  Future<void> load({String? clientId}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final quotes = await _repository.getQuotes(clientId: clientId);
      state = state.copyWith(isLoading: false, quotes: quotes);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<SILQuote?> create(Map<String, dynamic> body) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final quote = await _repository.createQuote(body);
      await load();
      return quote;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  // Milestone 6.1: Digital E-Signature parameters for quote acceptance
  Future<bool> accept(
    String id, {
    String? signedBy,
    String? signatoryRole,
    String? signatureData,
    double? boardAndLodgingWeekly,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final payload = <String, dynamic>{};
      if (signedBy != null && signedBy.trim().isNotEmpty) {
        payload['signedBy'] = signedBy.trim();
      }
      if (signatoryRole != null && signatoryRole.trim().isNotEmpty) {
        payload['signatoryRole'] = signatoryRole.trim();
      }
      if (signatureData != null && signatureData.trim().isNotEmpty) {
        payload['signatureData'] = signatureData.trim();
      }
      if (boardAndLodgingWeekly != null) {
        payload['boardAndLodgingWeekly'] = boardAndLodgingWeekly;
      }
      await _repository.acceptQuote(
        id,
        signatureData: payload.isNotEmpty ? payload : null,
      );
      await load();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return false;
    }
  }

  Future<SILRosterOfCare?> convert(String id, {String? cadence}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final roc = await _repository.convertQuote(id, cadence: cadence);
      await load();
      return roc;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }
}

final silQuoteViewModelProvider =
    NotifierProvider<SILQuoteViewModel, SILQuoteState>(SILQuoteViewModel.new);

// ---------------------------------------------------------------------------
// Rosters of Care & Consent Gate (Milestone 4.2)
// ---------------------------------------------------------------------------

class SILRosterOfCareState {
  final bool isLoading;
  final String? error;
  final List<SILRosterOfCare> rosters;

  SILRosterOfCareState({
    this.isLoading = false,
    this.error,
    this.rosters = const [],
  });

  SILRosterOfCareState copyWith({
    bool? isLoading,
    String? error,
    List<SILRosterOfCare>? rosters,
  }) {
    return SILRosterOfCareState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      rosters: rosters ?? this.rosters,
    );
  }
}

class SILRosterOfCareViewModel extends Notifier<SILRosterOfCareState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILRosterOfCareState build() {
    ref.watch(silRepositoryProvider);
    return SILRosterOfCareState();
  }

  Future<void> load({String? clientId}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final rosters = await _repository.getRostersOfCare(clientId: clientId);
      state = state.copyWith(isLoading: false, rosters: rosters);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
    }
  }

  /// Activates a draft RoC. Subject to Milestone 4.2 Consent Gate requiring
  /// an active signed Service Agreement or an auditable emergency consent bypass.
  Future<SILRosterOfCare?> activate(
    String id, {
    bool bypassConsent = false,
    String? bypassReason,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updated = await _repository.updateRosterOfCare(id, {
        'status': 'active',
        if (bypassConsent) 'bypassConsent': true,
        if (bypassReason != null && bypassReason.isNotEmpty)
          'bypassReason': bypassReason,
      });
      await load();
      return updated;
    } on SILConsentRequiredException {
      state = state.copyWith(isLoading: false);
      rethrow;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  /// Bill one period of an active roster of care with idempotency token support.
  Future<SILRosterOfCareInvoice?> generateInvoice(
    String id, {
    required String from,
    required String to,
    String? dueDate,
    String? idempotencyKey,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final invoice = await _repository.invoiceRosterOfCare(
        id,
        from: from,
        to: to,
        dueDate: dueDate,
        idempotencyKey: idempotencyKey,
      );
      state = state.copyWith(isLoading: false);
      return invoice;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  /// Milestone 7.3: Dispatch a SIL invoice PDF to plan manager or participant.
  Future<Map<String, dynamic>?> dispatchInvoice(
    String id, {
    String? dispatchMethod,
    String? recipientEmail,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _repository.dispatchInvoice(
        id,
        dispatchMethod: dispatchMethod,
        recipientEmail: recipientEmail,
      );
      state = state.copyWith(isLoading: false);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }
}

final silRosterOfCareViewModelProvider =
    NotifierProvider<SILRosterOfCareViewModel, SILRosterOfCareState>(
      SILRosterOfCareViewModel.new,
    );

// ---------------------------------------------------------------------------
// Ratio rules
// ---------------------------------------------------------------------------

class SILRatioRulesState {
  final bool isLoading;
  final String? error;
  final List<SILRatioRule> rules;

  const SILRatioRulesState({
    this.isLoading = false,
    this.error,
    this.rules = const [],
  });

  SILRatioRulesState copyWith({
    bool? isLoading,
    String? error,
    List<SILRatioRule>? rules,
  }) {
    return SILRatioRulesState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      rules: rules ?? this.rules,
    );
  }
}

class SILRatioRulesViewModel extends Notifier<SILRatioRulesState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILRatioRulesState build() {
    ref.watch(silRepositoryProvider);
    return const SILRatioRulesState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final rules = await _repository.getRatioRules();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, rules: rules);
    } catch (e) {
      debugPrint('Error loading ratio rules: $e');
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> saveRule(Map<String, dynamic> body, {String? id}) async {
    if (!ref.mounted) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      if (id == null) {
        await _repository.createRatioRule(body);
      } else {
        await _repository.updateRatioRule(id, body);
      }
      await load();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deactivateRule(String id) async {
    if (!ref.mounted) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.deleteRatioRule(id);
      await load();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final silRatioRulesViewModelProvider =
    NotifierProvider<SILRatioRulesViewModel, SILRatioRulesState>(
      SILRatioRulesViewModel.new,
    );

// ---------------------------------------------------------------------------
// Custom service agreements (#4)
// ---------------------------------------------------------------------------

class SILServiceAgreementsState {
  final bool isLoading;
  final String? error;
  final List<SILServiceAgreement> agreements;

  const SILServiceAgreementsState({
    this.isLoading = false,
    this.error,
    this.agreements = const [],
  });

  SILServiceAgreementsState copyWith({
    bool? isLoading,
    String? error,
    List<SILServiceAgreement>? agreements,
  }) {
    return SILServiceAgreementsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      agreements: agreements ?? this.agreements,
    );
  }
}

class SILServiceAgreementsViewModel
    extends Notifier<SILServiceAgreementsState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILServiceAgreementsState build() {
    ref.watch(silRepositoryProvider);
    return const SILServiceAgreementsState();
  }

  Future<void> load({String? clientId, String? status}) async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final agreements = await _repository.getServiceAgreements(
        clientId: clientId,
        status: status,
      );
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, agreements: agreements);
    } catch (e) {
      debugPrint('Error loading service agreements: $e');
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
    }
  }

  Future<SILServiceAgreement?> save(
    Map<String, dynamic> body, {
    String? id,
  }) async {
    if (!ref.mounted) return null;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final agreement = id == null
          ? await _repository.createServiceAgreement(body)
          : await _repository.updateServiceAgreement(id, body);
      await load();
      return agreement;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  Future<SILServiceAgreement?> sendForSignature(String id) async {
    if (!ref.mounted) return null;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final agreement = await _repository.sendServiceAgreementForSignature(id);
      await load();
      return agreement;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  Future<SILServiceAgreement?> markExternallySigned(
    String id,
    Map<String, dynamic> body,
  ) async {
    if (!ref.mounted) return null;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final agreement = await _repository.markServiceAgreementExternallySigned(
        id,
        body,
      );
      await load();
      return agreement;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }

  /// Fetch the state starter clause set (clause library).
  Future<SILClauseStarter?> loadClauseStarter({
    String? stateCode,
    String? clientId,
    String? nomineeName,
    String? effectiveFrom,
    String? effectiveTo,
    String? paymentFrequency,
  }) async {
    try {
      return await _repository.getAgreementClauseStarter(
        state: stateCode,
        clientId: clientId,
        nomineeName: nomineeName,
        effectiveFrom: effectiveFrom,
        effectiveTo: effectiveTo,
        paymentFrequency: paymentFrequency,
      );
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(error: silErrorMessage(e));
      }
      return null;
    }
  }

  /// Live calculation preview (no persistence).
  Future<SILAgreementCalculation?> preview(Map<String, dynamic> body) async {
    try {
      return await _repository.previewAgreementCalculation(body);
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(error: silErrorMessage(e));
      }
      return null;
    }
  }
}

final silServiceAgreementsViewModelProvider =
    NotifierProvider<SILServiceAgreementsViewModel, SILServiceAgreementsState>(
      SILServiceAgreementsViewModel.new,
    );

// ---------------------------------------------------------------------------
// Organisation clause library (reusable agreement clauses)
// ---------------------------------------------------------------------------

class SILClauseLibraryState {
  final bool isLoading;
  final String? error;
  final List<SILClauseLibraryItem> items;
  final bool includeInactive;

  const SILClauseLibraryState({
    this.isLoading = false,
    this.error,
    this.items = const [],
    this.includeInactive = false,
  });

  SILClauseLibraryState copyWith({
    bool? isLoading,
    String? error,
    List<SILClauseLibraryItem>? items,
    bool? includeInactive,
  }) {
    return SILClauseLibraryState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      items: items ?? this.items,
      includeInactive: includeInactive ?? this.includeInactive,
    );
  }
}

class SILClauseLibraryViewModel extends Notifier<SILClauseLibraryState> {
  SILRepository get _repository => ref.read(silRepositoryProvider);

  @override
  SILClauseLibraryState build() {
    ref.watch(silRepositoryProvider);
    return const SILClauseLibraryState();
  }

  Future<void> load({bool? includeInactive, String? stateCode}) async {
    if (!ref.mounted) return;
    final inactive = includeInactive ?? state.includeInactive;
    state = state.copyWith(
      isLoading: true,
      error: null,
      includeInactive: inactive,
    );
    try {
      final items = await _repository.getAgreementClauseLibrary(
        includeInactive: inactive,
        state: stateCode,
      );
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, items: items);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
    }
  }

  Future<bool> save(Map<String, dynamic> body, {String? id}) async {
    if (!ref.mounted) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      if (id == null) {
        await _repository.createAgreementClause(body);
      } else {
        await _repository.updateAgreementClause(id, body);
      }
      await load();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return false;
    }
  }

  Future<bool> deactivate(String id) async {
    if (!ref.mounted) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _repository.deactivateAgreementClause(id);
      await load();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return false;
    }
  }

  Future<({int created, int skipped})?> importStarter({
    String? stateCode,
  }) async {
    if (!ref.mounted) return null;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _repository.importAgreementClauseStarter(
        state: stateCode,
      );
      await load();
      return result;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isLoading: false, error: silErrorMessage(e));
      return null;
    }
  }
}

final silClauseLibraryViewModelProvider =
    NotifierProvider<SILClauseLibraryViewModel, SILClauseLibraryState>(
      SILClauseLibraryViewModel.new,
    );
