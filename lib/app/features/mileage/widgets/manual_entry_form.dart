import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import '../../../shared/constants/bauhaus_design.dart';
import '../viewmodels/mileage_view_model.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class ManualEntryForm extends StatelessWidget {
  final MileageViewState state;
  final MileageViewModel notifier;

  const ManualEntryForm({
    super.key,
    required this.state,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manual Entry',
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),
          BauhausTextField(
            label: 'Start Location',
            controller: notifier.startLocationController,
          ),
          const SizedBox(height: BauhausDesign.space4),
          BauhausTextField(
            label: 'End Location',
            controller: notifier.endLocationController,
          ),
          const SizedBox(height: BauhausDesign.space4),
          BauhausTextField(
            label: 'Distance (km)',
            controller: notifier.distanceController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: BauhausDesign.space6),
          _buildClientToggle(context),
          if (state.isWithClient) ...[
            const SizedBox(height: BauhausDesign.space4),
            _buildClientDropdown(context),
          ],
          const SizedBox(height: BauhausDesign.space6),
          SizedBox(
            width: double.infinity,
            child: BauhausActionButton(
              text: 'Log Trip',
              onPressed: () => notifier.saveManualTrip(),
              isFullWidth: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientToggle(BuildContext context) {
    return Row(
      children: [
        Text(
          'With Client?',
          style: TerminalTheme.textTheme(
            context,
          ).bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const Spacer(),
        BauhausSwitch(
          value: state.isWithClient,
          onChanged: (val) => notifier.toggleWithClient(val),
          variant: BauhausSwitchVariant.primary,
        ),
      ],
    );
  }

  Widget _buildClientDropdown(BuildContext context) {
    final clients = state.assignableClients;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (clients.isEmpty)
          Text(
            'No assigned clients found for this account.',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          DropdownButtonFormField<String>(
            initialValue: state.selectedClientId,
            decoration: BauhausDesign.inputDecoration(context, 'Select Client')
                .copyWith(
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                ),
            dropdownColor: Theme.of(context).colorScheme.surface,
            items: clients.map((client) {
              return DropdownMenuItem<String>(
                value: client['id'],
                child: Text(
                  client['name'] ?? client['id'] ?? 'Unknown Client',
                  style: TerminalTheme.textTheme(context).bodyMedium,
                ),
              );
            }).toList(),
            onChanged: notifier.selectClient,
          ),
      ],
    );
  }
}
