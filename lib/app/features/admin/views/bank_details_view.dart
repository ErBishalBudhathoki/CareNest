import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/widgets/flushbar_widget.dart';
import '../models/bank_details_state.dart';
import '../viewmodels/bank_details_viewmodel.dart';

class _BankDetailsViewBody extends ConsumerStatefulWidget {
  final BankDetailsScope scope;

  const _BankDetailsViewBody({this.scope = BankDetailsScope.personal});

  @override
  ConsumerState<_BankDetailsViewBody> createState() => _BankDetailsViewState();
}

class _BankDetailsViewState extends ConsumerState<_BankDetailsViewBody> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  late final TextEditingController bankNameController;
  late final TextEditingController accountNameController;
  late final TextEditingController bsbController;
  late final TextEditingController accountNumberController;

  @override
  void initState() {
    super.initState();
    final initialState = ref.read(bankDetailsViewModelProvider(widget.scope));
    bankNameController = TextEditingController(text: initialState.bankName);
    accountNameController = TextEditingController(
      text: initialState.accountName,
    );
    bsbController = TextEditingController(text: initialState.bsb);
    accountNumberController = TextEditingController(
      text: initialState.accountNumber,
    );
  }

  @override
  void dispose() {
    bankNameController.dispose();
    accountNameController.dispose();
    bsbController.dispose();
    accountNumberController.dispose();
    super.dispose();
  }

  bool get _isOrganizationScope =>
      widget.scope == BankDetailsScope.organization;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bankDetailsViewModelProvider(widget.scope));

    ref.listen<BankDetailsState>(bankDetailsViewModelProvider(widget.scope), (
      previous,
      next,
    ) {
      if (previous == null || (previous.isLoading && !next.isLoading)) {
        if (bankNameController.text.isEmpty && next.bankName.isNotEmpty) {
          bankNameController.text = next.bankName;
        }
        if (accountNameController.text.isEmpty && next.accountName.isNotEmpty) {
          accountNameController.text = next.accountName;
        }
        if (bsbController.text.isEmpty && next.bsb.isNotEmpty) {
          bsbController.text = next.bsb;
        }
        if (accountNumberController.text.isEmpty &&
            next.accountNumber.isNotEmpty) {
          accountNumberController.text = next.accountNumber;
        }
      }
    });

    final detailsListenable = Listenable.merge([
      bankNameController,
      accountNameController,
      bsbController,
      accountNumberController,
    ]);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'BANK DETAILS',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              heightFactor: 1,
              child: Text(
                _isOrganizationScope ? 'ORG // PAY' : 'NDIS // PAY',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTelemetryStrip(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 980;
                final horizontalPadding = constraints.maxWidth >= 1280
                    ? 28.0
                    : 14.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    24,
                  ),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: _buildFormPanel(state)),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 5,
                              child: AnimatedBuilder(
                                animation: detailsListenable,
                                builder: (context, _) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildSummaryPanel(),
                                    const SizedBox(height: 12),
                                    _buildNoticePanel(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildFormPanel(state),
                            const SizedBox(height: 12),
                            AnimatedBuilder(
                              animation: detailsListenable,
                              builder: (context, _) => _buildSummaryPanel(),
                            ),
                            const SizedBox(height: 12),
                            _buildNoticePanel(),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'SAVE BANK DETAILS',
          icon: Icons.save_outlined,
          isLoading: state.isLoading,
          onPressed: state.isLoading
              ? null
              : () => _showSaveConfirmation(context),
        ),
      ),
    );
  }

  Widget _buildTelemetryStrip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 15, color: t.onPrimaryContainer),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '256-BIT ENCRYPTED',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.onPrimaryContainer,
                letterSpacing: 0.9,
              ),
            ),
          ),
          Text(
            'TLS 1.3',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: t.onPrimaryContainer.withValues(alpha: 0.8),
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormPanel(BankDetailsState state) {
    final errorMessage = state.errorMessage?.trim();

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isOrganizationScope
                      ? '01 // ORG PAYOUT ACCOUNT'
                      : '01 // PAYOUT ACCOUNT',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                'AUD',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 14),
          _buildLabeledField(
            label: 'BANK NAME',
            controller: bankNameController,
            hintText: 'e.g., Commonwealth Bank',
            prefixIcon: Icon(
              Icons.account_balance_outlined,
              size: 18,
              color: t.muted,
            ),
          ),
          const SizedBox(height: 14),
          _buildLabeledField(
            label: 'ACCOUNT NAME',
            controller: accountNameController,
            hintText: 'Full name as shown on account',
            prefixIcon: Icon(Icons.person_outline, size: 18, color: t.muted),
          ),
          const SizedBox(height: 14),
          _buildLabeledField(
            label: 'BSB',
            controller: bsbController,
            hintText: '000-000',
            keyboardType: TextInputType.number,
            prefixIcon: Icon(Icons.tag, size: 18, color: t.muted),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
              _BSBFormatter(),
            ],
          ),
          const SizedBox(height: 14),
          _buildLabeledField(
            label: 'ACCOUNT NUMBER',
            controller: accountNumberController,
            hintText: '6–10 digits',
            keyboardType: TextInputType.number,
            prefixIcon: Icon(Icons.numbers, size: 18, color: t.muted),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
          if (errorMessage != null && errorMessage.isNotEmpty) ...[
            const SizedBox(height: 14),
            TerminalNoticeBanner(
              label: 'ERROR',
              message: errorMessage,
              isError: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLabeledField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    Widget? prefixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 6),
        BauhausTextField(
          controller: controller,
          hintText: hintText,
          prefixIcon: prefixIcon,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
        ),
      ],
    );
  }

  Widget _buildSummaryPanel() {
    final bankName = bankNameController.text.trim();
    final accountName = accountNameController.text.trim();
    final bsb = bsbController.text.trim();
    final accountNumber = accountNumberController.text.trim();

    final hasBankName = bankName.isNotEmpty;
    final hasAccountName = accountName.isNotEmpty;
    final hasBsb = RegExp(r'^\d{3}-\d{3}$').hasMatch(bsb);
    final hasAccountNumber = RegExp(r'^\d{6,10}$').hasMatch(accountNumber);
    final completed = [
      hasBankName,
      hasAccountName,
      hasBsb,
      hasAccountNumber,
    ].where((v) => v).length;
    final allReady = completed == 4;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      stripeColor: allReady ? t.lime : t.orange,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isOrganizationScope
                      ? '02 // LIVE ORG SUMMARY'
                      : '02 // LIVE SUMMARY',
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: '$completed/4',
                color: allReady ? t.lime : t.orange,
                filled: true,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSummaryRow(
            'BANK',
            hasBankName ? bankName : 'NOT SET',
            hasBankName,
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSummaryRow(
            'ACCOUNT NAME',
            hasAccountName ? accountName : 'NOT SET',
            hasAccountName,
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSummaryRow('BSB', hasBsb ? bsb : 'XXX-XXX REQ', hasBsb),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildSummaryRow(
            'ACCOUNT',
            hasAccountNumber
                ? _maskAccountNumber(accountNumber)
                : '6–10 DIGITS REQ',
            hasAccountNumber,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, bool valid) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(width: 6, height: 6, color: valid ? t.lime : t.line),
          const SizedBox(width: 8),
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: valid ? t.text : t.muted,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticePanel() {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: t.lime),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isOrganizationScope
                  ? 'This organization account appears on invoices and payout exports. BSB requires 6 digits (auto-formatted XXX-XXX) and account number requires 6–10 digits. Only masked details are shown in this UI.'
                  : 'Used for payroll and reimbursement payouts. BSB requires 6 digits (auto-formatted XXX-XXX) and account number requires 6–10 digits. Credentials are encrypted before transmission and masked in this UI.',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSaveConfirmation(BuildContext context) {
    final maskedAcc = _maskAccountNumber(accountNumberController.text);
    final bankName = bankNameController.text.trim();
    final bsb = bsbController.text.trim();

    final displayBank = bankName.isNotEmpty ? bankName : 'Bank details';
    final displayBsb = bsb.isNotEmpty ? bsb : '—';

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.primary,
          icon: Icons.account_balance_outlined,
          title: const Text('CONFIRM SAVE'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayBank.toUpperCase(),
                style: t.display(
                  size: 15,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 10),
              _dialogKvRow('BSB', displayBsb),
              const SizedBox(height: 6),
              _dialogKvRow('ACCOUNT', maskedAcc),
              const SizedBox(height: 12),
              Text(
                'Proceed to save these payout details?',
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            ],
          ),
          actions: [
            TerminalActionButton(
              label: 'CANCEL',
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TerminalActionButton(
              label: 'SAVE',
              expand: false,
              height: 40,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _handleSaveWithAlerts(context);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _dialogKvRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
          ),
          const Spacer(),
          Text(
            value,
            style: t
                .mono(size: 12, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSaveWithAlerts(BuildContext context) async {
    await ref
        .read(bankDetailsViewModelProvider(widget.scope).notifier)
        .saveBankDetails(
          bankName: bankNameController.text,
          accountName: accountNameController.text,
          bsb: bsbController.text,
          accountNumber: accountNumberController.text,
        );

    if (!context.mounted) return;
    final currentState = ref.read(bankDetailsViewModelProvider(widget.scope));
    final flush = FlushBarWidget();

    if (currentState.errorMessage != null) {
      flush.flushBar(
        context: context,
        title: 'Save failed',
        message:
            '${currentState.errorMessage}\nYour changes are saved locally.',
        backgroundColor: t.error,
      );
    } else {
      final maskedAcc = _maskAccountNumber(currentState.accountNumber);
      final bankName = currentState.bankName.trim();
      final bsb = currentState.bsb.trim();

      final displayBank = bankName.isNotEmpty ? bankName : 'Bank details';
      final displayBsb = bsb.isNotEmpty ? bsb : '—';

      flush.flushBar(
        context: context,
        title: widget.scope == BankDetailsScope.organization
            ? 'Organization bank details saved'
            : 'Bank details saved',
        message: '$displayBank • Account $maskedAcc • BSB $displayBsb',
        backgroundColor: t.lime,
      );
    }
  }

  String _maskAccountNumber(String val) {
    final clean = val.trim();
    if (clean.length < 4) return '****';
    final end = clean.substring(clean.length - 4);
    final mask = '*' * (clean.length - 4);
    return '$mask$end';
  }
}

class _BSBFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll('-', '');
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i == 3) buffer.write('-');
      buffer.write(text[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [BankDetailsView] so the screen and anything it opens (dialogs, sheets)
/// render in the terminal palette.
class BankDetailsView extends StatelessWidget {
  final BankDetailsScope scope;

  const BankDetailsView({super.key, this.scope = BankDetailsScope.personal});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _BankDetailsViewBody(scope: scope),
    );
  }
}
