import 'package:flutter/material.dart';
import 'package:carenest/app/features/admin/utils/email_settings_navigation.dart';
import 'package:carenest/app/features/leave/views/leave_tracker_view.dart';
import 'package:carenest/app/features/requests/views/shift_exchange_view.dart';
import 'package:carenest/app/features/admin/viewmodels/bank_details_viewmodel.dart';
import 'package:carenest/app/features/admin/views/admin_feedback_feed_view.dart';
import 'package:carenest/app/features/admin/views/bank_details_view.dart';
import 'package:carenest/app/features/admin/views/mileage/admin_mileage_dashboard.dart';
import 'package:carenest/app/features/admin/views/payment_settings_view.dart';
import 'package:carenest/app/features/admin/views/payroll/payroll_adjustments_view.dart';
import 'package:carenest/app/features/analytics/views/analytics_dashboard_view.dart';
import 'package:carenest/app/features/analytics/views/enhanced_predictive_insights_view.dart';
import 'package:carenest/app/features/communication/views/communication_hub_dashboard.dart';
import 'package:carenest/app/features/compliance/views/compliance_automation_dashboard.dart';
import 'package:carenest/app/features/earnings/views/earnings_dashboard_view.dart';
import 'package:carenest/app/features/employee_tracking/views/employee_tracking_view.dart';
import 'package:carenest/app/features/expenses/views/expense_management_view.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/expenses/views/smart_expense_dashboard.dart';
import 'package:carenest/app/features/holiday/views/holiday_list_view.dart';
import 'package:carenest/app/features/invoice/views/invoice_ai_consent_view.dart';
import 'package:carenest/app/features/invoice/views/invoice_ai_dashboard.dart';
import 'package:carenest/app/features/invoice/views/client_invoice_run_view.dart';
import 'package:carenest/app/features/payroll/views/payslips_view.dart';
import 'package:carenest/app/features/settings/views/admin_superannuation_view.dart';
import 'package:carenest/app/features/availability/views/employee_availability_view.dart';
import 'package:carenest/app/features/client/views/client_service_patterns_view.dart';
import 'package:carenest/app/features/onboarding/views/admin/admin_onboarding_list_view.dart';
import 'package:carenest/app/features/organization/views/organization_details_view.dart';
import 'package:carenest/app/features/payroll/views/advanced_payroll_dashboard.dart';
import 'package:carenest/app/features/price_consent/views/price_change_consents_view.dart';
import 'package:carenest/app/features/pricing/views/client_pricing_review_view.dart';
import 'package:carenest/app/features/pricing/views/employee_pay_rate_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_management_view.dart';
import 'package:carenest/app/features/schedule/views/schedule_dashboard_screen.dart';
import 'package:carenest/app/features/scheduling/views/auto_schedule_dashboard.dart';
import 'package:carenest/app/features/security/views/api_usage_dashboard_view.dart';
import 'package:carenest/app/features/timesheet/views/admin_payroll_export_view.dart';
import 'package:carenest/app/features/training_compliance/views/admin_certification_audit_view.dart';
import 'package:carenest/app/features/training_compliance/views/admin_certification_requirements_view.dart';
import 'package:carenest/app/features/training_compliance/views/admin_compliance_management_view.dart';
import 'package:carenest/app/features/training_compliance/views/admin_training_management_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Identity passed from the admin shell into every Command Desk destination.
class CommandDeskLaunchContext {
  final String email;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;

  const CommandDeskLaunchContext({
    required this.email,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
  });
}

enum CommandDeskDomain {
  invoicingClaims(
    'Invoicing & Claims',
    Icons.receipt_long_rounded,
    TerminalTheme.primary,
  ),
  careClients(
    'Care & Clients',
    Icons.diversity_1_rounded,
    TerminalTheme.secondary,
  ),
  rosteringShifts(
    'Rostering & Shifts',
    Icons.calendar_month_rounded,
    TerminalTheme.info,
  ),
  peoplePayroll('People & Payroll', Icons.groups_rounded, TerminalTheme.accent),
  expenses('Expenses', Icons.receipt_outlined, TerminalTheme.secondaryDeep),
  intelligenceAnalytics(
    'Intelligence & Analytics',
    Icons.insights_rounded,
    TerminalTheme.textDark,
  ),
  organisationSetup(
    'Organisation & Setup',
    Icons.settings_rounded,
    TerminalTheme.neutral,
  );

  final String title;
  final IconData icon;

  /// Bauhaus role colour from DESIGN.md (hazard yellow, industrial teal,
  /// action blue, warning crimson, deep teal/gold, ink). Fills the domain's
  /// chips, section headers and Command Desk cards.
  final Color color;

  const CommandDeskDomain(this.title, this.icon, this.color);
}

/// Where an item goes. Exactly one of [routeName], [screen] or [open] is set.
class CommandDeskDestination {
  final String? routeName;
  final Map<String, dynamic> Function(CommandDeskLaunchContext)? args;
  final Widget Function(CommandDeskLaunchContext)? screen;
  final Future<void> Function(BuildContext, CommandDeskLaunchContext)? open;

  const CommandDeskDestination.route(this.routeName, {this.args})
    : screen = null,
      open = null;

  const CommandDeskDestination.screen(this.screen)
    : routeName = null,
      args = null,
      open = null;

  const CommandDeskDestination.custom(this.open)
    : routeName = null,
      args = null,
      screen = null;
}

class CommandDeskItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final CommandDeskDomain domain;

  /// Visible but locked for organisations without NDIA registration.
  final bool requiresNdisRegistration;

  /// Blocked with the "complete email setup" sheet until invoicing email is set.
  final bool requiresInvoicingEmail;
  final bool devOnly;
  final CommandDeskDestination destination;

  /// Extra search terms that don't appear in title/subtitle.
  final List<String> keywords;

  const CommandDeskItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.domain,
    required this.destination,
    this.requiresNdisRegistration = false,
    this.requiresInvoicingEmail = false,
    this.devOnly = false,
    this.keywords = const [],
  });
}

/// The single source of truth for what the admin Command Desk offers.
///
/// Ordering within a domain is display order.
List<CommandDeskItem> buildCommandDeskItems({bool includeDev = false}) {
  final items = <CommandDeskItem>[
    // ── Invoicing & Claims ──────────────────────────────────────────────
    CommandDeskItem(
      id: 'generate-invoices',
      title: 'Generate Invoices',
      subtitle: 'Select employees and generate their invoices',
      icon: Icons.add_circle_outline_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresInvoicingEmail: true,
      keywords: const ['invoice', 'billing', 'ndis'],
      destination: const CommandDeskDestination.route(
        Routes.employeeSelection,
        args: _invoiceArgs,
      ),
    ),
    CommandDeskItem(
      id: 'employee-invoice',
      title: 'Employee Invoice',
      subtitle: 'Individual employee invoicing',
      icon: Icons.person_outline_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresInvoicingEmail: true,
      keywords: const ['invoice', 'billing'],
      destination: const CommandDeskDestination.route(
        Routes.employeeInvoice,
        args: _invoiceArgs,
      ),
    ),
    CommandDeskItem(
      id: 'auto-invoices',
      title: 'Auto Invoices',
      subtitle: 'Automatic invoice generation',
      icon: Icons.auto_awesome_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresInvoicingEmail: true,
      keywords: const ['invoice', 'automatic'],
      destination: const CommandDeskDestination.route(
        Routes.automaticInvoiceGeneration,
        args: _autoInvoiceArgs,
      ),
    ),
    CommandDeskItem(
      id: 'enhanced-invoice',
      title: 'Enhanced Invoice',
      subtitle: 'Advanced invoicing features',
      icon: Icons.dashboard_customize_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresInvoicingEmail: true,
      keywords: const ['invoice'],
      destination: const CommandDeskDestination.route(
        Routes.enhancedInvoiceGeneration,
        args: _enhancedInvoiceArgs,
      ),
    ),
    CommandDeskItem(
      id: 'invoice-list',
      title: 'Invoice List',
      subtitle: 'View all generated invoices',
      icon: Icons.list_alt_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      keywords: const ['invoices', 'billing'],
      destination: const CommandDeskDestination.route(
        Routes.invoiceList,
        args: _invoiceListArgs,
      ),
    ),
    CommandDeskItem(
      id: 'client-invoice-run',
      title: 'Client Invoice Run',
      subtitle: 'Time-band NDIS & SIL invoices for a billing period',
      icon: Icons.auto_graph_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresInvoicingEmail: true,
      keywords: const [
        'period',
        'billing',
        'sil',
        'time band',
        'public holiday',
      ],
      destination: CommandDeskDestination.screen(
        (ctx) => ClientInvoiceRunView(organizationId: ctx.organizationId ?? ''),
      ),
    ),
    CommandDeskItem(
      id: 'smart-invoicing',
      title: 'Smart Invoicing',
      subtitle: 'AI error detection & payment predictions',
      icon: Icons.receipt_long_outlined,
      domain: CommandDeskDomain.invoicingClaims,
      keywords: const ['invoice', 'ai'],
      destination: const CommandDeskDestination.custom(_openSmartInvoicing),
    ),
    CommandDeskItem(
      id: 'ndis-claiming',
      title: 'NDIS Claiming',
      subtitle: 'Create and submit NDIS claim batches',
      icon: Icons.playlist_add_check_circle_outlined,
      domain: CommandDeskDomain.invoicingClaims,
      requiresNdisRegistration: true,
      keywords: const ['claim', 'ndia', 'ndis', 'batch'],
      destination: const CommandDeskDestination.route(Routes.claimDashboard),
    ),
    CommandDeskItem(
      id: 'price-change-consents',
      title: 'Price Change Consents',
      subtitle: 'Participant agreements to price changes',
      icon: Icons.rule_rounded,
      domain: CommandDeskDomain.invoicingClaims,
      requiresNdisRegistration: true,
      keywords: const ['ndis', 'price', 'consent'],
      destination: CommandDeskDestination.screen(
        (_) => const PriceChangeConsentsView(),
      ),
    ),

    // ── Care & Clients ──────────────────────────────────────────────────
    CommandDeskItem(
      id: 'client-list',
      title: 'Client List',
      subtitle: 'Manage clients, activation status, and setup emails',
      icon: Icons.groups_rounded,
      domain: CommandDeskDomain.careClients,
      keywords: const ['participants', 'clients'],
      destination: const CommandDeskDestination.route(Routes.clientList),
    ),
    CommandDeskItem(
      id: 'add-client',
      title: 'Add Client',
      subtitle: 'Register a new participant',
      icon: Icons.person_add_alt_1_rounded,
      domain: CommandDeskDomain.careClients,
      keywords: const ['participant', 'new client'],
      destination: const CommandDeskDestination.route(Routes.addClientDetails),
    ),
    CommandDeskItem(
      id: 'sil-management',
      title: 'SIL Management',
      subtitle: 'Supported Independent Living properties and rosters',
      icon: Icons.home_work_outlined,
      domain: CommandDeskDomain.careClients,
      requiresNdisRegistration: true,
      keywords: const [
        'sil',
        'ndis',
        'housing',
        'supported independent living',
      ],
      destination: const CommandDeskDestination.route(Routes.silDashboard),
    ),
    CommandDeskItem(
      id: 'client-feedback',
      title: 'Client Feedback',
      subtitle: 'View service ratings and comments',
      icon: Icons.rate_review_outlined,
      domain: CommandDeskDomain.careClients,
      keywords: const ['ratings', 'reviews'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminFeedbackFeedView(),
      ),
    ),
    CommandDeskItem(
      id: 'service-expectations',
      title: 'Service Expectations',
      subtitle: 'Recurring services clients expect to be scheduled',
      icon: Icons.event_repeat_rounded,
      domain: CommandDeskDomain.careClients,
      keywords: const ['schedule', 'pattern', 'roster', 'agreement'],
      destination: CommandDeskDestination.screen(
        (ctx) => ServiceExpectationsPickerView(
          organizationId: ctx.organizationId ?? '',
        ),
      ),
    ),
    CommandDeskItem(
      id: 'realtime-portal',
      title: 'Real-Time Portal',
      subtitle: 'Live insights & service confirmations',
      icon: Icons.real_estate_agent_outlined,
      domain: CommandDeskDomain.careClients,
      keywords: const ['live', 'service confirmation', 'family'],
      destination: const CommandDeskDestination.route(Routes.realtimePortal),
    ),
    CommandDeskItem(
      id: 'client-pricing-review',
      title: 'Client Pricing Review',
      subtitle: 'Review client-specific rates and agreements',
      icon: Icons.rate_review_outlined,
      domain: CommandDeskDomain.careClients,
      keywords: const ['rates', 'pricing'],
      destination: CommandDeskDestination.screen(
        (ctx) => ClientPricingReviewView(
          organizationId: ctx.organizationId ?? '',
          userEmail: ctx.email,
        ),
      ),
    ),

    // ── Rostering & Shifts ──────────────────────────────────────────────
    CommandDeskItem(
      id: 'schedule',
      title: 'Schedule',
      subtitle: 'Manage shifts and assignments',
      icon: Icons.calendar_month_rounded,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['roster', 'shifts'],
      destination: CommandDeskDestination.screen(
        (ctx) => ScheduleDashboardScreen(
          organizationId: ctx.organizationId ?? '',
          userEmail: ctx.email,
          isAdmin: true,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'smart-scheduling',
      title: 'Smart Scheduling',
      subtitle: 'Auto-schedule from client expectations & availability',
      icon: Icons.calendar_today_outlined,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['roster', 'auto', 'shifts', 'availability'],
      destination: CommandDeskDestination.screen(
        (ctx) => AutoScheduleDashboard(organizationId: ctx.organizationId),
      ),
    ),
    CommandDeskItem(
      id: 'view-assignments',
      title: 'View Assignments',
      subtitle: 'All client–employee assignments',
      icon: Icons.work_outline_rounded,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['shifts', 'roster'],
      destination: const CommandDeskDestination.route(
        Routes.assignmentList,
        args: _assignmentListArgs,
      ),
    ),
    CommandDeskItem(
      id: 'assign-clients',
      title: 'Assign Clients',
      subtitle: 'Assign employees to clients',
      icon: Icons.assignment_ind_rounded,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['shifts', 'roster'],
      destination: const CommandDeskDestination.route(Routes.assignC2E),
    ),
    CommandDeskItem(
      id: 'holidays',
      title: 'Holidays',
      subtitle: 'Public holidays used in scheduling and payroll',
      icon: Icons.celebration_rounded,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['public holidays'],
      destination: CommandDeskDestination.screen(
        (_) => const HolidayListView(holidays: []),
      ),
    ),
    CommandDeskItem(
      id: 'employee-tracking',
      title: 'Employee Tracking',
      subtitle: 'Live locations and visit check-ins',
      icon: Icons.location_on_outlined,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['gps', 'location'],
      destination: CommandDeskDestination.screen(
        (_) => const EmployeeTrackingView(),
      ),
    ),

    // ── People & Payroll ────────────────────────────────────────────────
    CommandDeskItem(
      id: 'staff-onboarding',
      title: 'Staff Onboarding',
      subtitle: 'Review pending employee onboardings',
      icon: Icons.person_add_alt_1_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['employees', 'new staff'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminOnboardingListView(),
      ),
    ),
    CommandDeskItem(
      id: 'certification-audit',
      title: 'Certification Audit',
      subtitle: 'Audit employee certifications',
      icon: Icons.verified_user,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['training', 'compliance', 'certificates'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminCertificationAuditView(),
      ),
    ),
    CommandDeskItem(
      id: 'certification-requirements',
      title: 'Certification Requirements',
      subtitle: 'Manage required employee certifications',
      icon: Icons.rule_folder_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['training', 'compliance', 'certificates'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminCertificationRequirementsView(),
      ),
    ),
    CommandDeskItem(
      id: 'training-management',
      title: 'Training Management',
      subtitle: 'Assign and track employee training',
      icon: Icons.model_training_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['compliance', 'modules'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminTrainingManagementView(),
      ),
    ),
    CommandDeskItem(
      id: 'compliance-management',
      title: 'Compliance Checklists',
      subtitle: 'Manage compliance checklists',
      icon: Icons.checklist_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['training', 'audit'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminComplianceManagementView(),
      ),
    ),
    CommandDeskItem(
      id: 'compliance-automation',
      title: 'Compliance Automation',
      subtitle: 'Automated scanning and alerts',
      icon: Icons.verified_user_outlined,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['audit', 'alerts'],
      destination: CommandDeskDestination.screen(
        (ctx) =>
            ComplianceAutomationDashboard(organizationId: ctx.organizationId),
      ),
    ),
    CommandDeskItem(
      id: 'requests-dashboard',
      title: 'Requests & Approvals',
      subtitle: 'Employee leave, shift and availability requests',
      icon: Icons.assignment_ind_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['leave', 'approvals'],
      destination: const CommandDeskDestination.route(Routes.adminRequests),
    ),
    CommandDeskItem(
      id: 'leave-tracker',
      title: 'Leave Tracker',
      subtitle: 'Leave balances, requests and forecasts',
      icon: Icons.beach_access_outlined,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['leave', 'balance', 'absence'],
      destination: CommandDeskDestination.screen(
        (ctx) => LeaveTrackerView(userEmail: ctx.email ?? ''),
      ),
    ),
    CommandDeskItem(
      id: 'shift-exchange',
      title: 'Shift Exchange',
      subtitle: 'Open swaps and exchange requests',
      icon: Icons.swap_horiz_rounded,
      domain: CommandDeskDomain.rosteringShifts,
      keywords: const ['swap', 'exchange', 'cover'],
      destination: CommandDeskDestination.screen(
        (ctx) => const ShiftExchangeView(),
      ),
    ),
    CommandDeskItem(
      id: 'advanced-payroll',
      title: 'Advanced Payroll',
      subtitle: 'Award rates & penalty calculations',
      icon: Icons.payments_outlined,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['schads', 'wages'],
      destination: CommandDeskDestination.screen(
        (ctx) => AdvancedPayrollDashboard(
          organizationId: ctx.organizationId,
          userId: ctx.email,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'payroll-adjustments',
      title: 'Payroll Adjustments',
      subtitle: 'Bulk raises, audit trail & cost benchmarks',
      icon: Icons.trending_up_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['wages', 'raises'],
      destination: CommandDeskDestination.screen(
        (ctx) => PayrollAdjustmentsView(
          email: ctx.email,
          organizationId: ctx.organizationId,
          organizationName: ctx.organizationName,
          organizationCode: ctx.organizationCode,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'payroll-export',
      title: 'Payroll Export',
      subtitle: 'Export timesheets for payroll',
      icon: Icons.download_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['timesheets', 'wages'],
      destination: CommandDeskDestination.screen(
        (ctx) =>
            AdminPayrollExportView(organizationId: ctx.organizationId ?? ''),
      ),
    ),
    CommandDeskItem(
      id: 'payslips',
      title: 'Payslips',
      subtitle: 'Generate, view and download employee payslips',
      icon: Icons.receipt_long_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['pay slip', 'payslip', 'pdf', 'wages', 'schads'],
      destination: CommandDeskDestination.screen(
        (ctx) => PayslipsView(
          organizationId: ctx.organizationId ?? '',
          adminEmail: ctx.email,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'employee-availability',
      title: 'Employee Availability',
      subtitle: 'Weekly availability windows and date exceptions',
      icon: Icons.event_available_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['schedule', 'roster', 'availability', 'hours'],
      destination: CommandDeskDestination.screen(
        (ctx) =>
            AdminAvailabilityListView(organizationId: ctx.organizationId ?? ''),
      ),
    ),
    CommandDeskItem(
      id: 'superannuation-admin',
      title: 'Superannuation',
      subtitle: 'View and update super fund details per employee',
      icon: Icons.savings_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['super', 'fund', 'member number', 'smsf', 'payslip'],
      destination: CommandDeskDestination.screen(
        (ctx) => AdminSuperannuationView(
          organizationId: ctx.organizationId ?? '',
          adminEmail: ctx.email,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'employee-pay-rates',
      title: 'Employee Pay Rates',
      subtitle: 'Base rates, loadings and allowances per employee',
      icon: Icons.attach_money_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['wages', 'salary'],
      destination: CommandDeskDestination.screen(
        (ctx) => EmployeePayRateView(
          adminEmail: ctx.email,
          organizationId: ctx.organizationId ?? '',
        ),
      ),
    ),
    CommandDeskItem(
      id: 'earnings',
      title: 'Earnings Dashboard',
      subtitle: 'Revenue, margins and earnings overview',
      icon: Icons.account_balance_wallet_outlined,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['revenue', 'income'],
      destination: CommandDeskDestination.screen(
        (ctx) => EarningsDashboardView(
          organizationId: ctx.organizationId,
          organizationName: ctx.organizationName,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'mileage',
      title: 'Mileage',
      subtitle: 'Employee travel claims and approvals',
      icon: Icons.directions_car_filled_rounded,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['travel', 'km', 'claims'],
      destination: CommandDeskDestination.screen(
        (_) => const AdminMileageDashboard(),
      ),
    ),
    CommandDeskItem(
      id: 'team-dashboard',
      title: 'Team Dashboard',
      subtitle: 'Team members, roles and performance',
      icon: Icons.groups_2_outlined,
      domain: CommandDeskDomain.peoplePayroll,
      keywords: const ['employees', 'staff'],
      destination: const CommandDeskDestination.route(Routes.teamDashboard),
    ),

    // ── Expenses ────────────────────────────────────────────────────────
    CommandDeskItem(
      id: 'expense-management',
      title: 'Expense Management',
      subtitle: 'Review and approve employee expenses',
      icon: Icons.credit_card_rounded,
      domain: CommandDeskDomain.expenses,
      keywords: const ['receipts', 'claims'],
      destination: CommandDeskDestination.screen(
        (ctx) => ExpenseManagementView(
          adminEmail: ctx.email,
          organizationId: ctx.organizationId,
          organizationName: ctx.organizationName,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'smart-expenses',
      title: 'Smart Expenses',
      subtitle: 'Receipt scanning with AI categorization',
      icon: Icons.receipt_outlined,
      domain: CommandDeskDomain.expenses,
      keywords: const ['ai', 'receipts'],
      destination: CommandDeskDestination.screen(
        (ctx) => SmartExpenseDashboard(organizationId: ctx.organizationId),
      ),
    ),
    CommandDeskItem(
      id: 'scan-invoice',
      title: 'Scan Invoice',
      subtitle: 'Quick receipt capture',
      icon: Icons.document_scanner_outlined,
      domain: CommandDeskDomain.expenses,
      keywords: const ['camera', 'ocr', 'receipt'],
      destination: const CommandDeskDestination.custom(_openScanInvoice),
    ),

    // ── Intelligence & Analytics ────────────────────────────────────────
    CommandDeskItem(
      id: 'predictive-analytics',
      title: 'Predictive Analytics',
      subtitle: 'Churn, demand forecasts, compliance risk',
      icon: Icons.analytics_outlined,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['ai', 'forecast'],
      destination: CommandDeskDestination.screen(
        (_) => const EnhancedPredictiveInsightsView(),
      ),
    ),
    CommandDeskItem(
      id: 'workforce-analytics',
      title: 'Workforce Analytics',
      subtitle: 'Utilisation, staffing and productivity metrics',
      icon: Icons.bar_chart_rounded,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['reports', 'metrics'],
      destination: CommandDeskDestination.screen(
        (_) => const AnalyticsDashboardView(),
      ),
    ),
    CommandDeskItem(
      id: 'workforce-optimization',
      title: 'Workforce Optimization',
      subtitle: 'AI planning & business intelligence',
      icon: Icons.insights_rounded,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['ai', 'planning'],
      destination: const CommandDeskDestination.route(
        Routes.workforceOptimization,
      ),
    ),
    CommandDeskItem(
      id: 'care-intelligence',
      title: 'Care Intelligence',
      subtitle: 'AI risk prediction & care planning',
      icon: Icons.psychology_outlined,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['ai', 'risk', 'incidents'],
      destination: const CommandDeskDestination.route(Routes.careIntelligence),
    ),
    CommandDeskItem(
      id: 'financial-intelligence',
      title: 'Financial Intelligence',
      subtitle: 'Revenue forecasting & pricing optimization',
      icon: Icons.trending_up_rounded,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['ai', 'forecast', 'revenue'],
      destination: const CommandDeskDestination.route(
        Routes.financialIntelligence,
      ),
    ),
    CommandDeskItem(
      id: 'bulk-actions',
      title: 'Bulk Actions',
      subtitle: 'Mass approve, invoice, and assign',
      icon: Icons.playlist_add_check,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['batch', 'mass'],
      destination: const CommandDeskDestination.route(
        Routes.bulkActions,
        args: _bulkActionsArgs,
      ),
    ),
    CommandDeskItem(
      id: 'communication-hub',
      title: 'Communication Hub',
      subtitle: 'Multi-channel messaging & broadcasts',
      icon: Icons.forum_outlined,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['messages', 'broadcast'],
      destination: CommandDeskDestination.screen(
        (ctx) => CommunicationHubDashboard(
          userId: ctx.email,
          currentUserId: ctx.email,
          organizationId: ctx.organizationId,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'voice-assistant',
      title: 'Voice Assistant',
      subtitle: 'Hands-free commands for admin workflows',
      icon: Icons.keyboard_voice_outlined,
      domain: CommandDeskDomain.intelligenceAnalytics,
      keywords: const ['voice', 'hands-free'],
      destination: const CommandDeskDestination.route(Routes.voiceAssistant),
    ),

    // ── Organisation & Setup ────────────────────────────────────────────
    CommandDeskItem(
      id: 'organisation-details',
      title: 'Organisation Details',
      subtitle: 'ABN, NDIS registration, contact and address',
      icon: Icons.apartment_rounded,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['abn', 'ndis registration', 'profile'],
      destination: CommandDeskDestination.screen(
        (ctx) => OrganizationDetailsView(
          organizationId: ctx.organizationId,
          organizationName: ctx.organizationName,
          organizationCode: ctx.organizationCode,
          userEmail: ctx.email,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'bank-details',
      title: 'Bank Details',
      subtitle: 'Organisation payout account',
      icon: Icons.account_balance_rounded,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['payouts', 'bsb'],
      destination: CommandDeskDestination.screen(
        (_) => const BankDetailsView(scope: BankDetailsScope.organization),
      ),
    ),
    CommandDeskItem(
      id: 'email-settings',
      title: 'Email Settings',
      subtitle: 'Invoicing mailbox used to send invoices and updates',
      icon: Icons.email_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['mailbox', 'invoicing email', 'smtp'],
      destination: const CommandDeskDestination.custom(_openEmailSettings),
    ),
    CommandDeskItem(
      id: 'payment-settings',
      title: 'Payment Settings',
      subtitle: 'Stripe payouts and online payments',
      icon: Icons.credit_card_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['stripe', 'payouts'],
      destination: CommandDeskDestination.screen(
        (_) => const PaymentSettingsView(),
      ),
    ),
    CommandDeskItem(
      id: 'pricing-management',
      title: 'Pricing Management',
      subtitle: 'Service catalogue and NDIS price limits',
      icon: Icons.price_change_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['rates', 'ndis prices'],
      destination: CommandDeskDestination.screen(
        (ctx) => PricingManagementView(
          adminEmail: ctx.email,
          organizationId: ctx.organizationId,
          organizationName: ctx.organizationName,
        ),
      ),
    ),
    CommandDeskItem(
      id: 'businesses',
      title: 'Businesses',
      subtitle: 'Plan-management businesses under your organisation',
      icon: Icons.business_rounded,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['clients', 'plan managers'],
      destination: const CommandDeskDestination.route(Routes.businessList),
    ),
    CommandDeskItem(
      id: 'add-business',
      title: 'Add Business',
      subtitle: 'Register a client plan-management business',
      icon: Icons.add_business_rounded,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['plan manager', 'client business'],
      destination: const CommandDeskDestination.route(
        Routes.addBusinessDetails,
      ),
    ),
    CommandDeskItem(
      id: 'note-templates',
      title: 'Note Templates',
      subtitle: 'Progress note templates used by staff',
      icon: Icons.description_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['progress notes'],
      destination: const CommandDeskDestination.route(Routes.noteTemplates),
    ),
    CommandDeskItem(
      id: 'offline-sync',
      title: 'Offline Sync',
      subtitle: 'Pending offline changes and sync status',
      icon: Icons.cloud_sync_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['sync', 'offline'],
      destination: const CommandDeskDestination.route(
        Routes.offlineSync,
        args: _offlineSyncArgs,
      ),
    ),
    CommandDeskItem(
      id: 'notification-settings',
      title: 'Notification Settings',
      subtitle: 'Choose which alerts and reminders you receive',
      icon: Icons.notifications_outlined,
      domain: CommandDeskDomain.organisationSetup,
      keywords: const ['alerts', 'push'],
      destination: const CommandDeskDestination.route(
        Routes.notificationSettings,
      ),
    ),
    CommandDeskItem(
      id: 'api-usage',
      title: 'API Usage Dashboard',
      subtitle: 'Monitor backend API usage and costs',
      icon: Icons.security_rounded,
      domain: CommandDeskDomain.organisationSetup,
      devOnly: true,
      keywords: const ['monitoring', 'dev'],
      destination: CommandDeskDestination.screen(
        (_) => const ApiUsageDashboardView(),
      ),
    ),
  ];
  return includeDev ? items : items.where((i) => !i.devOnly).toList();
}

Map<String, dynamic> _invoiceArgs(CommandDeskLaunchContext ctx) => {
  'email': ctx.email,
  'organizationId': ctx.organizationId,
  'organizationName': ctx.organizationName ?? '',
};

Map<String, dynamic> _autoInvoiceArgs(CommandDeskLaunchContext ctx) => {
  ..._invoiceArgs(ctx),
  'autoMode': true,
  'invoiceType': 'both',
};

Map<String, dynamic> _enhancedInvoiceArgs(CommandDeskLaunchContext ctx) => {
  'userEmail': ctx.email,
  'organizationId': ctx.organizationId,
  'organizationName': ctx.organizationName ?? '',
};

Map<String, dynamic> _invoiceListArgs(CommandDeskLaunchContext ctx) => {
  'organizationId': ctx.organizationId,
  'userEmail': ctx.email,
};

Map<String, dynamic> _assignmentListArgs(CommandDeskLaunchContext ctx) => {
  'userEmail': ctx.email,
  'organizationId': ctx.organizationId,
  'organizationName': ctx.organizationName,
  'organizationCode': ctx.organizationCode,
};

Map<String, dynamic> _bulkActionsArgs(CommandDeskLaunchContext ctx) => {
  'organizationId': ctx.organizationId ?? '',
  'userEmail': ctx.email,
};

Map<String, dynamic> _offlineSyncArgs(CommandDeskLaunchContext ctx) => {
  'userId': ctx.email,
};

Future<void> openCommandDeskItem(
  BuildContext context,
  CommandDeskItem item,
  CommandDeskLaunchContext ctx,
) async {
  final destination = item.destination;
  final navigator = Navigator.of(context, rootNavigator: true);
  if (destination.open != null) {
    await destination.open!(context, ctx);
  } else if (destination.screen != null) {
    await navigator.push(
      MaterialPageRoute(builder: (_) => destination.screen!(ctx)),
    );
  } else {
    await navigator.pushNamed(
      destination.routeName!,
      arguments: destination.args?.call(ctx),
    );
  }
}

Future<void> _openSmartInvoicing(
  BuildContext context,
  CommandDeskLaunchContext ctx,
) async {
  final consented = await InvoiceAIConsentView.hasConsented();
  if (!context.mounted) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) => consented
          ? InvoiceAIDashboard(organizationId: ctx.organizationId)
          : InvoiceAIConsentView(organizationId: ctx.organizationId),
    ),
  );
}

Future<void> _openScanInvoice(
  BuildContext context,
  CommandDeskLaunchContext ctx,
) async {
  final orgId = ctx.organizationId;
  if (orgId == null || orgId.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Organization ID is required')),
    );
    return;
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) =>
          QuickExpenseCaptureView(adminEmail: ctx.email, organizationId: orgId),
    ),
  );
}

Future<void> _openEmailSettings(
  BuildContext context,
  CommandDeskLaunchContext ctx,
) async {
  await openEmailSettingsFlow(
    context,
    email: ctx.email,
    organizationName: ctx.organizationName,
  );
}
