import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/onboarding_providers.dart';
import '../../models/employee_document.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminOnboardingDetailView extends ConsumerWidget {
  const AdminOnboardingDetailView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(adminOnboardingViewModelProvider);
    final record = state.selectedRecord;
    final user = state.selectedUser;

    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (record == null) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.noRecordSelected),
        ),
      );
    }

    final name = '${user?['firstName'] ?? ''} ${user?['lastName'] ?? ''}'
        .trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Review: $name',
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(record.status, colorScheme),
            const SizedBox(height: 24),
            const Text(
              'Documents',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (state.selectedDocuments.isEmpty)
              Text(AppLocalizations.of(context)!.noDocumentsUploaded)
            else
              ...state.selectedDocuments.map(
                (doc) => _buildDocumentTile(context, ref, doc),
              ),

            const SizedBox(height: 32),
            if (record.status == 'submitted' ||
                record.status == 'review_pending')
              ElevatedButton(
                onPressed: () => _finalize(context, ref, record.userId),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: colorScheme.secondary,
                  foregroundColor: colorScheme.onSecondary,
                ),
                child: Text(
                  AppLocalizations.of(context)!.finalizeApproveOnboarding,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(String status, ColorScheme colorScheme) {
    Color color;
    switch (status) {
      case 'completed':
        color = colorScheme.secondary;
        break;
      case 'submitted':
        color = colorScheme.primary;
        break;
      case 'rejected':
        color = colorScheme.error;
        break;
      default:
        color = colorScheme.secondary;
    }

    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: color),
            const SizedBox(width: 16),
            Text(
              'Status: ${status.toUpperCase()}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentTile(
    BuildContext context,
    WidgetRef ref,
    EmployeeDocument doc,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.description),
        title: Text(doc.type.toUpperCase()),
        subtitle: Text(
          'Status: ${doc.status}\nNumber: ${doc.documentNumber ?? "N/A"}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                Icons.check_circle_outline,
                color: colorScheme.secondary,
              ),
              onPressed: () => _verifyDoc(context, ref, doc.id!, 'verified'),
              tooltip: 'Approve',
            ),
            IconButton(
              icon: Icon(Icons.cancel_outlined, color: colorScheme.error),
              onPressed: () => _verifyDoc(context, ref, doc.id!, 'rejected'),
              tooltip: 'Reject',
            ),
            // Could add view button to open URL
          ],
        ),
        onTap: () {
          // Open document URL
        },
      ),
    );
  }

  void _verifyDoc(
    BuildContext context,
    WidgetRef ref,
    String docId,
    String status,
  ) async {
    await ref
        .read(adminOnboardingViewModelProvider.notifier)
        .verifyDocument(docId, status);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Document $status')));
    }
  }

  void _finalize(BuildContext context, WidgetRef ref, String userId) async {
    await ref
        .read(adminOnboardingViewModelProvider.notifier)
        .finalizeOnboarding(userId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.onboardingFinalized),
        ),
      );
      Navigator.of(context).pop();
    }
  }
}
