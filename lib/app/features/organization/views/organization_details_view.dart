import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/auth/services/session_timeout_service.dart';
import 'package:carenest/app/features/organization/views/organization_edit_view.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/routes/app_pages.dart';
import 'package:share_plus/share_plus.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/auth/utils/deep_link_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlong2;
import 'package:google_maps_flutter/google_maps_flutter.dart' as google_maps;
import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple_maps;
import 'package:geocoding/geocoding.dart' hide Location;
import 'package:map_launcher/map_launcher.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/app/features/invoice/repositories/payment_repository.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';

class OrganizationDetailsView extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final String userEmail;

  const OrganizationDetailsView({
    super.key,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    required this.userEmail,
  });

  @override
  ConsumerState<OrganizationDetailsView> createState() =>
      _OrganizationDetailsViewState();
}

class _OrganizationDetailsViewState
    extends ConsumerState<OrganizationDetailsView>
    with WidgetsBindingObserver {
  late final ApiMethod _api;
  final ScrollController _scrollController = ScrollController();
  bool _loading = false;
  bool _sendingOrganizationVerification = false;
  // Guards the Stripe buttons. Every Stripe action ends in an external
  // browser or a network round trip, so a second tap while the first is in
  // flight double-starts the flow.
  bool _stripeBusy = false;
  Map<String, dynamic>? _organization;
  String _selectedTab = 'General';
  latlong2.LatLng? _organizationLocation;

  // Keys for scrolling to sections
  final _generalKey = GlobalKey();
  final _contactKey = GlobalKey();
  final _bankingKey = GlobalKey();
  final _ndisKey = GlobalKey();

  // Map controllers
  final MapController _mapController = MapController();
  google_maps.GoogleMapController? _googleMapController;

  @override
  void dispose() {
    // Dispose resources
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _mapController.dispose();
    _googleMapController?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _api = ref.read(app_providers.apiMethodProvider);
    // Re-sync the role: the provider defaults to employee when local prefs
    // are empty/stale (e.g. cold start after an app update), which would
    // hide the admin-only sections below. Cooldown + dedup make this cheap.
    // syncOnViewOpen awaits prefs init first so the repair actually sticks.
    ref.read(app_providers.userRoleProvider.notifier).syncOnViewOpen();
    if ((widget.organizationId ?? '').isNotEmpty) {
      _loadOrganization();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The Stripe Connect flow opens an external browser. Reload silently when
    // the user returns so a newly linked account (and its Connected badge)
    // shows up without a manual reopen.
    if (state == AppLifecycleState.resumed && mounted) {
      final orgId = _organization?['id']?.toString();
      if (orgId != null && orgId.isNotEmpty) {
        ref.invalidate(stripeConnectStatusProvider(orgId));
      }
      _loadOrganization(forceRefresh: true, silent: true);
    }
  }

  Map<String, dynamic> _toStringDynamicMap(dynamic value) {
    if (value is Map<String, dynamic>) return Map<String, dynamic>.from(value);
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return <String, dynamic>{};
  }

  Map<String, dynamic> _mergeOrganizationData(
    Map<String, dynamic>? base,
    Map<String, dynamic> updates,
  ) {
    final merged = Map<String, dynamic>.from(base ?? const <String, dynamic>{});
    updates.forEach((key, value) {
      if (value is Map) {
        final existing = _toStringDynamicMap(merged[key]);
        merged[key] = {...existing, ..._toStringDynamicMap(value)};
      } else {
        merged[key] = value;
      }
    });
    return merged;
  }

  bool _isUnauthorizedResponse(Map<String, dynamic> response) {
    final statusCode = response['statusCode'];
    if (statusCode == 401 || statusCode == 403) {
      return true;
    }

    final lowerMessage = (response['message'] ?? '').toString().toLowerCase();
    return lowerMessage.contains('unauthorized') ||
        lowerMessage.contains('authentication failed') ||
        lowerMessage.contains('token expired') ||
        lowerMessage.contains('session expired');
  }

  String? _normalizedString(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }
    return text;
  }

  Map<String, dynamic> get _contactDetailsMap =>
      _toStringDynamicMap(_organization?['contactDetails']);

  String? get _organizationContactEmail => _normalizedString(
    _organization?['organizationEmail'] ?? _contactDetailsMap['email'],
  );

  String? get _ownerEmail =>
      _normalizedString(_organization?['ownerEmail'] ?? widget.userEmail);

  bool get _hasDedicatedOrganizationEmail => _organizationContactEmail != null;

  bool get _organizationEmailVerified {
    final backendValue = _contactDetailsMap['emailVerified'];
    if (backendValue is bool) {
      return backendValue;
    }
    return false;
  }

  DateTime? get _organizationVerificationSentAt {
    final rawValue = _contactDetailsMap['emailVerificationSentAt'];
    final text = _normalizedString(rawValue);
    if (text == null) {
      return null;
    }
    return DateTime.tryParse(text);
  }

  bool get _organizationVerified {
    final backendValue = _organization?['isVerified'];
    if (backendValue is bool) {
      return backendValue;
    }
    return _organizationEmailVerified;
  }

  String _organizationVerificationTitle(AppLocalizations l10n) {
    if (_organizationVerified) {
      return l10n.organizationVerifiedTitle;
    }
    return l10n.organizationVerificationPendingTitle;
  }

  String _organizationVerificationMessage(AppLocalizations l10n) {
    final orgEmail = _organizationContactEmail;

    if (_organizationVerified) {
      if (orgEmail == null) {
        return l10n.organizationVerificationNeedsEmailMessage;
      }

      return l10n.organizationVerificationVerifiedMessage(orgEmail);
    }

    if (orgEmail == null) {
      return l10n.organizationVerificationNeedsEmailMessage;
    }

    final sentAt = _organizationVerificationSentAt;
    if (sentAt != null) {
      return l10n.organizationVerificationSentMessage(
        orgEmail,
        _formatDate(sentAt.toIso8601String()),
      );
    }

    return l10n.organizationVerificationPendingMessage(orgEmail);
  }

  Future<void> _sendOrganizationVerificationEmail() async {
    if (ref.read(app_providers.userRoleProvider) != UserRole.admin) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This action is available to administrators only.'),
          ),
        );
      }
      return;
    }

    final organizationId = widget.organizationId;
    if (organizationId == null || _sendingOrganizationVerification) {
      return;
    }

    setState(() => _sendingOrganizationVerification = true);
    try {
      final response = await _api.sendOrganizationContactVerification(
        organizationId,
      );
      if (!mounted) return;

      final success = response['success'] == true;
      final message = (response['message'] ?? '').toString().trim();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isNotEmpty
                ? message
                : success
                ? AppLocalizations.of(
                    context,
                  )!.organizationVerificationSentSuccess
                : AppLocalizations.of(
                    context,
                  )!.organizationVerificationSentFailure,
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          backgroundColor: success
              ? BauhausDesign.success
              : BauhausDesign.warning,
        ),
      );

      if (success) {
        await _loadOrganization(forceRefresh: true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.organizationVerificationSentFailure,
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          backgroundColor: BauhausDesign.warning,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sendingOrganizationVerification = false);
      }
    }
  }

  /// Organisation contact-email configuration is an admin-only write. The
  /// backend rejects non-admin writes with 403, so the affordances are hidden
  /// here as well — otherwise employees/participants see an action that can
  /// never succeed. The verification *status* stays visible to every member.
  Widget _buildVerificationCallout({bool canManage = true}) {
    final isVerified = _organizationVerified;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: BauhausDesign.space3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardXs],
      ),
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: isVerified
              ? BauhausDesign.success.withValues(alpha: 0.12)
              : BauhausDesign.accent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isVerified
                      ? Icons.verified_user_rounded
                      : Icons.mark_email_unread_outlined,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 18,
                ),
                SizedBox(width: BauhausDesign.space2),
                Expanded(
                  child: Text(
                    _organizationVerificationTitle(l10n),
                    style: BauhausDesign.getTextTheme(context).labelLarge
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isVerified
                        ? BauhausDesign.success
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  child: Text(
                    isVerified
                        ? l10n.verified.toUpperCase()
                        : l10n.unverified.toUpperCase(),
                    style: BauhausDesign.getTextTheme(context).labelSmall
                        ?.copyWith(
                          color: isVerified
                              ? BauhausDesign.readableOnColor(
                                  BauhausDesign.success,
                                )
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ),
              ],
            ),
            SizedBox(height: BauhausDesign.space2),
            Text(
              _organizationVerificationMessage(l10n),
              style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (canManage) SizedBox(height: BauhausDesign.space3),
            if (canManage)
              Wrap(
                spacing: BauhausDesign.space2,
                runSpacing: BauhausDesign.space2,
                children: [
                  OutlinedButton.icon(
                    onPressed: _navigateToEdit,
                    icon: Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      (_organizationContactEmail == null
                              ? l10n.setOrganizationEmail
                              : l10n.editContactDetails)
                          .toUpperCase(),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 2,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: BauhausDesign.space3,
                        vertical: BauhausDesign.space2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          BauhausDesign.radiusMd,
                        ),
                      ),
                    ),
                  ),
                  if (_hasDedicatedOrganizationEmail && !_organizationVerified)
                    FilledButton.icon(
                      onPressed: _sendingOrganizationVerification
                          ? null
                          : _sendOrganizationVerificationEmail,
                      icon: Icon(
                        _organizationVerificationSentAt == null
                            ? Icons.mark_email_read_outlined
                            : Icons.refresh_rounded,
                        size: 16,
                      ),
                      label: Text(
                        (_organizationVerificationSentAt == null
                                ? l10n.sendVerification
                                : l10n.resendVerification)
                            .toUpperCase(),
                      ),
                      style: FilledButton.styleFrom(
                        foregroundColor: BauhausDesign.readableOnColor(
                          BauhausDesign.accent,
                        ),
                        backgroundColor: BauhausDesign.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: BauhausDesign.space3,
                          vertical: BauhausDesign.space2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadOrganization({
    bool forceRefresh = false,
    bool silent = false,
  }) async {
    if (widget.organizationId == null) return;
    if (!silent) {
      setState(() => _loading = true);
    }
    try {
      final resp = await _api.getOrganizationDetails(
        widget.organizationId!,
        forceRefresh: forceRefresh,
      );

      if (_isUnauthorizedResponse(resp)) {
        await SessionTimeoutService().logoutAndClearSession(
          reason: 'organization_details_unauthorized',
        );
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Session expired. Please sign in again.',
              style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.surface,
              ),
            ),
            backgroundColor: BauhausDesign.warning,
          ),
        );

        Navigator.of(
          context,
          rootNavigator: true,
        ).pushNamedAndRemoveUntil(Routes.login, (route) => false);
        return;
      }

      final org = _toStringDynamicMap(resp['organization'] ?? resp['data']);
      if (org.isNotEmpty) {
        setState(() {
          _organization = org;
        });
        _loadLocation();
      }
    } catch (e) {
      debugPrint('Error loading organization: $e');
    } finally {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  void _navigateToEdit() async {
    // Defence in depth: the backend is the authorization boundary, but a
    // deep-linked or stale-role caller must not see an edit form that will
    // always be rejected with 403.
    if (ref.read(app_providers.userRoleProvider) != UserRole.admin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This action is available to administrators only.'),
        ),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrganizationEditView(
          organizationId: widget.organizationId,
          organizationName: widget.organizationName,
          organizationCode: widget.organizationCode,
          userEmail: widget.userEmail,
        ),
      ),
    );

    if (!mounted) return;

    bool didUpdate = result == true;

    if (result is Map) {
      final resultMap = _toStringDynamicMap(result);
      didUpdate = resultMap['updated'] == true || didUpdate;
      final optimisticOrg = _toStringDynamicMap(resultMap['organization']);
      if (optimisticOrg.isNotEmpty) {
        setState(() {
          _organization = _mergeOrganizationData(_organization, optimisticOrg);
        });
        _loadLocation();
      }
    }

    if (didUpdate && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.organizationSaved,
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          backgroundColor: BauhausDesign.success,
        ),
      );
      await _loadOrganization(forceRefresh: true);
    }
  }

  String _generateShareableLink() {
    final code = (_organization?['code'] ?? widget.organizationCode ?? '')
        .toString()
        .trim();
    return DeepLinkHandler.generateSignupLink(code);
  }

  String _generateAppSchemeLink() {
    final code = (_organization?['code'] ?? widget.organizationCode ?? '')
        .toString()
        .trim();
    return DeepLinkHandler.generateCustomSchemeSignupLink(code);
  }

  Future<void> _shareOrganizationCode() async {
    final l10n = AppLocalizations.of(context)!;
    final webLink = _generateShareableLink();
    final appLink = _generateAppSchemeLink();
    final code = (_organization?['code'] ?? widget.organizationCode ?? '')
        .toString()
        .trim();
    final shareText =
        '''
${l10n.joinOrganizationMessage(widget.organizationName ?? l10n.organization)}

${l10n.organizationCodeParam(code)}

${l10n.orSignupLink}
$webLink

APP LINK (opens app directly):
$appLink
''';

    // iOS/iPad requires a non-zero share origin rectangle.
    final overlayRenderBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final currentRenderBox = context.findRenderObject() as RenderBox?;
    final shareOrigin = (overlayRenderBox != null && overlayRenderBox.hasSize)
        ? (Offset.zero & overlayRenderBox.size)
        : (currentRenderBox != null && currentRenderBox.hasSize)
        ? (currentRenderBox.localToGlobal(Offset.zero) & currentRenderBox.size)
        : const Rect.fromLTWH(0, 0, 1, 1);

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: '${l10n.joinOrganization} ${widget.organizationName}',
          sharePositionOrigin: shareOrigin,
        ),
      );
    } catch (e) {
      debugPrint('Error sharing organization invite: $e');
      await Clipboard.setData(ClipboardData(text: shareText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Share failed. Invite text copied to clipboard.',
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          backgroundColor: BauhausDesign.warning,
        ),
      );
    }
  }

  Future<void> _copyOrganizationCode() async {
    final code = (_organization?['code'] ?? widget.organizationCode ?? '')
        .toString()
        .trim();
    if (code.isEmpty) return;
    await _copyValueToClipboard(
      code,
      successMessage: 'Organization code copied',
    );
  }

  Future<void> _copyValueToClipboard(
    String value, {
    String successMessage = 'Copied to clipboard',
  }) async {
    final normalizedValue = value.trim();
    if (normalizedValue.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: normalizedValue));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          successMessage,
          style: BauhausDesign.getTextTheme(
            context,
          ).bodyMedium?.copyWith(color: Theme.of(context).colorScheme.surface),
        ),
        backgroundColor: BauhausDesign.success,
      ),
    );
  }

  Future<void> _launchExternalUri(Uri uri, {String? fallbackCopyValue}) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && fallbackCopyValue != null) {
        await _copyValueToClipboard(fallbackCopyValue);
      }
    } catch (e) {
      debugPrint('Error launching uri $uri: $e');
      if (fallbackCopyValue != null) {
        await _copyValueToClipboard(fallbackCopyValue);
      }
    }
  }

  Future<void> _openEmail(String email) async {
    final normalized = email.trim();
    if (!_hasDisplayValue(normalized)) return;
    await _launchExternalUri(
      Uri(scheme: 'mailto', path: normalized),
      fallbackCopyValue: normalized,
    );
  }

  Future<void> _openPhone(String phone) async {
    final normalized = phone.trim();
    if (!_hasDisplayValue(normalized)) return;
    await _launchExternalUri(
      Uri(scheme: 'tel', path: normalized),
      fallbackCopyValue: normalized,
    );
  }

  Future<void> _openWebsite(String website) async {
    final raw = website.trim();
    if (!_hasDisplayValue(raw)) return;
    final normalized = raw.startsWith('http://') || raw.startsWith('https://')
        ? raw
        : 'https://$raw';
    await _launchExternalUri(Uri.parse(normalized), fallbackCopyValue: raw);
  }

  String _composeFullAddress(Map<String, dynamic> address) {
    final street = (address['street'] ?? '').toString().trim();
    final city = (address['city'] ?? '').toString().trim();
    final state = (address['state'] ?? '').toString().trim();
    final postcode = (address['postcode'] ?? '').toString().trim();
    final rawCountry = (address['country'] ?? '').toString().trim();
    final hasAddressCore = [
      street,
      city,
      state,
      postcode,
    ].any((part) => part.isNotEmpty);
    final country = rawCountry.isNotEmpty
        ? rawCountry
        : (hasAddressCore ? 'Australia' : '');

    return [
      street,
      city,
      state,
      postcode,
      country,
    ].where((part) => part.isNotEmpty).join(', ');
  }

  Future<void> _loadLocation() async {
    if (_organization == null) return;
    final address = _organization?['address'] as Map<String, dynamic>? ?? {};
    final fullAddress = _composeFullAddress(address);

    if (fullAddress.isEmpty) return;

    try {
      final locations = await Geocoding().locationFromAddress(fullAddress);
      if (locations.isNotEmpty) {
        if (mounted) {
          setState(() {
            _organizationLocation = latlong2.LatLng(
              locations.first.latitude,
              locations.first.longitude,
            );
          });
        }
      }
    } catch (e) {
      debugPrint('Error geocoding address: $e');
    }
  }

  Future<void> _openMap() async {
    if (_organizationLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.locationUnavailable,
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.surface,
            ),
          ),
          backgroundColor: BauhausDesign.error,
        ),
      );
      return;
    }

    try {
      final markerRequest = MapLauncher.marker(
        Location.coords(
          _organizationLocation!.latitude,
          _organizationLocation!.longitude,
          title:
              _organization?['name'] ??
              AppLocalizations.of(context)!.organization,
        ),
      );
      final availableMaps = await markerRequest.getSupportedMaps(MapApp.all);

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(BauhausDesign.radiusLg),
          ),
        ),
        builder: (BuildContext context) {
          return SafeArea(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    SizedBox(height: BauhausDesign.space4),
                    Text(
                      AppLocalizations.of(context)!.openWith,
                      style: BauhausDesign.getTextTheme(context).titleLarge,
                    ),
                    SizedBox(height: BauhausDesign.space4),
                    ...availableMaps.map(
                      (map) => ListTile(
                        onTap: () {
                          Navigator.pop(context);
                          map.show();
                        },
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                          child: Image.memory(
                            map.iconBytes,
                            width: 32,
                            height: 32,
                          ),
                        ),
                        title: Text(
                          map.name,
                          style: BauhausDesign.getTextTheme(context).bodyLarge,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('Error opening map: $e');
    }
  }

  void _showQRCodeDialog() {
    final link = _generateShareableLink();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: BauhausCard(
          padding: const EdgeInsets.all(BauhausDesign.space6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context)!.joinOrganization,
                style: BauhausDesign.getTextTheme(context).headlineSmall,
              ),
              SizedBox(height: BauhausDesign.space2),
              Text(
                AppLocalizations.of(context)!.scanToJoin(
                  widget.organizationName ??
                      AppLocalizations.of(context)!.organization,
                ),
                textAlign: TextAlign.center,
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: BauhausDesign.space6),
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: QrImageView(
                  data: link,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerLowest,
                ),
              ),
              SizedBox(height: BauhausDesign.space6),
              BauhausActionButton(
                onPressed: () => Navigator.pop(context),
                text: AppLocalizations.of(context)!.closeButton,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToSection(String tabName) {
    setState(() => _selectedTab = tabName);
    GlobalKey? key;
    switch (tabName) {
      case 'General':
        key = _generalKey;
        break;
      case 'Contact':
        key = _contactKey;
        break;
      case 'Banking':
        key = _bankingKey;
        break;
      case 'NDIS':
        key = _ndisKey;
        break;
    }

    // Run after frame so section contexts are attached before scrolling.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || key?.currentContext == null) return;
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.08,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final userRole = ref.watch(app_providers.userRoleProvider);
    final isEmployee = userRole == UserRole.employee;
    // Mirrors the server-side `requireAdminSurface` gate on organisation
    // configuration writes. Owner/manager/moderator resolve to UserRole.admin.
    final canManageOrganization = userRole == UserRole.admin;

    // Data extraction
    final name =
        _organization?['name'] ?? widget.organizationName ?? l10n.organization;
    final tradingName =
        (_organization?['tradingName']?.toString().isNotEmpty == true)
        ? _organization!['tradingName']
        : _organization?['name'] ?? l10n.notSet;
    final code = _organization?['code'] ?? widget.organizationCode ?? '...';
    final abn = _organization?['abn'] ?? l10n.notSet;
    final address = _organization?['address'] as Map<String, dynamic>? ?? {};
    final contact =
        _organization?['contactDetails'] as Map<String, dynamic>? ?? {};
    final bank = _organization?['bankDetails'] as Map<String, dynamic>? ?? {};
    final ndis =
        _organization?['ndisRegistration'] as Map<String, dynamic>? ?? {};

    final fullAddress = _composeFullAddress(address);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.organizationDetails.toUpperCase(),
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: BauhausDesign.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        actions: [
          if (canManageOrganization)
            IconButton(
              onPressed: _navigateToEdit,
              icon: const Icon(Icons.edit_outlined),
              color: Theme.of(context).colorScheme.onPrimary,
              tooltip: l10n.editOrganization,
            ),
        ],
      ),
      body: _loading
          ? Center(child: BauhausLoadingState())
          : CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Profile Header & Org Code
                SliverToBoxAdapter(
                  child: _buildHeroSection(
                    name: name,
                    code: code,
                    subtitle: l10n.enterprisePlan,
                  ),
                ),

                // Sticky Tab Header
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SectionHeaderDelegate(
                    height: 72,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: BauhausDesign.space4,
                        vertical: BauhausDesign.space2,
                      ),
                      child: Row(
                        children: [
                          _buildTab(
                            AppLocalizations.of(context)!.generalTab,
                            'General',
                            _selectedTab == 'General',
                          ),
                          SizedBox(width: BauhausDesign.space3),
                          _buildTab(
                            AppLocalizations.of(context)!.contactTab,
                            'Contact',
                            _selectedTab == 'Contact',
                          ),
                          if (!isEmployee) ...[
                            SizedBox(width: BauhausDesign.space3),
                            _buildTab(
                              AppLocalizations.of(context)!.banking,
                              'Banking',
                              _selectedTab == 'Banking',
                            ),
                            SizedBox(width: BauhausDesign.space3),
                            _buildTab(
                              AppLocalizations.of(context)!.ndisTab,
                              'NDIS',
                              _selectedTab == 'NDIS',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Content Sections
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      SizedBox(height: BauhausDesign.space4),

                      // General Information
                      _buildSectionCard(
                        context,
                        key: _generalKey,
                        title: AppLocalizations.of(context)!.generalInformation,
                        icon: Icons.info_outline,
                        iconColor: BauhausDesign.primary,
                        iconBackgroundColor: BauhausDesign.primary.withValues(
                          alpha: 0.1,
                        ),
                        children: [
                          _buildDetailRow(
                            context,
                            AppLocalizations.of(context)!.tradingNameLabel,
                            tradingName,
                          ),
                          _buildDetailRow(
                            context,
                            AppLocalizations.of(context)!.companyNameLabel,
                            name,
                          ), // Fallback if same
                          _buildDetailRow(
                            context,
                            AppLocalizations.of(context)!.abnLabel,
                            abn,
                          ),
                          // Map Section
                          SizedBox(height: BauhausDesign.space4),
                          _buildMetaLabel(
                            AppLocalizations.of(context)!.location,
                          ),
                          SizedBox(height: BauhausDesign.space2),
                          _buildLocationPanel(
                            fullAddress: fullAddress.isEmpty
                                ? l10n.notSet
                                : fullAddress,
                          ),
                        ],
                      ),

                      SizedBox(height: BauhausDesign.space4),

                      // Contact Details
                      _buildSectionCard(
                        context,
                        key: _contactKey,
                        title: AppLocalizations.of(context)!.contactDetails,
                        icon: Icons.contact_phone_outlined,
                        iconColor: BauhausDesign.accent,
                        iconBackgroundColor: BauhausDesign.accent.withValues(
                          alpha: 0.16,
                        ),
                        children: [
                          _buildVerificationCallout(
                            canManage: canManageOrganization,
                          ),
                          _buildDetailRow(
                            context,
                            l10n.organizationEmailLabel.toUpperCase(),
                            _organizationContactEmail ?? l10n.notSet,
                            isEmail: true,
                            showCopy: true,
                          ),
                          _buildDetailRow(
                            context,
                            l10n.ownerAdminEmailLabel.toUpperCase(),
                            _ownerEmail ?? l10n.notSet,
                            isEmail: true,
                            showCopy: true,
                          ),
                          _buildDetailRow(
                            context,
                            AppLocalizations.of(
                              context,
                            )!.phoneNumber.toUpperCase(),
                            contact['phone'] ?? l10n.notSet,
                            isPhone: true,
                            showCopy: true,
                          ),
                          _buildDetailRow(
                            context,
                            AppLocalizations.of(context)!.websiteLabel,
                            contact['website'] ?? l10n.notSet,
                            isWebsite: true,
                            showCopy: true,
                          ),
                        ],
                      ),

                      if (!isEmployee) ...[
                        SizedBox(height: BauhausDesign.space4),

                        // Stripe existing-account link
                        _buildStripeConnectSection(context, l10n),

                        SizedBox(height: BauhausDesign.space4),

                        // Banking Details
                        _buildSectionCard(
                          context,
                          key: _bankingKey,
                          title: AppLocalizations.of(context)!.bankDetailsTitle,
                          icon: Icons.account_balance_outlined,
                          iconColor: BauhausDesign.warning,
                          iconBackgroundColor: BauhausDesign.warning.withValues(
                            alpha: 0.1,
                          ),
                          trailing: Builder(
                            builder: (context) {
                              final isVerified = bank['isVerified'] == true;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isVerified
                                      ? BauhausDesign.success.withValues(
                                          alpha: 0.1,
                                        )
                                      : BauhausDesign.error.withValues(
                                          alpha: 0.1,
                                        ),
                                  borderRadius: BorderRadius.circular(
                                    BauhausDesign.radiusSm,
                                  ),
                                  border: Border.all(
                                    color: isVerified
                                        ? BauhausDesign.success.withValues(
                                            alpha: 0.5,
                                          )
                                        : BauhausDesign.error.withValues(
                                            alpha: 0.5,
                                          ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isVerified) ...[
                                      Icon(
                                        Icons.check_circle,
                                        size: 12,
                                        color: BauhausDesign.success,
                                      ),
                                      SizedBox(width: 4),
                                    ],
                                    Text(
                                      isVerified
                                          ? AppLocalizations.of(
                                              context,
                                            )!.verified.toUpperCase()
                                          : AppLocalizations.of(
                                              context,
                                            )!.unverified.toUpperCase(),
                                      style: BauhausDesign.getTextTheme(context)
                                          .labelSmall
                                          ?.copyWith(
                                            color: isVerified
                                                ? BauhausDesign.success
                                                : BauhausDesign.error,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          children: [
                            _buildInstitutionRow(
                              context,
                              bank['bankName'] ?? l10n.notSet,
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDetailRow(
                                    context,
                                    AppLocalizations.of(context)!.bsbLabel,
                                    bank['bsb'] ?? l10n.notSet,
                                  ),
                                ),
                                SizedBox(width: BauhausDesign.space3),
                                Expanded(
                                  child: _buildDetailRow(
                                    context,
                                    AppLocalizations.of(
                                      context,
                                    )!.accountNoLabel,
                                    bank['accountNumber'] ?? l10n.notSet,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        SizedBox(height: BauhausDesign.space4),

                        // NDIS Registration
                        _buildSectionCard(
                          context,
                          key: _ndisKey,
                          title: AppLocalizations.of(context)!.ndisRegistration,
                          icon: Icons.medical_services_outlined,
                          iconColor: BauhausDesign.secondary,
                          iconBackgroundColor: BauhausDesign.secondary
                              .withValues(alpha: 0.12),
                          children: [
                            if ((ndis['status'] as String? ??
                                    (ndis['isRegistered'] == true
                                        ? 'registered'
                                        : 'unregistered')) !=
                                'unregistered') ...[
                              Builder(
                                builder: (context) {
                                  final status = _getNdisStatus(ndis);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: BauhausDesign.space4,
                                      horizontal: BauhausDesign.space4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(
                                        BauhausDesign.radiusMd,
                                      ),
                                      border: Border.all(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.outline,
                                      ),
                                    ),
                                    child: IntrinsicHeight(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  AppLocalizations.of(
                                                    context,
                                                  )!.status,
                                                  style:
                                                      BauhausDesign.getTextTheme(
                                                        context,
                                                      ).labelSmall?.copyWith(
                                                        // `textMuted` is a fixed
                                                        // dark ink and vanished
                                                        // on the dark surface.
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                                SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: BoxDecoration(
                                                        color:
                                                            status['color']
                                                                as Color,
                                                      ),
                                                    ),
                                                    SizedBox(width: 6),
                                                    // Expanded so the status
                                                    // text wraps inside the
                                                    // column instead of
                                                    // demanding unbounded
                                                    // width from the Row (long
                                                    // labels like "Application
                                                    // in progress" overflowed).
                                                    Expanded(
                                                      child: Text(
                                                        status['text']
                                                            as String,
                                                        style:
                                                            BauhausDesign.getTextTheme(
                                                              context,
                                                            ).bodyMedium?.copyWith(
                                                              // The status dot
                                                              // above already
                                                              // carries the
                                                              // semantic hue;
                                                              // tinting the label
                                                              // with raw
                                                              // success/error hex
                                                              // left it at ~1.5:1
                                                              // on the dark surface.
                                                              color:
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onSurface,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          VerticalDivider(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.outline,
                                            thickness: 1,
                                            width: 24,
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  AppLocalizations.of(
                                                    context,
                                                  )!.expires,
                                                  style:
                                                      BauhausDesign.getTextTheme(
                                                        context,
                                                      ).labelSmall?.copyWith(
                                                        // Fixed dark ink; unreadable
                                                        // on the dark surface.
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                                SizedBox(height: 4),
                                                Text(
                                                  _formatDate(
                                                    ndis['renewalDate'] ??
                                                        ndis['expiryDate'],
                                                  ),
                                                  style:
                                                      BauhausDesign.getTextTheme(
                                                        context,
                                                      ).bodyMedium?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              SizedBox(height: BauhausDesign.space4),
                              _buildDetailRow(
                                context,
                                AppLocalizations.of(
                                  context,
                                )!.registrationNumberLabel,
                                ndis['registrationNumber'] ?? l10n.notSet,
                                showCopy: true,
                              ),
                            ] else ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BauhausDesign.space3,
                                  vertical: BauhausDesign.space3,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainer,
                                  borderRadius: BorderRadius.circular(
                                    BauhausDesign.radiusMd,
                                  ),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.outline,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    SizedBox(width: BauhausDesign.space2),
                                    Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.notRegistered,
                                      style: BauhausDesign.getTextTheme(context)
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      SizedBox(height: BauhausDesign.space6),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeroSection({
    required String name,
    required String code,
    required String subtitle,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final isVerified = _organizationVerified;
    final logoUrl = _organization?['logoUrl']?.toString();

    return Container(
      margin: const EdgeInsets.fromLTRB(
        BauhausDesign.space4,
        BauhausDesign.space6,
        BauhausDesign.space4,
        BauhausDesign.space6,
      ),
      decoration: BoxDecoration(
        color: BauhausDesign.secondary,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).colorScheme.surface,
                        image: (logoUrl != null && logoUrl.isNotEmpty)
                            ? DecorationImage(
                                image: NetworkImage(logoUrl),
                                fit: BoxFit.cover,
                              )
                            : null,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: (logoUrl == null || logoUrl.isEmpty)
                          ? Icon(
                              Icons.business_rounded,
                              color: BauhausDesign.primary,
                              size: 30,
                            )
                          : null,
                    ),
                    if (isVerified)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: BauhausDesign.success),
                        child: Icon(
                          Icons.check,
                          color: Theme.of(context).colorScheme.onInverseSurface,
                          size: 12,
                        ),
                      ),
                  ],
                ),
                SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: BauhausDesign.getTextTheme(context)
                            .headlineMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.surface,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                      ),
                      SizedBox(height: BauhausDesign.space1),
                      Text(
                        subtitle,
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.surface.withValues(alpha: 0.85),
                            ),
                      ),
                      SizedBox(height: BauhausDesign.space2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BauhausDesign.space2,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isVerified
                              ? BauhausDesign.success
                              : BauhausDesign.accent,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: Text(
                          isVerified
                              ? l10n.verified.toUpperCase()
                              : l10n.unverified.toUpperCase(),
                          style: BauhausDesign.getTextTheme(context).labelSmall
                              ?.copyWith(
                                color: BauhausDesign.readableOnColor(
                                  isVerified
                                      ? BauhausDesign.success
                                      : BauhausDesign.accent,
                                ),
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.organizationCode.toUpperCase(),
                        style: BauhausDesign.getTextTheme(context).labelSmall
                            ?.copyWith(
                              color: BauhausDesign.primary,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      SizedBox(height: BauhausDesign.space2),
                      Text(
                        code,
                        style: BauhausDesign.getTextTheme(context).headlineLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                      ),
                      SizedBox(height: BauhausDesign.space1),
                      Text(
                        l10n.shareCodeInvite,
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: BauhausDesign.space3),
                _buildActionIcon(
                  icon: Icons.copy_rounded,
                  label: 'COPY',
                  onTap: _copyOrganizationCode,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              children: [
                Expanded(
                  child: _buildInviteActionTile(
                    icon: Icons.qr_code_2_outlined,
                    title: 'SHOW QR',
                    color: BauhausDesign.accent,
                    onTap: _showQRCodeDialog,
                  ),
                ),
                SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: _buildInviteActionTile(
                    icon: Icons.ios_share_outlined,
                    title: 'SHARE LINK',
                    color: BauhausDesign.primary,
                    onTap: _shareOrganizationCode,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausDesign.space4,
              0,
              BauhausDesign.space4,
              BauhausDesign.space4,
            ),
            child: Text(
              AppLocalizations.of(context)!.organisationDetailsHelper,
              style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteActionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausDesign.space3,
          vertical: BauhausDesign.space3,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          boxShadow: const [BauhausDesign.shadowHardSm],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: BauhausDesign.readableOnColor(color), size: 18),
            SizedBox(width: BauhausDesign.space2),
            Text(
              title,
              style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                color: BauhausDesign.readableOnColor(color),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
        color: BauhausDesign.secondary,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildMapCtaChip({required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausDesign.space2,
          vertical: BauhausDesign.space2,
        ),
        decoration: BoxDecoration(
          color: BauhausDesign.accent,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
          boxShadow: const [BauhausDesign.shadowHardXs],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.open_in_new_rounded,
              size: 14,
              color: BauhausDesign.readableOnColor(BauhausDesign.accent),
            ),
            SizedBox(width: BauhausDesign.space1),
            Text(
              AppLocalizations.of(context)!.openMap.toUpperCase(),
              style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                color: BauhausDesign.readableOnColor(BauhausDesign.accent),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationPanel({required String fullAddress}) {
    final hasLocation = _organizationLocation != null;
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        color: Theme.of(context).colorScheme.surfaceContainer,
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              children: [
                Positioned.fill(child: _buildEmbeddedMap()),
                Positioned(
                  top: BauhausDesign.space2,
                  left: BauhausDesign.space2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BauhausDesign.space2,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    child: Text(
                      hasLocation
                          ? l10n.location.toUpperCase()
                          : l10n.locationNotSet.toUpperCase(),
                      style: BauhausDesign.getTextTheme(context).labelSmall
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: BauhausDesign.space2,
                  right: BauhausDesign.space2,
                  child: _buildMapCtaChip(onTap: _openMap),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space3,
              vertical: BauhausDesign.space3,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: BauhausDesign.secondary,
                ),
                SizedBox(width: BauhausDesign.space2),
                Expanded(
                  child: Text(
                    fullAddress,
                    style: BauhausDesign.getTextTheme(
                      context,
                    ).bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmbeddedMap() {
    if (_organizationLocation == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _MapGridPainter(
              Theme.of(context).colorScheme.outline.withValues(alpha: 0.05),
            ),
          ),
          Center(
            child: Text(
              AppLocalizations.of(context)!.locationNotSet,
              style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    if (Platform.isIOS) {
      return apple_maps.AppleMap(
        onMapCreated: (apple_maps.AppleMapController controller) {},
        initialCameraPosition: apple_maps.CameraPosition(
          target: apple_maps.LatLng(
            _organizationLocation!.latitude,
            _organizationLocation!.longitude,
          ),
          zoom: 15,
        ),
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        zoomGesturesEnabled: false,
        scrollGesturesEnabled: false,
        rotateGesturesEnabled: false,
        pitchGesturesEnabled: false,
      );
    } else if (Platform.isAndroid) {
      return google_maps.GoogleMap(
        onMapCreated: (google_maps.GoogleMapController controller) {
          _googleMapController = controller;
        },
        initialCameraPosition: google_maps.CameraPosition(
          target: google_maps.LatLng(
            _organizationLocation!.latitude,
            _organizationLocation!.longitude,
          ),
          zoom: 15,
        ),
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        zoomGesturesEnabled: false,
        scrollGesturesEnabled: false,
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        liteModeEnabled: false,
      );
    }

    // Fallback for Web/Desktop/Other
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _organizationLocation!,
        initialZoom: 15,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.bishal.invoice',
        ),
      ],
    );
  }

  Color _tabColorFor(String key) {
    switch (key) {
      case 'General':
        return BauhausDesign.primary;
      case 'Contact':
        return BauhausDesign.secondary;
      case 'Banking':
        return BauhausDesign.accent;
      case 'NDIS':
        return BauhausDesign.info;
      default:
        return BauhausDesign.primary;
    }
  }

  Color _tabTextColorFor(String key, {required bool isSelected}) {
    if (!isSelected) return Theme.of(context).colorScheme.onSurfaceVariant;
    final color = _tabColorFor(key);
    if (color == BauhausDesign.accent || color.computeLuminance() > 0.6) {
      return Theme.of(context).colorScheme.outline;
    }
    return Theme.of(context).colorScheme.surface;
  }

  Widget _buildTab(String label, String key, bool isSelected) {
    final tabColor = _tabColorFor(key);
    return GestureDetector(
      onTap: () => _scrollToSection(key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausDesign.space4,
          vertical: BauhausDesign.space2,
        ),
        decoration: BoxDecoration(
          color: isSelected ? tabColor : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusPill),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          boxShadow: isSelected
              ? const [BauhausDesign.shadowHardSm]
              : const [BauhausDesign.shadowHardXs],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _tabTextColorFor(key, isSelected: true),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: BauhausDesign.space2),
            ],
            Text(
              label.toUpperCase(),
              style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                color: _tabTextColorFor(key, isSelected: isSelected),
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStripeConnectSection(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final stripeAccountId = (_organization?['stripeAccountId'] as String?)
        ?.trim();
    final organizationId = _organization?['id'] as String?;
    final hasAccount = stripeAccountId != null && stripeAccountId.isNotEmpty;

    // Use the same live source of truth as Payment Settings so both screens
    // agree: an account can be linked via OAuth but still not be able to
    // charge until Stripe onboarding is complete.
    final connectAsync = (hasAccount && organizationId != null)
        ? ref.watch(stripeConnectStatusProvider(organizationId))
        : null;
    // A linked account is not automatically a paying account: `ACTION NEEDED`
    // is only true once Stripe has actually answered. While the status is
    // loading, or after it failed to load, "not connected" is an unknown, not
    // a finding — saying otherwise sends admins into onboarding they may have
    // already completed.
    final isStatusLoading = hasAccount && (connectAsync?.isLoading ?? false);
    final hasStatusError = hasAccount && (connectAsync?.hasError ?? false);
    final isFullyConnected = stripeCanCharge(connectAsync?.asData?.value);
    final isActionNeeded =
        hasAccount && !isFullyConnected && !isStatusLoading && !hasStatusError;

    final Widget? trailing;
    if (isFullyConnected) {
      trailing = _buildStripeConnectedBadge(context, l10n);
    } else if (hasStatusError) {
      trailing = _buildStripeStatusUnavailableBadge(context, l10n);
    } else if (isActionNeeded) {
      trailing = _buildStripeActionNeededBadge(context, l10n);
    } else {
      trailing = null;
    }

    final String description;
    if (isFullyConnected) {
      description = l10n.paymentSettingsActiveDesc;
    } else if (hasStatusError) {
      description = l10n.paymentSettingsStatusUnavailableDesc;
    } else if (isActionNeeded) {
      description = l10n.paymentSettingsPendingDesc;
    } else {
      description = l10n.paymentSettingsExistingAccountSubtitle;
    }

    return _buildSectionCard(
      context,
      title: l10n.paymentSettingsExistingAccountTitle,
      icon: Icons.payments_outlined,
      iconColor: BauhausDesign.secondary,
      iconBackgroundColor: BauhausDesign.secondary.withValues(alpha: 0.12),
      trailing: trailing,
      children: [
        Text(
          description,
          style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
            // Secondary status copy at bodySmall/heavily-muted failed contrast
            // on the card surface; this is the text that tells an admin
            // whether money can reach them.
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        SizedBox(height: BauhausDesign.space4),
        if (isFullyConnected) ...[
          _buildStripeAccountIdRow(context, l10n, stripeAccountId!),
          SizedBox(height: BauhausDesign.space3),
          _buildStripeDisconnectButton(context, organizationId!),
        ] else if (isActionNeeded) ...[
          _buildStripeAccountIdRow(context, l10n, stripeAccountId),
          SizedBox(height: BauhausDesign.space3),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _stripeBusy
                  ? null
                  : () => _completeStripeSetup(context, organizationId!),
              style: ElevatedButton.styleFrom(
                backgroundColor: BauhausDesign.warning,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                ),
              ),
              child: _stripeBusy
                  ? const _StripeActionProgress()
                  : Text(l10n.completeStripeSetup),
            ),
          ),
          SizedBox(height: BauhausDesign.space2),
          _buildStripeDisconnectButton(context, organizationId!),
        ] else ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _stripeBusy
                  ? null
                  : () => _startStripeOAuth(context, l10n),
              style: ElevatedButton.styleFrom(
                backgroundColor: BauhausDesign.secondary,
                foregroundColor: Theme.of(context).colorScheme.surface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                ),
              ),
              child: _stripeBusy
                  ? const _StripeActionProgress()
                  : Text(l10n.paymentSettingsLinkExistingButton),
            ),
          ),
          if (hasStatusError && organizationId != null) ...[
            SizedBox(height: BauhausDesign.space2),
            TextButton.icon(
              onPressed: () =>
                  ref.invalidate(stripeConnectStatusProvider(organizationId)),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.retryButton),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildStripeActionNeededBadge(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    return _StripeStatusBadge(
      icon: Icons.error_outline,
      iconColor: BauhausDesign.error,
      background: BauhausDesign.warning.withValues(alpha: 0.15),
      border: BauhausDesign.warning.withValues(alpha: 0.6),
      label: l10n.paymentSettingsActionNeeded,
    );
  }

  Widget _buildStripeStatusUnavailableBadge(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return _StripeStatusBadge(
      icon: Icons.help_outline,
      iconColor: colorScheme.onSurfaceVariant,
      background: colorScheme.surfaceContainerHighest,
      border: colorScheme.outline,
      label: l10n.paymentSettingsStatusUnavailable,
    );
  }

  /// Runs a Stripe action with a single-flight guard and one error path, so
  /// the buttons cannot be double-tapped and no raw exception reaches the UI.
  Future<void> _runStripeAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (_stripeBusy) return;
    setState(() => _stripeBusy = true);
    try {
      await action();
    } catch (e) {
      debugPrint('[stripe] action failed: $e');
      if (mounted) {
        showErrorSnack(context, friendlyStripeError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _stripeBusy = false);
      }
    }
  }

  Future<void> _completeStripeSetup(
    BuildContext context,
    String organizationId,
  ) async {
    await _runStripeAction(context, () async {
      final url = await ref
          .read(paymentViewModelProvider.notifier)
          .createOnboardingLink(organizationId);
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw StateError('Stripe onboarding URL could not be opened');
      }
    });
  }

  Widget _buildStripeDisconnectButton(
    BuildContext context,
    String organizationId,
  ) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _stripeBusy
            ? null
            : () => _confirmDisconnectStripe(context, organizationId),
        icon: Icon(Icons.link_off, size: 18),
        label: Text(AppLocalizations.of(context)!.disconnectStripeCaps),
        style: OutlinedButton.styleFrom(
          foregroundColor: BauhausDesign.error,
          side: BorderSide(color: BauhausDesign.error, width: 2),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDisconnectStripe(
    BuildContext context,
    String organizationId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        title: Text(AppLocalizations.of(context)!.disconnectStripeQuestion),
        content: Text(AppLocalizations.of(context)!.disconnectStripeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.cancelCaps),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: BauhausDesign.error,
              foregroundColor: Theme.of(context).colorScheme.surface,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context)!.disconnectCaps),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _runStripeAction(context, () async {
      await ref
          .read(paymentViewModelProvider.notifier)
          .disconnectStripe(organizationId);
      if (mounted) {
        showSuccessSnack(
          context,
          AppLocalizations.of(context)!.stripeDisconnected,
        );
        await _loadOrganization(forceRefresh: true, silent: true);
      }
    });
  }

  Widget _buildStripeConnectedBadge(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    return _StripeStatusBadge(
      icon: Icons.check_circle,
      iconColor: BauhausDesign.success,
      background: BauhausDesign.success.withValues(alpha: 0.1),
      border: BauhausDesign.success.withValues(alpha: 0.5),
      label: l10n.paymentSettingsConnected,
    );
  }

  Widget _buildStripeAccountIdRow(
    BuildContext context,
    AppLocalizations l10n,
    String stripeAccountId,
  ) {
    return _buildDetailRow(
      context,
      l10n.paymentSettingsStripePayoutTitle.toUpperCase(),
      stripeAccountId,
      showCopy: true,
    );
  }

  Future<void> _startStripeOAuth(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final organizationId = _organization?['id'] as String?;
    if (organizationId == null) {
      if (mounted) {
        showErrorSnack(context, l10n.subscriptionOrgUnavailable);
      }
      return;
    }
    await _runStripeAction(context, () async {
      final result = await ref
          .read(paymentRepositoryProvider)
          .startStripeOAuth(organizationId);
      final url = result['url'] as String?;
      if (url == null) {
        throw StateError('Stripe OAuth did not return a connection URL');
      }
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw StateError('Stripe OAuth URL could not be opened');
      }
    });
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? iconBackgroundColor,
    Color? iconColor,
    Widget? trailing,
    Key? key,
  }) {
    final accentColor = iconColor ?? BauhausDesign.primary;
    return Container(
      key: key,
      margin: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 9,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(BauhausDesign.radiusLg - 2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            iconBackgroundColor ??
                            accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                          BauhausDesign.radiusSm,
                        ),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Icon(icon, color: accentColor, size: 20),
                    ),
                    SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        style: BauhausDesign.getTextTheme(context).labelLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                SizedBox(height: BauhausDesign.space4),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstitutionRow(BuildContext context, String bankName) {
    final l10n = AppLocalizations.of(context)!;
    final normalizedName = bankName.trim().isEmpty
        ? l10n.notSet
        : bankName.trim();
    final hasInstitution = _hasDisplayValue(normalizedName);
    String initials = '';
    if (hasInstitution) {
      final parts = normalizedName.split(' ');
      if (parts.isNotEmpty && parts[0].isNotEmpty) {
        initials += parts[0][0];
      }
      if (parts.length > 1 && parts[1].isNotEmpty) {
        initials += parts[1][0];
      }
      initials = initials.toUpperCase();
    } else {
      initials = '?';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: BauhausDesign.space3),
              decoration: BoxDecoration(
                color: hasInstitution
                    ? BauhausDesign.warning
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                  color: hasInstitution
                      ? BauhausDesign.readableOnColor(BauhausDesign.warning)
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.institutionLabel.toUpperCase(),
                    style: BauhausDesign.getTextTheme(context).labelSmall
                        ?.copyWith(
                          color: BauhausDesign.secondary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                  ),
                  SizedBox(height: BauhausDesign.space1),
                  Text(
                    normalizedName,
                    style: BauhausDesign.getTextTheme(context).bodyLarge
                        ?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: hasInstitution
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _getNdisStatus(Map<String, dynamic> ndis) {
    // Explicit registration status wins over the date-derived badge: an
    // organisation mid-application is not "registered", and legacy docs
    // without the enum fall back to isRegistered.
    final registrationStatus =
        (ndis['status'] as String?) ??
        (ndis['isRegistered'] == true ? 'registered' : 'unregistered');
    if (registrationStatus == 'applying') {
      return {
        'text': AppLocalizations.of(context)!.ndisStatusApplying,
        'color': BauhausDesign.warning,
      };
    }
    final dateStr = ndis['renewalDate'] ?? ndis['expiryDate'];
    if (dateStr == null) {
      return {
        'text': AppLocalizations.of(context)!.active,
        'color': BauhausDesign.success,
      };
    }

    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final expiry = DateTime(date.year, date.month, date.day);

      if (expiry.isBefore(today)) {
        return {
          'text': AppLocalizations.of(context)!.expired,
          'color': BauhausDesign.error,
        };
      }
      return {
        'text': AppLocalizations.of(context)!.active,
        'color': BauhausDesign.success,
      };
    } catch (_) {
      return {
        'text': AppLocalizations.of(context)!.active,
        'color': BauhausDesign.success,
      };
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return AppLocalizations.of(context)!.notSet;
    try {
      final date = DateTime.parse(dateStr);
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    bool showCopy = false,
    bool isEmail = false,
    bool isPhone = false,
    bool isWebsite = false,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final normalizedValue = value.trim().isEmpty ? l10n.notSet : value.trim();
    final hasValue = _hasDisplayValue(normalizedValue);
    final showActions = showCopy || isEmail || isPhone || isWebsite;

    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: BauhausDesign.getTextTheme(context).labelSmall
                        ?.copyWith(
                          color: BauhausDesign.secondary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                  ),
                  SizedBox(height: BauhausDesign.space1),
                  isWebsite
                      ? Tooltip(
                          message: normalizedValue,
                          child: Text(
                            normalizedValue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            style: BauhausDesign.getTextTheme(context)
                                .bodyMedium
                                ?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: hasValue
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        )
                      : Text(
                          normalizedValue,
                          style: BauhausDesign.getTextTheme(context).bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: hasValue
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                ],
              ),
            ),
            if (showActions && hasValue) ...[
              SizedBox(width: BauhausDesign.space2),
              Wrap(
                spacing: BauhausDesign.space1,
                runSpacing: BauhausDesign.space1,
                children: [
                  if (showCopy)
                    _buildRowActionChip(
                      icon: Icons.copy_rounded,
                      color: BauhausDesign.primary,
                      onTap: () {
                        _copyValueToClipboard(normalizedValue);
                      },
                    ),
                  if (isEmail)
                    _buildRowActionChip(
                      icon: Icons.email_outlined,
                      color: BauhausDesign.secondary,
                      onTap: () {
                        _openEmail(normalizedValue);
                      },
                    ),
                  if (isPhone)
                    _buildRowActionChip(
                      icon: Icons.phone_outlined,
                      color: BauhausDesign.accent,
                      onTap: () {
                        _openPhone(normalizedValue);
                      },
                    ),
                  if (isWebsite)
                    _buildRowActionChip(
                      icon: Icons.open_in_new_rounded,
                      color: BauhausDesign.info,
                      onTap: () {
                        _openWebsite(normalizedValue);
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRowActionChip({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          boxShadow: const [BauhausDesign.shadowHardXs],
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 15,
          color: BauhausDesign.readableOnColor(color),
        ),
      ),
    );
  }

  bool _hasDisplayValue(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return false;
    final notSet = AppLocalizations.of(context)!.notSet.toLowerCase();
    return normalized.toLowerCase() != notSet;
  }

  Widget _buildActionIcon({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Icon(icon, color: Theme.of(context).colorScheme.onSurface),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _SectionHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _SectionHeaderDelegate({required this.child, required this.height});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        boxShadow: overlapsContent ? const [BauhausDesign.shadowHardXs] : null,
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant _SectionHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

/// Status pill for the Stripe Connect card. The label keeps full-contrast ink
/// while the tint and icon carry the meaning: tinted-on-tint label text was
/// the low-contrast element here.
class _StripeStatusBadge extends StatelessWidget {
  const _StripeStatusBadge({
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.border,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color background;
  final Color border;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// In-button progress for Stripe actions, which open an external browser and
/// therefore leave no other visible feedback that the tap registered.
class _StripeActionProgress extends StatelessWidget {
  const _StripeActionProgress();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: BauhausDesign.space2),
        Text(AppLocalizations.of(context)!.stripeActionInProgress),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  final Color color;

  const _MapGridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const gridSize = 20.0;
    for (double i = 0; i < size.width; i += gridSize) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += gridSize) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
