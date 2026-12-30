import 'package:carenest/app/features/admin/models/mileage_settings_state.dart';
import 'package:carenest/app/features/admin/viewmodels/mileage_settings_view_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MileageSettingsView extends ConsumerStatefulWidget {
  const MileageSettingsView({super.key});

  @override
  ConsumerState<MileageSettingsView> createState() =>
      _MileageSettingsViewState();
}

class _MileageSettingsViewState extends ConsumerState<MileageSettingsView> {
  static const double _atoReferenceRate = 0.88;

  TerminalThemeContext get t => TerminalTheme.forContext(context);

  late final TextEditingController _rateController;
  bool _isDirty = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final rate = ref.read(mileageSettingsViewModelProvider).reimbursementRate;
    _rateController = TextEditingController(text: rate.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
  }

  void _applyAtoReference() {
    setState(() {
      _rateController.text = _atoReferenceRate.toStringAsFixed(2);
      _isDirty = true;
      _validationError = null;
    });
  }

  Future<void> _handleSave() async {
    final parsed = double.tryParse(_rateController.text.trim());
    if (parsed == null || parsed <= 0 || parsed > 20) {
      setState(() {
        _validationError =
            'Enter a valid rate between \$0.01 and \$20.00 / km.';
      });
      return;
    }

    setState(() => _validationError = null);
    final prevError = ref.read(mileageSettingsViewModelProvider).error;
    await ref
        .read(mileageSettingsViewModelProvider.notifier)
        .updateRate(parsed);
    if (!mounted) return;
    final nextError = ref.read(mileageSettingsViewModelProvider).error;
    if (nextError == null || nextError == prevError) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(mileageSettingsViewModelProvider);

    ref.listen<MileageSettingsState>(mileageSettingsViewModelProvider, (
      previous,
      next,
    ) {
      if (!_isDirty &&
          previous != null &&
          previous.reimbursementRate != next.reimbursementRate) {
        _rateController.text = next.reimbursementRate.toStringAsFixed(2);
      }
    });

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'MILEAGE SETTINGS',
        actions: [
          IconButton(
            onPressed: _applyAtoReference,
            icon: Icon(Icons.restart_alt, color: t.onPrimary, size: 20),
            tooltip: 'Reset to \$0.88 ATO ref',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          _buildEngineStrip(),
          const SizedBox(height: 12),
          _buildRatePanel(viewModel),
          const SizedBox(height: 12),
          _buildScopePanel(),
          if (_validationError != null) ...[
            const SizedBox(height: 12),
            TerminalNoticeBanner(
              label: 'INVALID',
              message: _validationError!,
              isError: true,
            ),
          ],
          if (viewModel.error != null && viewModel.error!.isNotEmpty) ...[
            const SizedBox(height: 12),
            TerminalNoticeBanner(
              label: 'ERROR',
              message: viewModel.error!,
              isError: true,
            ),
          ],
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'SAVE SETTINGS',
          icon: Icons.save_outlined,
          isLoading: viewModel.isLoading,
          onPressed: viewModel.isLoading ? null : _handleSave,
        ),
      ),
    );
  }

  Widget _buildEngineStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border.all(color: t.lime, width: 1),
      ),
      child: Row(
        children: [
          Container(width: 8, height: 8, color: t.onPrimaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'NDIS_MILEAGE_ENGINE // ACTIVE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.onPrimaryContainer,
                letterSpacing: 0.7,
              ),
            ),
          ),
          Text(
            'ORG RATE',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.onPrimaryContainer.withValues(alpha: 0.8),
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatePanel(MileageSettingsState viewModel) {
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
                  '01 // RATE PER KM',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: 'AUD / KM',
                color: t.cobalt,
                filled: true,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Text(
            'REIMBURSEMENT RATE (\$ AUD / KM)',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          BauhausTextField(
            controller: _rateController,
            hintText: '0.88',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 12, right: 6),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '\$',
                  style: t.mono(
                    size: 18,
                    weight: FontWeight.w800,
                    color: t.lime,
                  ),
                ),
              ),
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 12, left: 6),
              child: Center(
                widthFactor: 1,
                child: Text(
                  'PER KM',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
            onChanged: (_) {
              if (!_isDirty || _validationError != null) {
                setState(() {
                  _isDirty = true;
                  _validationError = null;
                });
              }
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'CURRENT SAVED • \$${viewModel.reimbursementRate.toStringAsFixed(2)} / KM',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.lime,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _applyAtoReference,
                child: Container(
                  padding: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: t.muted, width: 1),
                    ),
                  ),
                  child: Text(
                    'RESET \$0.88',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScopePanel() {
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
                  '02 // REIMBURSEMENT SCOPE',
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                'POLICY',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          _scopeRow(
            'BETWEEN CLIENTS',
            'Reimbursable inter-visit travel',
            'REIMBURSABLE',
            t.lime,
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _scopeRow(
            'WITH CLIENT',
            'Participant transport during support',
            'REIMBURSABLE',
            t.lime,
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _scopeRow(
            'COMMUTE',
            'Personal travel to/from home',
            'EXCLUDED',
            t.muted,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 15, color: t.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'This organisation-wide rate applies to all reimbursable trips (Between Clients & With Client).',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _scopeRow(
    String title,
    String subtitle,
    String badge,
    Color badgeColor,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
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
          const SizedBox(width: 8),
          TerminalStatusChip(label: badge, color: badgeColor, fontSize: 9),
        ],
      ),
    );
  }
}
