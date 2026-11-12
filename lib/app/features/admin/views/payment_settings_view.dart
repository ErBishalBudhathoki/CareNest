import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        ? 'CONNECTED'
        : isStatusUnknown
        ? (hasStatusError ? 'STATUS UNAVAILABLE' : 'CHECKING STATUS')
        : isLinked
        ? 'ACTION NEEDED'
        : 'NOT CONNECTED';
    final statusColor = isConnected
        ? BauhausDesign.success
        : (isStatusUnknown ? BauhausDesign.secondary : BauhausDesign.warning);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'PAYMENT SETTINGS',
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
        systemOverlayStyle: SystemUiOverlayStyle.light,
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
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                'Connect with Stripe',
                style: BauhausDesign.getTextTheme(context).titleMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Link your bank account to receive payments directly from clients. '
                'We use Stripe Connect to ensure secure and compliant payouts for your NDIS business.',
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
                                    ? 'ACCOUNT CONNECTED'
                                    : isStatusUnknown
                                    ? (hasStatusError
                                          ? 'STATUS UNAVAILABLE'
                                          : 'CHECKING STRIPE STATUS…')
                                    : (isLinked
                                          ? AppLocalizations.of(
                                              context,
                                            )!.paymentSettingsPendingTitle
                                          : 'NOT CONNECTED'),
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
                                    ? 'Your Stripe account is active and ready to receive payouts.'
                                    : isStatusUnknown
                                    ? (hasStatusError
                                          ? 'We could not confirm this organisation\'s Stripe status. Retry before linking an account.'
                                          : 'Checking whether this organisation already has a Stripe account.')
                                    : (isLinked
                                          ? AppLocalizations.of(
                                              context,
                                            )!.paymentSettingsPendingDesc
                                          : 'Connect your account to start accepting payments.'),
                                style: BauhausDesign.getTextTheme(context)
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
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
                                ? 'RETRY STATUS CHECK'
                                : 'CHECKING STRIPE STATUS…',
                            style: BauhausDesign.getTextTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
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
                                ? 'OPENING STRIPE…'
                                : 'CONNECT WITH STRIPE',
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
                                ? 'OPENING STRIPE…'
                                : AppLocalizations.of(
                                    context,
                                  )!.stripeCompleteVerification,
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
                            'VIEW STRIPE DASHBOARD',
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
                        onTap: () =>
                            _confirmDisconnectStripe(context, organizationId!),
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
                            boxShadow: const [BauhausDesign.shadowHardSm],
                          ),
                          child: Text(
                            'DISCONNECT STRIPE',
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
        'We could not load your organisation. Please reopen the screen.',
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
        content: const Text(
          'This will remove the linked Stripe account. Clients will no longer '
          'be able to pay invoices online until you reconnect.',
        ),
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
        showSuccessSnack(context, 'Stripe account disconnected.');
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
    final statusLabel = isActive
        ? 'ACTIVE'
        : (statusText == null ? 'UNKNOWN' : statusText.toUpperCase());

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
                'APP SUBSCRIPTION',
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
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            'Activate your CareNest subscription to unlock invoicing, payments, '
            'scheduling and timesheets. Subscriptions are handled by the app store.',
            style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                isActive ? 'MANAGE SUBSCRIPTION' : 'SUBSCRIBE',
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.surfaceContainer,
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
