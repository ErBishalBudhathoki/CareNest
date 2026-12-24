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
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class SubscriptionView extends ConsumerStatefulWidget {
  const SubscriptionView({super.key});

  @override
  ConsumerState<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends ConsumerState<SubscriptionView> {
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
    final theme = TerminalTheme.textTheme(context);
    final storeName = Platform.isIOS ? 'the App Store' : 'Google Play';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Theme.of(
        context,
      ).colorScheme.outline.withValues(alpha: 0.55),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(BauhausDesign.space4),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            boxShadow: const [BauhausDesign.shadowHard],
          ),
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: BauhausDesign.space3),
                  Expanded(
                    child: Text(
                      l10n.subscriptionConfirmTitle.toUpperCase(),
                      style: theme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: BauhausDesign.space4),
              Text(
                l10n.subscriptionConfirmBody,
                style: theme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: BauhausDesign.space2),
              Text(
                l10n.subscriptionConfirmStore(storeName),
                style: theme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: BauhausDesign.space2),
              Text(
                // The Play license-tester carve-out is Android-only; quoting it
                // on iOS would misstate how the App Store bills the user.
                Platform.isAndroid
                    ? l10n.subscriptionConfirmPlayNotice
                    : l10n.subscriptionConfirmGenericNotice,
                style: theme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: BauhausDesign.space4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                          width: 2,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                        ),
                      ),
                      child: Text(
                        l10n.cancelButton.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  SizedBox(width: BauhausDesign.space3),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.secondary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onSecondary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: Text(
                        l10n.continueButton.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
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
    final l10n = AppLocalizations.of(context)!;
    final organizationId = _resolveOrganizationId();
    final status = organizationId == null
        ? null
        : ref.watch(organizationSubscriptionProvider(organizationId));
    final statusValue = status?.asData?.value;
    final isActive = statusValue == 'active' || statusValue == 'grace';

    // The store is the only source of truth for the amount charged. A
    // hardcoded fallback would quote a price the user may never be billed.
    final hasStorePrice = _product != null;
    final priceText =
        _product?.price ?? l10n.subscriptionPriceConfirmedAtCheckout;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.subscriptionTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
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
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusBanner(context, l10n, status),
              SizedBox(height: BauhausDesign.space4),
              Text(
                l10n.subscriptionDescription,
                style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: BauhausDesign.space4),
              _buildPriceCard(
                context,
                l10n,
                priceText,
                hasStorePrice: hasStorePrice,
              ),
              SizedBox(height: BauhausDesign.space4),
              _buildFeaturesList(context, l10n),
              SizedBox(height: BauhausDesign.space4),
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  color: TerminalTheme.error.withValues(alpha: 0.08),
                  child: Text(
                    _errorMessage!,
                    style: TerminalTheme.textTheme(
                      context,
                    ).bodySmall?.copyWith(color: TerminalTheme.error),
                  ),
                ),
              if (_errorMessage != null) SizedBox(height: BauhausDesign.space4),
              if (_purchasePending) ...[
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: TerminalTheme.warning.withValues(alpha: 0.12),
                    border: Border.all(color: TerminalTheme.warning, width: 2),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.hourglass_top, color: TerminalTheme.warning),
                      SizedBox(width: BauhausDesign.space3),
                      Expanded(
                        child: Text(
                          l10n.subscriptionPendingBanner,
                          style: TerminalTheme.textTheme(context).bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: BauhausDesign.space4),
              ],
              _buildButtons(
                context,
                l10n,
                isActive: isActive,
                isPending: _purchasePending,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<String>? status,
  ) {
    final statusText = status?.when(
      data: (value) => value,
      loading: () => null,
      error: (_, _) => null,
    );
    Color color = TerminalTheme.warning;
    String text = l10n.subscriptionStatusUnknown;
    if (statusText == 'active') {
      color = TerminalTheme.success;
      text = l10n.subscriptionStatusActive;
    } else if (statusText == 'grace') {
      color = TerminalTheme.warning;
      text = l10n.subscriptionStatusGrace;
    } else if (statusText == 'expired' ||
        statusText == 'revoked' ||
        statusText == 'refunded') {
      color = TerminalTheme.error;
      text = l10n.subscriptionStatusExpired;
    } else if (statusText == 'none') {
      color = TerminalTheme.warning;
      text = l10n.subscriptionStatusUnknown;
    }
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: color, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Row(
        children: [
          Icon(
            statusText == 'active' ? Icons.check_circle : Icons.error_outline,
            color: color,
          ),
          SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Text(
              text,
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(
    BuildContext context,
    AppLocalizations l10n,
    String priceText, {
    required bool hasStorePrice,
  }) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.subscriptionPricePerMonth,
                  style: TerminalTheme.textTheme(context).bodyMedium
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                SizedBox(height: 4),
                Text(
                  l10n.subscriptionDescription,
                  style: TerminalTheme.textTheme(context).bodySmall
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Text(
              priceText,
              textAlign: TextAlign.end,
              style: hasStorePrice
                  ? TerminalTheme.textTheme(
                      context,
                    ).displaySmall?.copyWith(color: TerminalTheme.primary)
                  : TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesList(BuildContext context, AppLocalizations l10n) {
    final features = [
      l10n.subscriptionFeature1,
      l10n.subscriptionFeature2,
      l10n.subscriptionFeature3,
      l10n.subscriptionFeature4,
    ];
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: features
            .map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                child: Row(
                  children: [
                    Icon(Icons.check, color: TerminalTheme.success, size: 20),
                    SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Text(
                        f,
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildButtons(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isActive,
    required bool isPending,
  }) {
    final theme = TerminalTheme.textTheme(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          // Already subscribed: don't offer another purchase.
          onPressed: (_loading || isActive || isPending)
              ? null
              : _handleSubscribe,
          style: ElevatedButton.styleFrom(
            backgroundColor: isActive
                ? Theme.of(context).colorScheme.surfaceContainer
                : TerminalTheme.secondary,
            foregroundColor: isActive
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : Theme.of(context).colorScheme.surface,
            disabledBackgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainer,
            disabledForegroundColor: Theme.of(
              context,
            ).colorScheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          ),
          child: _loading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onInverseSurface,
                  ),
                )
              : Text(
                  isActive
                      ? l10n.subscriptionActiveLabel
                      : isPending
                      ? l10n.subscriptionAwaitingStoreApproval
                      : l10n.subscriptionBuyButton,
                  style: theme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: isActive
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.surface,
                  ),
                ),
        ),
        SizedBox(height: BauhausDesign.space3),
        OutlinedButton(
          onPressed: _loading ? null : _handleRestore,
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          ),
          child: Text(l10n.subscriptionRestoreButton),
        ),
        SizedBox(height: BauhausDesign.space3),
        TextButton(
          onPressed: _loading ? null : _handleManage,
          child: Text(l10n.subscriptionManageButton),
        ),
        if (BuildConfig.enableDevSubscriptionReset) ...[
          SizedBox(height: BauhausDesign.space4),
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space2),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.subscriptionDevTools.toUpperCase(),
                  style: theme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: BauhausDesign.space2),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _loading ? null : _handleDevReset,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    child: Text(l10n.resetSubscriptionDev),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
