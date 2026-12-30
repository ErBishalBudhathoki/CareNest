import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter/material.dart';

class WorkerActionGrid extends StatelessWidget {
  const WorkerActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.35,
      children: [
        _buildActionCard(
          t: t,
          index: '01',
          icon: Icons.receipt_long,
          label: 'EXPENSES',
          subtitle: 'SUBMIT CLAIM',
          accent: t.cobalt,
          onTap: () {
            // Navigate to Expenses
            // Navigator.pushNamed(context, Routes.EXPENSES);
          },
        ),
        _buildActionCard(
          t: t,
          index: '02',
          icon: Icons.calendar_today,
          label: 'LEAVE',
          subtitle: 'REQUEST OFF',
          accent: t.error,
          onTap: () {
            // Navigate to Leave
          },
        ),
        _buildActionCard(
          t: t,
          index: '03',
          icon: Icons.history,
          label: 'TIMESHEETS',
          subtitle: 'LOG HOURS',
          accent: t.orange,
          onTap: () {
            // Navigate to Timesheets
          },
        ),
        _buildActionCard(
          t: t,
          index: '04',
          icon: Icons.person,
          label: 'PROFILE',
          subtitle: 'ACCOUNT INFO',
          accent: t.lime,
          onTap: () {
            // Navigate to Profile
          },
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required TerminalThemeContext t,
    required String index,
    required IconData icon,
    required String label,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 3, width: double.infinity, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: t.isLight ? 0.14 : 0.16,
                              ),
                              border: Border.all(color: accent, width: 1.2),
                            ),
                            child: Icon(icon, color: accent, size: 18),
                          ),
                          Text(
                            index,
                            style: t
                                .mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.6,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w600,
                              color: t.muted,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
