import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/backend/api_method.dart';

import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'add_update_invoice_email_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class InvoicingEmailView extends ConsumerStatefulWidget {
  final String email;
  final String genKey;
  final String? organisationName;
  const InvoicingEmailView(
    this.email,
    this.genKey,
    this.organisationName, {
    super.key,
  });

  @override
  ConsumerState<InvoicingEmailView> createState() => _InvoicingEmailViewState();
}

class _InvoicingEmailViewState extends ConsumerState<InvoicingEmailView> {
  var initialData = {};
  late final ApiMethod apiMethod;
  final passwordVisibleNotifier = ValueNotifier<bool>(true);
  late Future<Object> _detailsFuture;

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(app_providers.apiMethodProvider);
    _detailsFuture = getInvoicingEmailDetails(widget.email);
  }

  /// Re-fetches Email Settings so the screen reflects changes saved on the
  /// update form (previously it kept showing the stale FutureBuilder result
  /// until the screen was closed and reopened).
  void _refreshDetails() {
    if (!mounted) return;
    setState(() {
      _detailsFuture = getInvoicingEmailDetails(widget.email);
    });
    ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
  }

  Future<Object> getInvoicingEmailDetails(String email) async {
    try {
      var response = await apiMethod.getInvoicingEmailDetails(
        email,
        widget.genKey,
      );
      debugPrint('getInvoicingEmailDetails Response: $response');
      if (response is String) {
        initialData = jsonDecode(response as String);
      } else {
        initialData = response;
      }
      debugPrint("initialData $initialData");
      return initialData;
    } catch (e) {
      debugPrint('getInvoicingEmailDetails Error: $e');
      return Future.error(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('InvoicingEmailView key: ${widget.genKey}');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'INVOICING EMAIL',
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
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.0),
        child: FutureBuilder(
          future: _detailsFuture,
          builder: (BuildContext context, AsyncSnapshot<Object> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildLoadingState();
            }
            if (snapshot.hasError) {
              return _buildErrorState(
                'Error fetching data: ${snapshot.error}',
                widget.organisationName ?? 'Organization',
              );
            }
            if (snapshot.hasData) {
              Map<String, dynamic> data = snapshot.data as Map<String, dynamic>;
              if (data['message'] == 'Encryption key not found') {
                debugPrint('One ${{widget.genKey}}');
                if (widget.genKey == "update" || widget.genKey == "error") {
                  debugPrint('Two');
                  return _buildErrorState(
                    'Error fetching encryption key',
                    widget.organisationName ?? 'Organization',
                  );
                } else {
                  debugPrint('Three');
                  return _buildEmailDetailsFound(data);
                }
              } else if (data['message'] ==
                  'No invoicing email details found') {
                debugPrint('4');
                return _buildNoDataState(
                  data['message'],
                  data['organisationName'] ?? 'Organization',
                );
              } else if (data['message'] == 'Invoicing email details found') {
                debugPrint('5');
                return _buildEmailDetailsFound(data);
              } else {
                debugPrint('6');
                return _buildNoDataState(
                  "No data found",
                  data['organisationName'] ?? 'Organization',
                );
              }
            }
            debugPrint('7');
            return _buildNoDataState(
              "No data found",
              widget.organisationName ?? 'Organization',
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space8),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(TerminalTheme.primary),
              strokeWidth: 4,
            ),
            const SizedBox(height: BauhausDesign.space4),
            Text(
              'LOADING DETAILS...',
              style: TerminalTheme.textTheme(context).labelLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String errorMessage, String organisationName) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              decoration: BoxDecoration(
                color: TerminalTheme.error,
                borderRadius: BorderRadius.zero,
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface,
                  width: 2,
                ),
              ),
              child: Image.asset(
                'assets/icons/3D Icons/3dicons-flash-dynamic-color.png',
                width: 48,
                height: 48,
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            Text(
              'ERROR',
              style: TerminalTheme.textTheme(
                context,
              ).headlineLarge!.copyWith(color: TerminalTheme.error),
            ),
            const SizedBox(height: BauhausDesign.space2),
            Text(
              errorMessage.toUpperCase(),
              style: TerminalTheme.textTheme(context).bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BauhausDesign.space6),
            _buildModernAddButton(organisationName),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataState(String message, String organisationName) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.zero,
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface,
                  width: 2,
                ),
              ),
              child: Image.asset(
                'assets/icons/3D Icons/3dicons-mail-dynamic-color.png',
                width: 48,
                height: 48,
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            Text(
              'NO CONFIGURATION',
              style: TerminalTheme.textTheme(context).headlineLarge,
            ),
            const SizedBox(height: BauhausDesign.space2),
            Text(
              message,
              style: TerminalTheme.textTheme(context).bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: BauhausDesign.space6),
            _buildModernAddButton(organisationName),
          ],
        ),
      ),
    );
  }

  Widget _buildModernAddButton(String organisationName, {String label = 'ADD EMAIL DETAILS'}) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddUpdateInvoicingEmailView(
                  widget.email,
                  widget.genKey,
                  organisationName,
                ),
              ),
            );
            _refreshDetails();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space6,
              vertical: BauhausDesign.space3,
            ),
            decoration: BoxDecoration(
              color: TerminalTheme.primary,
              borderRadius: BorderRadius.zero,
              border: Border.all(
                color: Theme.of(context).colorScheme.onSurface,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardSm],
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.surface,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailDetailsFound(Map<String, dynamic> data) {
    final details = (data['data'] is Map<String, dynamic>)
        ? data['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final businessName = (details['invoicingBusinessName'] ?? '')
        .toString()
        .trim();
    final email = (details['email'] ?? data['email'] ?? '').toString().trim();
    final password = (details['password'] ?? initialData['password'] ?? '')
        .toString();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space6),
            decoration: _panelDecoration(),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: TerminalTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 1.5,
                    ),
                  ),
                  child: Image.asset(
                    'assets/icons/3D Icons/3dicons-mail-dynamic-color.png',
                    width: 36,
                    height: 36,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONFIGURATION',
                        style: TerminalTheme.textTheme(context).labelLarge!
                            .copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        'Email settings ready',
                        style: TerminalTheme.textTheme(context).bodyMedium!
                            .copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space3,
                    vertical: BauhausDesign.space1,
                  ),
                  decoration: BoxDecoration(
                    color:
                        TerminalTheme.success, // Use success green for Active
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 1.5,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardXs],
                  ),
                  child: Text(
                    'ACTIVE',
                    style: TerminalTheme.textTheme(context).labelLarge!
                        .copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontSize: 12,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),

          // Email Details Section
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space6),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DETAILS',
                  style: TerminalTheme.textTheme(context).headlineLarge!
                      .copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
                const SizedBox(height: BauhausDesign.space4),

                // Business Name
                _buildDetailRow(
                  iconWidget: Image.asset(
                    'assets/icons/3D Icons/3dicons-setting-dynamic-color.png',
                    width: 24,
                    height: 24,
                  ),
                  label: 'BUSINESS NAME',
                  value: businessName.isNotEmpty
                      ? businessName
                      : 'No name found',
                ),
                const SizedBox(height: BauhausDesign.space4),

                // Email Address
                _buildDetailRow(
                  iconWidget: Image.asset(
                    'assets/icons/3D Icons/3dicons-mail-dynamic-color.png',
                    width: 24,
                    height: 24,
                  ),
                  label: 'EMAIL ADDRESS',
                  value: email.isNotEmpty ? email : 'No email found',
                ),
                const SizedBox(height: BauhausDesign.space4),

                // Password (masked)
                _buildDetailRow(
                  iconWidget: Image.asset(
                    'assets/icons/3D Icons/3dicons-lock-dynamic-color.png',
                    width: 24,
                    height: 24,
                  ),
                  label: 'PASSWORD',
                  value: _maskPassword(password),
                  isPassword: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),

          // Action Button
          _buildModernAddButton(
            businessName.isNotEmpty ? businessName : 'Organization',
            label: 'UPDATE EMAIL DETAILS',
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    IconData? icon,
    Widget? iconWidget,
    required String label,
    required String value,
    bool isPassword = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface,
          width: 1.5, // Thicker border
        ),
        boxShadow: const [BauhausDesign.shadowHardXs], // Subtle depth
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.zero,
              border: Border.all(
                color: Theme.of(context).colorScheme.onSurface,
                width: 1.5,
              ),
            ),
            child:
                iconWidget ??
                Icon(
                  icon ?? Icons.help,
                  color: TerminalTheme.secondary,
                  size: 20,
                ),
          ),
          const SizedBox(width: BauhausDesign.space4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TerminalTheme.textTheme(context).labelLarge!
                      .copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface, // Darker text
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: BauhausDesign.space1),
                Text(
                  value,
                  style: TerminalTheme.textTheme(context).bodyLarge!
                      .copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _maskPassword(String password) {
    if (password.trim().isEmpty) {
      return 'Not available';
    }
    return '•' * 8;
  }

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.zero,
      border: Border.all(
        color: Theme.of(context).colorScheme.onSurface,
        width: 2,
      ),
      boxShadow: const [BauhausDesign.shadowHardSm],
    );
  }
}
