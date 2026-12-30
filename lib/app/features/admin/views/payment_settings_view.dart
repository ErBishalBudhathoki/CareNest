import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/admin/views/stripe_dashboard_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/features/organization/models/organization_model.dart';
import 'package:carenest/app/features/organization/views/subscription_view.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentSettingsView extends ConsumerStatefulWidget {
  const PaymentSettingsView({super.key});

  @override
  ConsumerState<PaymentSettingsView> createState() =>
      _PaymentSettingsViewState();
}

class _PaymentSettingsViewState extends ConsumerState<PaymentSettingsView>
    with WidgetsBindingObserver {
  static const List<int> _termOptions = [7, 14, 30];

  bool _stripeActionBusy = false;
  bool _savingPrefs = false;
  bool _prefsLoaded = false;
  String? _loadedForOrgId;

  int _selectedTermDays = 14;
  bool _overdueReminders = true;
  bool _preDueNotice = true;
  bool _planManagerCc = false;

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

  String _prefKey(String base, String? orgId) =>
      orgId == null || orgId.isEmpty ? base : '${base}_$orgId';

  void _hydrateLocalPrefs(String? orgId) {
    if (_prefsLoaded && _loadedForOrgId == orgId) return;
    _loadedForOrgId = orgId;
    _prefsLoaded = true;
    try {
      final prefs = ref.read(app_providers.sharedPreferencesProvider);
      final savedTerms = prefs.getInt(_prefKey('payment_terms_days', orgId));
      if (savedTerms != null && _termOptions.contains(savedTerms)) {
        _selectedTermDays = savedTerms;
      }
      _overdueReminders =
          prefs.getBool(_prefKey('payment_overdue_reminders', orgId)) ?? true;
      _preDueNotice =
          prefs.getBool(_prefKey('payment_pre_due_notice', orgId)) ?? true;
      _planManagerCc =
          prefs.getBool(_prefKey('payment_plan_manager_cc', orgId)) ?? false;
    } catch (_) {
      // Keep defaults when preferences storage is unavailable.
    }
  }

  Future<void> _saveSettings(String? orgId) async {
    if (_savingPrefs) return;
    setState(() => _savingPrefs = true);
    try {
      final prefs = ref.read(app_providers.sharedPreferencesProvider);
      await prefs.ready;
      await prefs.setInt(
        _prefKey('payment_terms_days', orgId),
        _selectedTermDays,
      );
      await prefs.setBool(
        _prefKey('payment_overdue_reminders', orgId),
        _overdueReminders,
      );
      await prefs.setBool(
        _prefKey('payment_pre_due_notice', orgId),
        _preDueNotice,
      );
      await prefs.setBool(
        _prefKey('payment_plan_manager_cc', orgId),
        _planManagerCc,
      );
      if (mounted) {
        showSuccessSnack(
          context,
          'Payment defaults saved on this device (NET $_selectedTermDays).',
        );
      }
    } catch (e) {
      if (mounted) {
        showErrorSnack(context, 'Could not save settings locally: $e');
      }
    } finally {
      if (mounted) setState(() => _savingPrefs = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationState = ref.watch(organizationProvider);
    final organization = organizationState.currentOrganization;
    final organizationId = _resolveOrganizationId();
    _hydrateLocalPrefs(organizationId);

    final connectStatus = organizationId == null
        ? null
        : ref.watch(stripeConnectStatusProvider(organizationId));
    // Three states: no account linked / linked but Stripe onboarding
    // incomplete / fully able to charge. Collapsing the first two into
    // "not connected" is what hid newly-linked accounts.
    final statusMap = connectStatus?.asData?.value;
    final isLinked = statusMap?['hasAccount'] == true;
    final isConnected = stripeCanCharge(statusMap);
    final payoutsEnabled = statusMap?['payoutsEnabled'] == true;
    // "No account linked" and "we could not find out" are different states.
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
        ? t.lime
        : (isStatusUnknown
              ? (hasStatusError ? t.error : t.secondary)
              : t.orange);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.paymentSettingsTitle,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                'SYS // 04',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.onPrimary.withValues(alpha: 0.78),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: t.lime,
        backgroundColor: t.panel,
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
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStripeConnectPanel(
                context: context,
                t: t,
                l10n: l10n,
                organization: organization,
                organizationId: organizationId,
                isLinked: isLinked,
                isConnected: isConnected,
                payoutsEnabled: payoutsEnabled,
                isStatusUnknown: isStatusUnknown,
                hasStatusError: hasStatusError,
                statusLabel: statusLabel,
                statusColor: statusColor,
              ),
              const SizedBox(height: 12),
              _buildTermsAndBankPanel(
                context: context,
                t: t,
                organization: organization,
              ),
              const SizedBox(height: 12),
              _buildRemindersPanel(t),
              const SizedBox(height: 12),
              _buildSubscriptionPanel(
                context: context,
                t: t,
                l10n: l10n,
                organizationId: organizationId,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TerminalActionButton(
              label: _savingPrefs ? 'Saving settings...' : 'Save settings',
              icon: Icons.check_sharp,
              isLoading: _savingPrefs,
              onPressed: _savingPrefs
                  ? null
                  : () => _saveSettings(organizationId),
            ),
            const SizedBox(height: 6),
            Text(
              'TERMS & REMINDER DEFAULTS SAVE LOCALLY ON THIS DEVICE',
              textAlign: TextAlign.center,
              style: t.mono(
                size: 9,
                weight: FontWeight.w600,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modulePanel({
    required TerminalThemeContext t,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildStripeConnectPanel({
    required BuildContext context,
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required Organization? organization,
    required String? organizationId,
    required bool isLinked,
    required bool isConnected,
    required bool payoutsEnabled,
    required bool isStatusUnknown,
    required bool hasStatusError,
    required String statusLabel,
    required Color statusColor,
  }) {
    final orgName = (organization?.name.trim().isNotEmpty ?? false)
        ? organization!.name.trim()
        : l10n.paymentSettingsStripePayoutTitle;
    final stripeAcct =
        (organization?.stripeAccountId?.trim().isNotEmpty ?? false)
        ? organization!.stripeAccountId!.trim()
        : (isLinked ? 'LINKED ACCOUNT' : 'NOT LINKED');

    final stateTitle = isConnected
        ? l10n.paymentSettingsAccountConnectedTitle
        : isStatusUnknown
        ? (hasStatusError
              ? l10n.paymentSettingsStatusUnavailable
              : l10n.paymentSettingsCheckingStatus)
        : (isLinked
              ? l10n.paymentSettingsPendingTitle
              : l10n.paymentSettingsNotConnectedTitle);

    final stateDesc = isConnected
        ? l10n.paymentSettingsActiveDesc
        : isStatusUnknown
        ? (hasStatusError
              ? l10n.paymentSettingsStatusUnavailableDesc
              : l10n.paymentSettingsCheckingStatus)
        : (isLinked
              ? l10n.paymentSettingsPendingDesc
              : l10n.paymentSettingsConnectDesc);

    final payoutAccent = isConnected && payoutsEnabled
        ? t.lime
        : (hasStatusError ? t.error : t.orange);
    final payoutBg = isConnected && payoutsEnabled
        ? t.primaryContainer
        : t.card;
    final payoutFg = isConnected && payoutsEnabled
        ? t.onPrimaryContainer
        : payoutAccent;

    return _modulePanel(
      t: t,
      title: '01 // Stripe Connect',
      trailing: TerminalStatusChip(
        label: statusLabel,
        color: statusColor,
        showLed: true,
        fontSize: 9.5,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'MERCHANT ACCOUNT',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      Text(
                        isConnected
                            ? 'VERIFIED'
                            : (isLinked ? 'PENDING' : 'UNLINKED'),
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: statusColor,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    orgName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 15,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Divider(color: t.line, height: 1, thickness: 1),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'ACCT ID',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          stripeAcct,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t
                              .mono(
                                size: 11,
                                weight: FontWeight.w700,
                                color: t.text,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: payoutBg,
                border: Border.all(color: payoutAccent, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isConnected
                              ? 'PAYOUT SETTLEMENT'
                              : stateTitle.toUpperCase(),
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w800,
                            color: payoutFg,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isConnected
                              ? (payoutsEnabled
                                    ? l10n.paymentSettingsActiveDesc
                                    : l10n.paymentSettingsPendingDesc)
                              : stateDesc,
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w500,
                            color: isConnected && payoutsEnabled
                                ? t.onPrimaryContainer
                                : t.text,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.bg,
                      border: Border.all(color: payoutAccent, width: 1),
                    ),
                    child: Text(
                      isConnected
                          ? (payoutsEnabled ? 'ACTIVE' : 'HOLD')
                          : (hasStatusError ? 'ERROR' : 'OFF'),
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: payoutAccent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (isStatusUnknown)
              TerminalActionButton(
                label: hasStatusError
                    ? l10n.paymentSettingsRetryStatusCheck
                    : l10n.paymentSettingsCheckingStatus,
                icon: hasStatusError ? Icons.refresh_sharp : Icons.sync_sharp,
                outlined: true,
                onPressed: hasStatusError && organizationId != null
                    ? () {
                        ref.invalidate(
                          stripeConnectStatusProvider(organizationId),
                        );
                      }
                    : null,
              )
            else if (!isLinked)
              TerminalActionButton(
                label: _stripeActionBusy
                    ? l10n.stripeOpeningBrowser
                    : l10n.paymentSettingsConnectButton,
                icon: Icons.link_sharp,
                isLoading: _stripeActionBusy,
                onPressed: _stripeActionBusy
                    ? null
                    : () => _openStripeOnboarding(organizationId),
              )
            else if (!isConnected)
              TerminalActionButton(
                label: _stripeActionBusy
                    ? l10n.stripeOpeningBrowser
                    : l10n.stripeCompleteVerification,
                icon: Icons.verified_user_outlined,
                background: t.orange,
                isLoading: _stripeActionBusy,
                onPressed: _stripeActionBusy
                    ? null
                    : () => _openStripeOnboarding(organizationId),
              )
            else
              TerminalActionButton(
                label: l10n.paymentSettingsViewDashboardButton,
                icon: Icons.open_in_new_sharp,
                outlined: true,
                borderColor: t.lime,
                foreground: t.lime,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const StripeDashboardView(),
                    ),
                  );
                },
              ),
            if (isLinked) ...[
              const SizedBox(height: 8),
              TerminalActionButton(
                label: _stripeActionBusy
                    ? l10n.stripeDisconnecting
                    : l10n.disconnectStripeCaps,
                icon: Icons.link_off_sharp,
                outlined: true,
                borderColor: t.error,
                foreground: t.error,
                height: 42,
                onPressed: _stripeActionBusy
                    ? null
                    : () => _confirmDisconnectStripe(context, organizationId!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTermsAndBankPanel({
    required BuildContext context,
    required TerminalThemeContext t,
    required Organization? organization,
  }) {
    final bank = organization?.bankDetails;
    final hasBank =
        bank != null &&
        ((bank.accountName?.trim().isNotEmpty ?? false) ||
            (bank.bsb?.trim().isNotEmpty ?? false) ||
            (bank.accountNumber?.trim().isNotEmpty ?? false));

    return _modulePanel(
      t: t,
      title: '02 // Payment Terms & Bank',
      trailing: Text(
        'AUD',
        style: t.mono(
          size: 10,
          weight: FontWeight.w700,
          color: t.muted,
          letterSpacing: 0.7,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'DEFAULT INVOICE TERMS',
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: t.bg,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _termOptions.length; i++) ...[
                    if (i > 0) Container(width: 1, height: 40, color: t.line),
                    Expanded(
                      child: InkWell(
                        onTap: () =>
                            setState(() => _selectedTermDays = _termOptions[i]),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          color: _selectedTermDays == _termOptions[i]
                              ? t.lime
                              : t.card,
                          child: Text(
                            'NET ${_termOptions[i]}',
                            style: t
                                .mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: _selectedTermDays == _termOptions[i]
                                      ? t.onPrimary
                                      : t.muted,
                                  letterSpacing: 0.7,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: t.line, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'LINKED PAYOUT BANK',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        Text(
                          hasBank ? 'PRIMARY' : 'UNSET',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: hasBank ? t.lime : t.orange,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasBank) ...[
                    if (bank.bankName?.trim().isNotEmpty ?? false)
                      _bankRow(t, 'BANK', bank.bankName!.trim(), isMono: false),
                    _bankRow(
                      t,
                      'ACCOUNT NAME',
                      bank.accountName?.trim().isNotEmpty == true
                          ? bank.accountName!.trim()
                          : '—',
                      isMono: false,
                    ),
                    _bankRow(
                      t,
                      'BSB',
                      bank.bsb?.trim().isNotEmpty == true
                          ? bank.bsb!.trim()
                          : '—',
                    ),
                    _bankRow(
                      t,
                      'ACCOUNT',
                      bank.accountNumber?.trim().isNotEmpty == true
                          ? bank.accountNumber!.trim()
                          : '—',
                      showDivider: false,
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'No payout bank details recorded for this organisation.',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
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

  Widget _bankRow(
    TerminalThemeContext t,
    String label,
    String value, {
    bool isMono = true,
    bool showDivider = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            )
          : null,
      child: Row(
        children: [
          Text(
            label,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: isMono
                  ? t
                        .mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: t.text,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        )
                  : t.display(size: 13, weight: FontWeight.w700, color: t.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemindersPanel(TerminalThemeContext t) {
    return _modulePanel(
      t: t,
      title: '03 // Auto-Reminders',
      trailing: Text(
        'DISPATCH',
        style: t.mono(
          size: 10,
          weight: FontWeight.w700,
          color: t.muted,
          letterSpacing: 0.7,
        ),
      ),
      child: Column(
        children: [
          _reminderRow(
            t: t,
            title: 'Overdue invoice reminders',
            subtitle: 'Auto-send at +3d and +7d overdue',
            value: _overdueReminders,
            onChanged: (v) => setState(() => _overdueReminders = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _reminderRow(
            t: t,
            title: 'Pre-due 48h notice',
            subtitle: 'Notify participant 48h prior',
            value: _preDueNotice,
            onChanged: (v) => setState(() => _preDueNotice = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _reminderRow(
            t: t,
            title: 'NDIS plan manager CC',
            subtitle: 'Copy plan manager on all dispatches',
            value: _planManagerCc,
            onChanged: (v) => setState(() => _planManagerCc = v),
          ),
        ],
      ),
    );
  }

  Widget _reminderRow({
    required TerminalThemeContext t,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          BauhausSwitch(
            value: value,
            variant: BauhausSwitchVariant.primary,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionPanel({
    required BuildContext context,
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required String? organizationId,
  }) {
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
        ? l10n.subscriptionStatusActive
        : (statusText == null
              ? l10n.subscriptionStatusUnknown
              : statusText.toUpperCase());
    final badgeColor = isActive ? t.lime : t.orange;

    return _modulePanel(
      t: t,
      title: '04 // ${l10n.paymentSettingsSubscriptionCardTitle}',
      trailing: TerminalStatusChip(
        label: statusLabel,
        color: badgeColor,
        showLed: isActive,
        fontSize: 9.5,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.paymentSettingsSubscriptionCardDesc,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TerminalActionButton(
              label: isActive
                  ? l10n.subscriptionManageButton
                  : l10n.subscriptionSubscribeButton,
              icon: Icons.workspace_premium_outlined,
              background: t.secondary,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SubscriptionView()),
                );
              },
            ),
          ],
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
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.link_off_sharp,
        title: Text(l10n.disconnectStripeQuestion.toUpperCase()),
        content: Text(
          l10n.disconnectStripeBody,
          style: t.mono(
            size: 11.5,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.4,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancelCaps,
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          TerminalActionButton(
            label: l10n.disconnectCaps,
            background: t.error,
            expand: false,
            height: 40,
            onPressed: () => Navigator.pop(dialogContext, true),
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
        showSuccessSnack(context, l10n.stripeDisconnected);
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
}
