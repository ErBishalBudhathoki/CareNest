import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/admin/views/stripe_dashboard_view.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/features/organization/views/subscription_view.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

class PaymentSettingsView extends ConsumerStatefulWidget {
  const PaymentSettingsView({super.key});

  @override
  ConsumerState<PaymentSettingsView> createState() =>
      _PaymentSettingsViewState();
}

class _PaymentSettingsViewState extends ConsumerState<PaymentSettingsView>
    with WidgetsBindingObserver {
  String? _organizationId;
  bool _stripeActionBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final orgId = _resolveOrganizationId();
      if (orgId != null) {
        ref.invalidate(stripeConnectStatusProvider(orgId));
        ref.invalidate(organizationSubscriptionProvider(orgId));
      }
    }
  }

  /// Resolve the org id even when `organizationProvider.currentOrganization`
  /// has not been loaded, so both cards show the correct live state.
  String? _resolveOrganizationId() {
    final fromOrg = ref.read(organizationProvider).currentOrganization?.id;
    if (fromOrg != null && fromOrg.trim().isNotEmpty) return fromOrg.trim();
    try {
      final fromProvider = ref.read(app_providers.organizationIdProvider);
      if (fromProvider != null && fromProvider.trim().isNotEmpty) {
        return fromProvider.trim();
      }
    } catch (_) {}
    try {
      final fromPrefs = ref
          .read(app_providers.sharedPreferencesProvider)
          .getOrganizationId();
      if (fromPrefs != null && fromPrefs.trim().isNotEmpty) {
        return fromPrefs.trim();
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final organizationState = ref.watch(organizationProvider);
    final organization = organizationState.currentOrganization;
    final organizationId = _resolveOrganizationId();
    _organizationId = organizationId;
    final connectStatus = organizationId == null
        ? null
        : ref.watch(stripeConnectStatusProvider(organizationId));
    // Three states: no account linked / linked but Stripe onboarding
    // incomplete / fully able to charge. Collapsing the first two into
    // "not connected" is what hid newly-linked accounts.
    final statusMap = connectStatus?.asData?.value;
    final isLinked = statusMap?['hasAccount'] == true;
    final isConnected = stripeCanCharge(statusMap);
    // "No account linked" and "we could not find out" are different states.
    // Treating an unfinished or failed request as unlinked told operators their
    // Stripe account had vanished and offered to create a second one.
    final hasStatusError = connectStatus?.hasError ?? false;
    final isStatusUnknown = statusMap == null;
    final statusLabel = isConnected
        ? l10n.paymentSettingsConnected
        : isStatusUnknown
        ? (hasStatusError
              ? l10n.paymentSettingsStatusUnavailable
              : l10n.paymentSettingsCheckingStatus)
        : isLinked
        ? l10n.paymentSettingsActionNeeded
        : l10n.paymentSettingsNotConnectedTitle;
    final statusColor = isConnected
        ? BauhausDesign.success
        : (isStatusUnknown ? BauhausDesign.secondary : BauhausDesign.warning);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.paymentSettingsTitle,
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: BauhausDesign
            .primary, // Standardized: Bauhaus primary (amber/yellow)
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary, // Standardized
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Container(
            color: Theme.of(context).colorScheme.outline,
            height: 2.0,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: BauhausDesign.secondary,
        onRefresh: () async {
          final orgId = _resolveOrganizationId();
          if (orgId != null) {
            ref.invalidate(stripeConnectStatusProvider(orgId));
            ref.invalidate(organizationSubscriptionProvider(orgId));
            try {
              await ref.read(stripeConnectStatusProvider(orgId).future);
            } catch (_) {}
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                  boxShadow: const [BauhausDesign.shadowHardSm],
                ),
                child: Row(
                  children: [
                    Icon(Icons.account_balance, color: BauhausDesign.secondary),
                    const SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Text(
                        'Stripe payout account',
                        style: BauhausDesign.getTextTheme(context).bodyMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BauhausDesign.space2,
                        vertical: BauhausDesign.space1,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: BauhausDesign.getTextTheme(context).labelSmall
                            ?.copyWith(
                              color: _inkOn(statusColor),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                l10n.paymentSettingsStripePayoutTitle,
                style: BauhausDesign.getTextTheme(context).titleMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.paymentSettingsStripePayoutSubtitle,
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                  boxShadow: const [BauhausDesign.shadowHardSm],
                ),
                padding: const EdgeInsets.all(BauhausDesign.space4),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isConnected
                                ? BauhausDesign.success
                                : BauhausDesign.warning,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            isConnected
                                ? Icons.check
                                : (isLinked
                                      ? Icons.hourglass_empty
                                      : Icons.link),
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isConnected
                                    ? l10n.paymentSettingsAccountConnectedTitle
                                    : isStatusUnknown
                                    ? (hasStatusError
                                          ? l10n.paymentSettingsStatusUnavailable
                                          : l10n.paymentSettingsCheckingStatus)
                                    : (isLinked
                                          ? l10n.paymentSettingsPendingTitle
                                          : l10n.paymentSettingsNotConnectedTitle),
                                style: BauhausDesign.getTextTheme(context)
                                    .labelLarge
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isConnected
                                    ? l10n.paymentSettingsActiveDesc
                                    : isStatusUnknown
                                    ? (hasStatusError
                                          ? l10n
                                                .paymentSettingsStatusUnavailableDesc
                                          : l10n.paymentSettingsCheckingStatus)
                                    : (isLinked
                                          ? l10n.paymentSettingsPendingDesc
                                          : l10n.paymentSettingsConnectDesc),
                                style: BauhausDesign.getTextTheme(context)
                                    .bodyMedium
                                    ?.copyWith(
                                      // Status copy decides whether money can
                                      // reach the organisation; muted small
                                      // text was the low-contrast element.
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    if (isStatusUnknown)
                      InkWell(
                        onTap: hasStatusError && organizationId != null
                            ? () {
                                ref.invalidate(
                                  stripeConnectStatusProvider(organizationId),
                                );
                              }
                            : null,
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            hasStatusError
                                ? l10n.paymentSettingsRetryStatusCheck
                                : l10n.paymentSettingsCheckingStatus,
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      )
                    else if (!isLinked)
                      InkWell(
                        onTap: _stripeActionBusy
                            ? null
                            : () => _openStripeOnboarding(organizationId),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: BauhausDesign.secondary,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                            boxShadow: const [BauhausDesign.shadowHardSm],
                          ),
                          child: Text(
                            _stripeActionBusy
                                ? l10n.stripeOpeningBrowser
                                : l10n.paymentSettingsConnectButton,
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainer,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      )
                    else if (!isConnected)
                      InkWell(
                        onTap: _stripeActionBusy
                            ? null
                            : () => _openStripeOnboarding(organizationId),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: BauhausDesign.warning,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                            boxShadow: const [BauhausDesign.shadowHardSm],
                          ),
                          child: Text(
                            _stripeActionBusy
                                ? l10n.stripeOpeningBrowser
                                : l10n.stripeCompleteVerification,
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      )
                    else
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const StripeDashboardView(),
                            ),
                          );
                        },
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                            boxShadow: const [BauhausDesign.shadowHardSm],
                          ),
                          child: Text(
                            l10n.paymentSettingsViewDashboardButton,
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      ),
                    if (isLinked) ...[
                      const SizedBox(height: BauhausDesign.space3),
                      InkWell(
                        onTap: _stripeActionBusy
                            ? null
                            : () => _confirmDisconnectStripe(
                                context,
                                organizationId!,
                              ),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            border: Border.all(
                              color: BauhausDesign.error,
                              width: 2,
                            ),
                            boxShadow: _stripeActionBusy
                                ? null
                                : const [BauhausDesign.shadowHardSm],
                          ),
                          child: Text(
                            _stripeActionBusy
                                ? l10n.stripeDisconnecting
                                : l10n.disconnectStripeCaps,
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: BauhausDesign.error,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              _buildSubscriptionCard(context, organizationId),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens Stripe onboarding once, ignoring repeat taps while the link is
  /// being created and handed to the browser.
  Future<void> _openStripeOnboarding(String? organizationId) async {
    if (_stripeActionBusy) return;
    if (organizationId == null) {
      showErrorSnack(
        context,
        AppLocalizations.of(context)!.subscriptionOrgUnavailable,
      );
      return;
    }
    setState(() => _stripeActionBusy = true);
    try {
      final url = await ref
          .read(paymentViewModelProvider.notifier)
          .createOnboardingLink(organizationId);
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch Stripe URL');
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, friendlyStripeError(e));
    } finally {
      if (mounted) setState(() => _stripeActionBusy = false);
    }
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
              foregroundColor: Theme.of(
                context,
              ).colorScheme.onPrimary, // Standardized
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context)!.disconnectCaps),
          ),
        ],
      ),
    );
    if (confirmed != true || _stripeActionBusy) return;

    setState(() => _stripeActionBusy = true);
    try {
      await ref
          .read(paymentViewModelProvider.notifier)
          .disconnectStripe(organizationId);
      if (mounted) {
        showSuccessSnack(
          context,
          AppLocalizations.of(context)!.stripeDisconnected,
        );
        ref.invalidate(stripeConnectStatusProvider(organizationId));
      }
    } catch (e) {
      if (mounted) {
        showErrorSnack(context, friendlyStripeError(e));
      }
    } finally {
      if (mounted) setState(() => _stripeActionBusy = false);
    }
  }

  /// Ink that stays readable on a solid fill, independent of the app theme:
  /// a fixed amber block always needs dark ink, a dark teal block light ink.
  Color _inkOn(Color fill) =>
      ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
      ? Colors.white
      : BauhausDesign.textDark;

  Widget _buildSubscriptionCard(BuildContext context, String? organizationId) {
    final status = organizationId == null
        ? null
        : ref.watch(organizationSubscriptionProvider(organizationId));
    final statusText = status?.when(
      data: (value) => value,
      loading: () => null,
      error: (_, _) => null,
    );
    final isActive = statusText == 'active' || statusText == 'grace';
    final l10n = AppLocalizations.of(context)!;
    final statusLabel = isActive
        ? l10n.subscriptionStatusActive
        : (statusText == null
              ? l10n.subscriptionStatusUnknown
              : statusText.toUpperCase());

    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.paymentSettingsSubscriptionCardTitle,
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space2,
                  vertical: BauhausDesign.space1,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? BauhausDesign.success
                      : BauhausDesign.warning,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 1,
                  ),
                ),
                child: Text(
                  statusLabel,
                  style: BauhausDesign.getTextTheme(context).labelSmall
                      ?.copyWith(
                        color: _inkOn(
                          isActive
                              ? BauhausDesign.success
                              : BauhausDesign.warning,
                        ),
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            l10n.paymentSettingsSubscriptionCardDesc,
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionView()),
              );
            },
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BauhausDesign.secondary,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
                boxShadow: const [BauhausDesign.shadowHardSm],
              ),
              child: Text(
                (isActive
                        ? l10n.subscriptionManageButton
                        : l10n.subscriptionSubscribeButton)
                    .toUpperCase(),
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: _inkOn(BauhausDesign.secondary),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
