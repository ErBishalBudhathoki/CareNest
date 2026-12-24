import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../../providers/onboarding_providers.dart';
import 'admin_onboarding_detail_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminOnboardingListView extends ConsumerStatefulWidget {
  const AdminOnboardingListView({super.key});

  @override
  ConsumerState<AdminOnboardingListView> createState() =>
      _AdminOnboardingListViewState();
}

class _AdminOnboardingListViewState
    extends ConsumerState<AdminOnboardingListView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () =>
          ref.read(adminOnboardingViewModelProvider.notifier).loadPendingList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(adminOnboardingViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.pendingOnboardings,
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
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(child: Text('Error: ${state.error}'))
          : state.pendingList.isEmpty
          ? Center(
              child: Text(AppLocalizations.of(context)!.noPendingOnboardings),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.pendingList.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) =>
                  _buildOnboardingCard(context, state.pendingList[index]),
            ),
    );
  }

  Widget _buildOnboardingCard(BuildContext context, dynamic item) {
    final colorScheme = Theme.of(context).colorScheme;
    final user = (item['user'] as Map?) ?? const {};
    final name = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim();
    final email = user['email']?.toString() ?? 'No Email';
    final status = item['status']?.toString() ?? 'Unknown';

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ref
                .read(adminOnboardingViewModelProvider.notifier)
                .selectUser(item);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminOnboardingDetailView(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TerminalTheme.primary,
                    border: Border.all(color: colorScheme.outline, width: 2),
                  ),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TerminalTheme.textTheme(context).titleMedium
                        ?.copyWith(
                          color: TerminalTheme.textDark,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name.isNotEmpty ? name : 'Unknown User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerminalTheme.textTheme(context).titleMedium
                            ?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 6),
                      _buildStatusBadge(context, status),
                    ],
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: colorScheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final key = status.toLowerCase();
    final Color fill;
    if (key == 'completed') {
      fill = TerminalTheme.secondary;
    } else if (key == 'rejected') {
      fill = TerminalTheme.error;
    } else if (key == 'submitted' || key == 'review_pending') {
      fill = TerminalTheme.info;
    } else {
      fill = TerminalTheme.warning;
    }
    final fg = BauhausDesign.readableOnColor(fill);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: TerminalTheme.textDark, width: 1.5),
      ),
      child: Text(
        status.toUpperCase(),
        style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
