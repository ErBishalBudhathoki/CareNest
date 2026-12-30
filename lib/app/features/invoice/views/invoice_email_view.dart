import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'add_update_invoice_email_view.dart';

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
      debugPrint('initialData $initialData');
      return initialData;
    } catch (e) {
      debugPrint('getInvoicingEmailDetails Error: $e');
      return Future.error(e);
    }
  }

  Future<void> _openUpdateForm(String organisationName) async {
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
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    debugPrint('InvoicingEmailView key: ${widget.genKey}');

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'INVOICING EMAIL',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              heightFactor: 1,
              child: Text(
                'SMTP',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder(
        future: _detailsFuture,
        builder: (BuildContext context, AsyncSnapshot<Object> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState(t);
          }
          if (snapshot.hasError) {
            return _buildErrorState(
              t,
              'Error fetching data: ${snapshot.error}',
              widget.organisationName ?? 'Organization',
            );
          }
          if (snapshot.hasData) {
            final data = snapshot.data as Map<String, dynamic>;
            if (data['message'] == 'Encryption key not found') {
              if (widget.genKey == 'update' || widget.genKey == 'error') {
                return _buildErrorState(
                  t,
                  'Error fetching encryption key',
                  widget.organisationName ?? 'Organization',
                );
              } else {
                return _buildEmailDetailsFound(t, data);
              }
            } else if (data['message'] == 'No invoicing email details found') {
              return _buildNoDataState(
                t,
                data['message'].toString(),
                (data['organisationName'] ??
                        widget.organisationName ??
                        'Organization')
                    .toString(),
              );
            } else if (data['message'] == 'Invoicing email details found') {
              return _buildEmailDetailsFound(t, data);
            } else {
              return _buildNoDataState(
                t,
                'No data found',
                (data['organisationName'] ??
                        widget.organisationName ??
                        'Organization')
                    .toString(),
              );
            }
          }
          return _buildNoDataState(
            t,
            'No data found',
            widget.organisationName ?? 'Organization',
          );
        },
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.lime,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(t.lime),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'LOADING DETAILS...',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    TerminalThemeContext t,
    String errorMessage,
    String organisationName,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.error,
        borderWidth: 1.5,
        stripeColor: t.error,
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.error.withValues(alpha: t.isLight ? 0.12 : 0.18),
                    border: Border.all(color: t.error, width: 1.5),
                  ),
                  child: Icon(Icons.error_outline, color: t.error, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TerminalStatusChip(
                        label: 'SMTP ERROR',
                        color: t.error,
                        filled: true,
                        fontSize: 9.5,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'CONFIGURATION FAULT',
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 14),
            Text(
              errorMessage,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w600,
                color: t.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            TerminalActionButton(
              label: 'ADD EMAIL DETAILS',
              icon: Icons.add_box_outlined,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: () => _openUpdateForm(organisationName),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataState(
    TerminalThemeContext t,
    String message,
    String organisationName,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        borderWidth: 1.5,
        stripeColor: t.orange,
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.orange, width: 1.5),
                  ),
                  child: Icon(Icons.mail_outline, color: t.orange, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TerminalStatusChip(
                        label: 'UNCONFIGURED',
                        color: t.orange,
                        showLed: true,
                        fontSize: 9.5,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'NO CONFIGURATION',
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 14),
            Text(
              message,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w600,
                color: t.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            TerminalActionButton(
              label: 'ADD EMAIL DETAILS',
              icon: Icons.add_box_outlined,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: () => _openUpdateForm(organisationName),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailDetailsFound(
    TerminalThemeContext t,
    Map<String, dynamic> data,
  ) {
    final details = (data['data'] is Map<String, dynamic>)
        ? data['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final businessName = (details['invoicingBusinessName'] ?? '')
        .toString()
        .trim();
    final mailboxEmail = (details['email'] ?? data['email'] ?? '')
        .toString()
        .trim();
    final password = (details['password'] ?? initialData['password'] ?? '')
        .toString();
    final hasEncrypted = (details['encryptedPassword'] ?? '')
        .toString()
        .trim()
        .isNotEmpty;
    final orgArg = businessName.isNotEmpty
        ? businessName
        : (widget.organisationName ?? 'Organization');

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top SMTP status banner matching Stitch2 aesthetic.
                // Intentionally does NOT duplicate mailboxEmail so callers &
                // tests see the configured mailbox once in the details ledger.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: t.primaryContainer,
                    border: Border.all(color: t.lime, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        color: t.onPrimaryContainer,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'SMTP VERIFIED',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.onPrimaryContainer,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Text(
                        'ACTIVE',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: t.onPrimaryContainer,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Sender identity & mailbox panel
                TerminalPanel(
                  color: t.panel,
                  borderColor: t.line,
                  borderWidth: 1,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '01 // MAILBOX CONFIGURATION',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ),
                            TerminalStatusChip(
                              label: hasEncrypted ? 'ENCRYPTED' : 'READY',
                              color: t.lime,
                              fontSize: 9,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(color: t.line, height: 1, thickness: 1),
                      _buildFieldRow(
                        t,
                        icon: Icons.business_outlined,
                        label: 'BUSINESS NAME',
                        value: businessName.isNotEmpty
                            ? businessName
                            : 'No name found',
                      ),
                      Divider(color: t.line, height: 1, thickness: 1),
                      _buildFieldRow(
                        t,
                        icon: Icons.alternate_email,
                        label: 'EMAIL ADDRESS',
                        value: mailboxEmail.isNotEmpty
                            ? mailboxEmail
                            : 'No email found',
                        monoValue: true,
                      ),
                      Divider(color: t.line, height: 1, thickness: 1),
                      _buildFieldRow(
                        t,
                        icon: Icons.lock_outline,
                        label: 'PASSWORD',
                        value: _maskPassword(password, hasEncrypted),
                        monoValue: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Operational readiness note
                TerminalPanel(
                  color: t.card,
                  borderColor: t.line,
                  borderWidth: 1,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.panel,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Icon(
                          Icons.verified_user_outlined,
                          color: t.lime,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DISPATCH STATUS',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w800,
                                color: t.muted,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Email settings ready for outbound NDIS invoice PDFs and payment reminders.',
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w500,
                                color: t.text,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        TerminalBottomActionBar(
          child: TerminalActionButton(
            label: 'UPDATE EMAIL DETAILS',
            icon: Icons.edit_outlined,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: () => _openUpdateForm(orgArg),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldRow(
    TerminalThemeContext t, {
    required IconData icon,
    required String label,
    required String value,
    bool monoValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(icon, color: t.lime, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: monoValue
                      ? t.mono(
                          size: 13,
                          weight: FontWeight.w700,
                          color: t.text,
                        )
                      : t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _maskPassword(String password, bool hasEncrypted) {
    if (password.trim().isEmpty && !hasEncrypted) {
      return 'Not available';
    }
    return '•' * 8;
  }
}
