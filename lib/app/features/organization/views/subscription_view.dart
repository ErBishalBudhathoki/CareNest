import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/organization/services/app_subscription_service.dart';
import 'package:carenest/app/features/invoice/repositories/payment_repository.dart';
import 'package:carenest/config/build_config.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

class SubscriptionView extends StatelessWidget {
  const SubscriptionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _SubscriptionViewBody(),
    );
  }
}

class _SubscriptionViewBody extends ConsumerStatefulWidget {
  const _SubscriptionViewBody();

  @override
  ConsumerState<_SubscriptionViewBody> createState() =>
      _SubscriptionViewState();
}

class _SubscriptionViewState extends ConsumerState<_SubscriptionViewBody> {
  final AppSubscriptionService _service = AppSubscriptionService();
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _product;
  bool _loading = false;
  String? _errorMessage;
  bool _purchaseHandled = false;
  bool _purchasePending = false;

  @override
  void initState() {
    super.initState();
    _purchaseSubscription = _service.purchaseUpdates.listen(
      _onPurchaseUpdates,
      onError: (Object e) {
        if (mounted) {
          setState(() => _errorMessage = friendlyErrorMessage(e));
        }
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProduct());
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadProduct() async {
    try {
      final product = await _service.loadMonthlyProduct();
      if (mounted) {
        setState(() {
          _product = product;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorMessage = friendlyErrorMessage(
            e,
            fallback: AppLocalizations.of(context)!.subscriptionUnavailable,
          ),
        );
      }
    }
  }

  /// Resolve the organisation id from the most reliable available source.
  /// `organizationProvider.currentOrganization` can be null depending on which
  /// screen the user came from, which previously broke purchase verification.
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

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      await _processPurchase(purchase);
    }
  }

  Future<void> _processPurchase(PurchaseDetails purchase) async {
    switch (purchase.status) {
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        await _verifyAndActivate(purchase);
        break;
      case PurchaseStatus.error:
        final code = purchase.error?.code ?? '';
        debugPrint(
          '[subscription] purchase error code=$code '
          'message=${purchase.error?.message}',
        );
        if (mounted) {
          setState(() {
            _purchaseHandled = true;
            _purchasePending = false;
            _errorMessage = friendlyErrorMessage(
              purchase.error?.message,
              fallback: AppLocalizations.of(
                context,
              )!.subscriptionPurchaseStoreFailed,
            );
            _loading = false;
          });
        }
        // The account may already own the subscription (e.g. after a previous
        // test purchase). Restore it so we can verify and activate.
        try {
          await _service.restorePurchases();
        } catch (_) {}
        break;
      case PurchaseStatus.canceled:
        if (mounted) {
          setState(() {
            _loading = false;
            _purchasePending = false;
          });
        }
        break;
      case PurchaseStatus.pending:
        // Ask-to-Buy / slow approvals can take minutes. Show an explicit
        // "waiting for approval" state instead of an eternal spinner so the
        // user knows the app is not stuck, and let them keep using it.
        if (mounted) {
          setState(() {
            _loading = false;
            _purchasePending = true;
            _errorMessage = null;
          });
        }
        break;
    }
  }

  Future<void> _verifyAndActivate(PurchaseDetails purchase) async {
    final organizationId = _resolveOrganizationId();
    try {
      if (organizationId == null) {
        throw StateError('Organization data is unavailable');
      }
      final repository = ref.read(paymentRepositoryProvider);
      final verificationToken =
          purchase.verificationData.serverVerificationData;

      final Map<String, dynamic> result;
      if (Platform.isAndroid) {
        result = await repository.verifyGooglePurchase(
          organizationId: organizationId,
          purchaseToken: verificationToken,
          productId: purchase.productID,
          subscriptionId: purchase.productID,
        );
      } else {
        result = await repository.verifyApplePurchase(
          organizationId: organizationId,
          transactionJws: verificationToken,
          productId: purchase.productID,
        );
      }

      if (result['success'] != true) {
        throw StateError(
          result['message']?.toString() ?? 'Subscription verification failed',
        );
      }

      await _service.completeVerifiedPurchase(purchase);
      ref.invalidate(organizationSubscriptionProvider(organizationId));

      if (mounted) {
        setState(() {
          _purchaseHandled = true;
          _loading = false;
          _purchasePending = false;
          _errorMessage = null;
        });
        showSuccessSnack(
          context,
          AppLocalizations.of(context)!.subscriptionActivated,
        );
      }
    } catch (e) {
      // Do NOT acknowledge on failure. Leaving the purchase unacknowledged lets
      // Play redeliver it on restore/next launch so verification can be retried,
      // and Play auto-refunds if it is never acknowledged.
      if (mounted) {
        setState(() {
          _purchaseHandled = true;
          _loading = false;
          _errorMessage = friendlyErrorMessage(e);
        });
      }
    }
  }

  Future<bool> _confirmSubscribe() async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final storeName = Platform.isIOS ? 'the App Store' : 'Google Play';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: t.bg.withValues(alpha: 0.78),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.lime,
          borderWidth: 1.5,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16),
                      border: Border.all(color: t.lime, width: 1.5),
                    ),
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: t.lime,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.subscriptionConfirmTitle.toUpperCase(),
                      style: t.display(
                        size: 16,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l10n.subscriptionConfirmBody,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: t.text,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.subscriptionConfirmStore(storeName),
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                // The Play license-tester carve-out is Android-only; quoting it
                // on iOS would misstate how the App Store bills the user.
                Platform.isAndroid
                    ? l10n.subscriptionConfirmPlayNotice
                    : l10n.subscriptionConfirmGenericNotice,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.cancelButton,
                      outlined: true,
                      borderColor: t.line,
                      foreground: t.text,
                      onPressed: () => Navigator.pop(dialogContext, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.continueButton,
                      background: t.lime,
                      onPressed: () => Navigator.pop(dialogContext, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  Future<void> _handleSubscribe() async {
    if (!await _confirmSubscribe()) return;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
      _purchaseHandled = false;
      _purchasePending = false;
    });
    try {
      final product = _product ?? await _service.loadMonthlyProduct();
      _product = product;
      final started = await _service.purchaseMonthly(product);
      if (!started && mounted) {
        setState(() => _loading = false);
      }
      // Completion is delivered via the purchase stream.
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = friendlyErrorMessage(
            e,
            fallback: AppLocalizations.of(
              context,
            )!.subscriptionPurchaseStartFailed,
          );
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleRestore() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _loading = true;
      _errorMessage = null;
      _purchaseHandled = false;
      _purchasePending = false;
    });
    try {
      await _service.restorePurchases();
      // Restored purchases arrive asynchronously via the store stream. Poll a
      // bounded window instead of waiting out one fixed delay: a fast restore
      // is then acknowledged immediately, and a slow one is not reported as
      // failed while the store is still working.
      const pollInterval = Duration(seconds: 1);
      const maxWait = Duration(seconds: 12);
      var waited = Duration.zero;
      while (mounted && !_purchaseHandled && waited < maxWait) {
        await Future<void>.delayed(pollInterval);
        waited += pollInterval;
      }
      if (mounted && !_purchaseHandled) {
        setState(() {
          _loading = false;
          _errorMessage = l10n.subscriptionRestoreNotConfirmed;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = friendlyErrorMessage(
            e,
            fallback: AppLocalizations.of(context)!.subscriptionRestoreFailed,
          );
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleDevReset() async {
    final organizationId = _resolveOrganizationId();
    if (organizationId == null) {
      showErrorSnack(
        context,
        AppLocalizations.of(context)!.subscriptionOrgUnavailable,
      );
      return;
    }
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await ref
          .read(paymentRepositoryProvider)
          .resetSubscription(organizationId);
      if (result['success'] != true) {
        throw StateError(result['message']?.toString() ?? 'Reset failed');
      }
      ref.invalidate(organizationSubscriptionProvider(organizationId));
      if (mounted) {
        showSuccessSnack(
          context,
          AppLocalizations.of(context)!.subscriptionDevResetSuccess,
        );
      }
    } catch (e) {
      if (mounted) {
        showErrorSnack(
          context,
          friendlyErrorMessage(
            e,
            fallback: AppLocalizations.of(context)!.subscriptionDevResetFailed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleManage() async {
    final uri = Platform.isIOS
        ? Uri.parse('https://apps.apple.com/account/subscriptions')
        : Uri.parse('https://play.google.com/store/account/subscriptions');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationId = _resolveOrganizationId();
    final orgName =
        ref.watch(organizationProvider).currentOrganization?.name.trim() ?? '';
    final status = organizationId == null
        ? null
        : ref.watch(organizationSubscriptionProvider(organizationId));
    final statusValue = status?.when(
      data: (value) => value,
      loading: () => null,
      error: (_, _) => null,
    );
    final isActive = statusValue == 'active' || statusValue == 'grace';

    // The store is the only source of truth for the amount charged. A
    // hardcoded fallback would quote a price the user may never be billed.
    final hasStorePrice = _product != null;
    final priceText =
        _product?.price ?? l10n.subscriptionPriceConfirmedAtCheckout;

    final Color statusColor;
    final String statusChipLabel;
    final String statusDetail;
    if (statusValue == 'active') {
      statusColor = t.lime;
      statusChipLabel = 'ACTIVE';
      statusDetail = l10n.subscriptionStatusActive;
    } else if (statusValue == 'grace') {
      statusColor = t.orange;
      statusChipLabel = 'GRACE';
      statusDetail = l10n.subscriptionStatusGrace;
    } else if (statusValue == 'expired' ||
        statusValue == 'revoked' ||
        statusValue == 'refunded') {
      statusColor = t.error;
      statusChipLabel = statusValue!.toUpperCase();
      statusDetail = l10n.subscriptionStatusExpired;
    } else {
      statusColor = t.orange;
      statusChipLabel = _purchasePending ? 'PENDING' : 'UNSET';
      statusDetail = l10n.subscriptionStatusUnknown;
    }

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.subscriptionTitle,
        centerTitle: false,
        onBack: () => Navigator.maybePop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // BILLING',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final orgId = _resolveOrganizationId();
          if (orgId != null) {
            ref.invalidate(organizationSubscriptionProvider(orgId));
          }
          await _loadProduct();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalContextBanner(
                label: 'CURRENT TIER',
                title: l10n.subscriptionPricePerMonth,
                subtitle: orgName.isNotEmpty
                    ? orgName.toUpperCase()
                    : l10n.subscriptionDescription,
                accent: statusColor,
                trailing: TerminalStatusChip(
                  label: statusChipLabel,
                  color: statusColor,
                  showLed: true,
                ),
                footer: Row(
                  children: [
                    Expanded(
                      child: Text(
                        statusDetail,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        hasStorePrice ? priceText : 'STORE CHECK',
                        textAlign: TextAlign.end,
                        style: t.mono(
                          size: hasStorePrice ? 13 : 10,
                          weight: FontWeight.w800,
                          color: t.lime,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'BILLING STATUS',
                      value: statusChipLabel,
                      detail: statusDetail,
                      accent: statusColor,
                      valueColor: statusColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'MONTHLY RATE',
                      value: hasStorePrice ? priceText : 'CHECKOUT',
                      detail: hasStorePrice ? 'Live store price' : priceText,
                      accent: t.cobalt,
                      valueColor: hasStorePrice ? t.lime : t.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (!hasStorePrice) ...[
                TerminalPanel(
                  color: t.card,
                  borderColor: t.line,
                  borderWidth: 1,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    priceText,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w600,
                      color: t.muted,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              const TerminalSectionBar(
                title: 'INCLUDED CAPABILITIES',
                trailing: '04 MODULES',
              ),
              const SizedBox(height: 10),
              _buildFeaturesList(context, l10n),
              const SizedBox(height: 14),
              if (_errorMessage != null) ...[
                TerminalNoticeBanner(message: _errorMessage!, isError: true),
                const SizedBox(height: 14),
              ],
              if (_purchasePending) ...[
                TerminalNoticeBanner(
                  message: l10n.subscriptionPendingBanner,
                  isError: false,
                  label: 'PENDING',
                ),
                const SizedBox(height: 14),
              ],
              _buildSecondaryActions(context, l10n),
            ],
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: isActive
              ? l10n.subscriptionActiveLabel
              : _purchasePending
              ? l10n.subscriptionAwaitingStoreApproval
              : l10n.subscriptionBuyButton,
          isLoading: _loading,
          background: isActive ? t.card : t.lime,
          borderColor: isActive ? t.line : t.lime,
          foreground: isActive ? t.muted : terminalInkOn(t.lime),
          onPressed: (_loading || isActive || _purchasePending)
              ? null
              : _handleSubscribe,
        ),
      ),
    );
  }

  Widget _buildFeaturesList(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    final features = [
      l10n.subscriptionFeature1,
      l10n.subscriptionFeature2,
      l10n.subscriptionFeature3,
      l10n.subscriptionFeature4,
    ];
    return TerminalPanel(
      borderWidth: 1.5,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < features.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    color: t.lime,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.check,
                      color: terminalInkOn(t.lime),
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      features[i].toUpperCase(),
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.5,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSecondaryActions(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalActionButton(
          label: l10n.subscriptionRestoreButton,
          outlined: true,
          borderColor: t.line,
          foreground: t.text,
          onPressed: _loading ? null : _handleRestore,
        ),
        const SizedBox(height: 10),
        TerminalActionButton(
          label: l10n.subscriptionManageButton,
          icon: Icons.open_in_new_rounded,
          outlined: true,
          borderColor: t.cobalt,
          foreground: t.cobalt,
          onPressed: _loading ? null : _handleManage,
        ),
        if (BuildConfig.enableDevSubscriptionReset) ...[
          const SizedBox(height: 16),
          TerminalPanel(
            color: t.orange.withValues(alpha: t.isLight ? 0.08 : 0.1),
            borderColor: t.orange,
            borderWidth: 1.5,
            stripeColor: t.orange,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.subscriptionDevTools.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.orange,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: l10n.resetSubscriptionDev,
                  outlined: true,
                  borderColor: t.orange,
                  foreground: t.orange,
                  onPressed: _loading ? null : _handleDevReset,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
