// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get adminSectionAccessRequired =>
      'This section is only available to organisation administrators.';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String routeNotFound(String route) {
    return 'We couldn\'t find this page: $route';
  }

  @override
  String get locationPermissionDeclined => 'Location access was not enabled.';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Location permission is blocked. Enable location access in Settings.';

  @override
  String get locationPermissionDenied => 'Location permission denied.';

  @override
  String get locationAccessNotGranted => 'Location access not granted.';

  @override
  String get backgroundLocationDeclined =>
      'Background location was not enabled.';

  @override
  String get locationUsageIntro => 'CareNest uses your location to:';

  @override
  String get locationArrivalReminders =>
      'Remind you to clock in when you arrive at a client\'s location';

  @override
  String get locationAccurateTimesheets => 'Ensure accurate timesheet records';

  @override
  String get locationAppointmentNavigation =>
      'Provide navigation to appointments';

  @override
  String get locationPrivacyNotice =>
      'Your location data is never shared and is only used to improve your work experience.';

  @override
  String get backgroundLocationExplanation =>
      'For automatic clock-in reminders, CareNest needs to access your location even when the app is closed.';

  @override
  String get backgroundLocationUsageIntro => 'How we use background location:';

  @override
  String get backgroundLocationScheduledClients =>
      'We only monitor when you\'re near a scheduled client location';

  @override
  String get backgroundLocationBatteryUsage =>
      'Battery-efficient monitoring (uses geofence, not GPS tracking)';

  @override
  String get backgroundLocationDisableHint =>
      'You can disable this anytime in Settings';

  @override
  String get backgroundLocationAllowAlwaysHint =>
      'On the next screen, please select \"Allow all the time\" or \"Always\" for the best experience.';

  @override
  String get silRosterPublished => 'SIL roster published successfully.';

  @override
  String get silRosterRatioBreachTitle => 'Staffing ratio warning';

  @override
  String get silRosterRatioBreachMessage =>
      'This roster has understaffed shifts. Organization ratio policy prohibits publishing rosters that do not meet mandatory participant-to-staff ratios.';

  @override
  String get silRosterBackToRoster => 'Back to roster';

  @override
  String get silRosterOverridePublish => 'Override & publish';

  @override
  String get receiptOpenFailed =>
      'Could not open receipt. Please check your internet connection or browser settings.';

  @override
  String receiptOpenError(String error) {
    return 'Could not open receipt: $error';
  }

  @override
  String receiptDownloadHttpError(int statusCode) {
    return 'Failed to download receipt (HTTP $statusCode)';
  }

  @override
  String get attachedReceipts => 'Attached receipts';

  @override
  String openReceiptNumber(int number) {
    return 'Open receipt $number';
  }

  @override
  String receiptNumber(int number) {
    return 'Receipt $number';
  }

  @override
  String get invoicePdfTitle => 'Invoice PDF';

  @override
  String pdfShareError(String error) {
    return 'Could not share PDF: $error';
  }

  @override
  String pdfSaveError(String error) {
    return 'Could not save PDF: $error';
  }

  @override
  String pdfOpenError(String error) {
    return 'Could not open PDF: $error';
  }

  @override
  String pdfLoadingError(String error) {
    return 'Could not load PDF: $error';
  }

  @override
  String get pdfReadySaveToFiles =>
      'PDF ready. Choose Save to Files to keep a local copy.';

  @override
  String get pdfOpenExternally => 'Open PDF in another app';

  @override
  String get viewReceipts => 'View receipts';

  @override
  String get pdfShare => 'Share PDF';

  @override
  String get pdfDownload => 'Download PDF';

  @override
  String get pdfViewingUnsupported =>
      'PDF viewing is not supported on this device or platform.';

  @override
  String get pdfCouldNotLoad => 'Could not load this PDF.';

  @override
  String get pdfLoading => 'Loading PDF…';

  @override
  String get updateRestoreClientTitle => 'Update & restore client';

  @override
  String get updateRestoreClientAction => 'Update & restore';

  @override
  String get clientRestoredSuccess =>
      'Client restored successfully. Activate the account again to allow login.';

  @override
  String get clientUpdatedSuccess => 'Client updated successfully';

  @override
  String get clientDeletedSuccess => 'Client deleted successfully';

  @override
  String clientRestoreFailed(String error) {
    return 'Failed to restore client: $error';
  }

  @override
  String clientUpdateFailed(String error) {
    return 'Failed to update client: $error';
  }

  @override
  String clientDeleteFailed(String error) {
    return 'Failed to delete client: $error';
  }

  @override
  String get restoreClientTitle => 'Restore client?';

  @override
  String restoreClientMessage(String clientName) {
    return 'This will move $clientName back to the active client list.\n\nYou must activate the client account again before app login is allowed.';
  }

  @override
  String get restoreClientAction => 'Restore';

  @override
  String get pricingNationalCap => 'National Cap';

  @override
  String get pricingRemoteCap => 'Remote Cap';

  @override
  String get pricingVeryRemoteCap => 'Very Remote Cap';

  @override
  String get pricingRegionLabel => 'Pricing region';

  @override
  String get pricingNationalRegion => 'National';

  @override
  String get pricingRemoteRegion => 'Remote';

  @override
  String get pricingVeryRemoteRegion => 'Very Remote';

  @override
  String get pricingCapUnavailable =>
      'No cap is available for this region. Saving is unavailable.';

  @override
  String get pricingSaveDraftFirst =>
      'Save or discard your price changes before selecting this item.';

  @override
  String get pricingCapsNotice =>
      'Caps are limits, not charges. Charges use saved pricing or the organization base rate (default \$50).';

  @override
  String get pricingBaseRate => 'Base rate';

  @override
  String get pricingAllItems => 'All items';

  @override
  String get pricingAllRegions => 'All regions';

  @override
  String get pricingCustomRates => 'Custom rates';

  @override
  String get pricingShowLegacy => 'Show legacy catalogue items';

  @override
  String get pricingLegacyItem => 'Legacy catalogue item';

  @override
  String get pricingLoadFailed =>
      'Pricing could not be loaded. Please try again.';

  @override
  String get abnHint => 'ABN (11 digits)';

  @override
  String get abnInvalid => 'Please enter a valid 11-digit ABN';

  @override
  String get abnLabel => 'ABN';

  @override
  String get absenceLabel => 'Absence';

  @override
  String get accessDenied => 'Access Denied';

  @override
  String get accessGranted => 'Access Granted';

  @override
  String get accountNoLabel => 'ACCOUNT NO.';

  @override
  String get accountSection => 'Account';

  @override
  String get accountSettings => 'Account Settings';

  @override
  String get accountTypeSection => 'Account Type';

  @override
  String acknowledgeFailed(String error) {
    return 'Failed to acknowledge: $error';
  }

  @override
  String get actionsCaps => 'ACTIONS';

  @override
  String get actionsLabel => 'Actions';

  @override
  String get actionsTitle => 'Actions';

  @override
  String get active => 'Active';

  @override
  String get activeBusinesses => 'Active Businesses';

  @override
  String get activeCaps => 'ACTIVE';

  @override
  String get activeConnections => 'Active Connections';

  @override
  String get activeItems => 'Active Items';

  @override
  String get activeLabel => 'Active';

  @override
  String activeMetrics(int count) {
    return '$count active metrics';
  }

  @override
  String activeMetricsTitle(String count) {
    return '$count active metrics';
  }

  @override
  String get activeRates => 'Active Rates';

  @override
  String get activeRatesLabel => 'Active Rates';

  @override
  String get activeRatesStat => 'Active Rates';

  @override
  String get activeRatesStatLabel => 'Active Rates';

  @override
  String get activeRatesSubtitle => '3 urgent';

  @override
  String get activeRules => 'Active Rules';

  @override
  String get activeStatus => 'Active';

  @override
  String get activeUsers => 'Active Users';

  @override
  String get addAtLeastOne => 'Please add at least one schedule';

  @override
  String get addBankDetails => 'Add Your Bank Details';

  @override
  String get addBusiness => 'Add Business';

  @override
  String get addBusinessButton => 'Add Business';

  @override
  String get addBusinessDesc =>
      'Register a business under your organisation - typically the plan management business your client uses.';

  @override
  String get addBusinessTitle => 'Add Business';

  @override
  String get addButton => 'Add';

  @override
  String get addChecklistButton => 'Add Checklist';

  @override
  String get addChecklistTitle => 'Add Checklist';

  @override
  String get addClient => 'Add Client';

  @override
  String addClientBaseRateTitle(Object clientName) {
    return 'Add Client Base Rate – $clientName';
  }

  @override
  String get addClientButton => 'Add Client';

  @override
  String get addClientDesc => 'Add client information to get started';

  @override
  String get addClientRateButton => 'Add Client Rate';

  @override
  String addedOn(String date) {
    return 'Added on $date';
  }

  @override
  String get addedSchedules => 'Added Schedules';

  @override
  String get addEmployeesToStart => 'Add employees to get started';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get addExpenseItemsToInvoices => 'Add expense items to invoices';

  @override
  String get addExpenseTitle => 'Add New Expense';

  @override
  String get addExpenseToView => 'Add expenses to view dashboard statistics';

  @override
  String get addFilesButton => 'Add Files';

  @override
  String get addFilesSubtitle => 'Tap to select files or drag and drop';

  @override
  String get addFilesTitle => 'ADD FILES';

  @override
  String get addHoliday => 'Add Holiday';

  @override
  String get addingBusiness => 'Adding business...';

  @override
  String get addingBusinessMessage => 'Adding business...';

  @override
  String get addItem => 'Add Item';

  @override
  String get addItemAction => 'Add Item';

  @override
  String get addItemButton => 'Add Item';

  @override
  String get additionalDetailsHint => 'Additional details...';

  @override
  String get additionalFilesSubtitle =>
      'Attach documents, receipts, or other files';

  @override
  String get additionalFilesTitle => 'Additional Files';

  @override
  String get addModuleButton => 'Add Module';

  @override
  String get addModuleTitle => 'Add Training Module';

  @override
  String get addNewExpense => 'Add New Expense';

  @override
  String get addNewHoliday => 'Add New Holiday';

  @override
  String get addNewItem => 'Add New Item';

  @override
  String get addNewNdisItem => 'Add New NDIS Item';

  @override
  String get addNewNdisItemTitle => 'Add New NDIS Item';

  @override
  String get addNewRateAction => 'Add New Rate';

  @override
  String get addNewRateFeatureComingSoon =>
      'Create a new service rate configuration. This feature will be fully implemented in the next update.';

  @override
  String get addNewRequest => 'Add a new request';

  @override
  String get addNewServiceRateTitle => 'Add New Service Rate';

  @override
  String get addNote => 'Add a note';

  @override
  String get addNotes => 'Add Notes';

  @override
  String get addOrgBaseRateTitle => 'Add Organization Base Rate';

  @override
  String get addOrgRateButton => 'Add Org Rate';

  @override
  String get addPricingRuleDialog =>
      'Add new pricing rule dialog would open here';

  @override
  String get addRateAction => 'Add Rate';

  @override
  String get addRateSubtitle => 'Create pricing rule';

  @override
  String get addressInformation => 'Address Information';

  @override
  String get addressLine1 => 'ADDRESS LINE 1';

  @override
  String get addRule => 'Add Rule';

  @override
  String get adjustSearchTerms => 'Try adjusting your search terms.';

  @override
  String get addRuleAction => 'Add Rule';

  @override
  String get addSchedule => 'Add Schedule';

  @override
  String get addShift => 'Add shift';

  @override
  String get addShiftRequest => 'Add a shift request';

  @override
  String get addShiftTitle => 'Add shift';

  @override
  String get addTimeOffRequest => 'Add a time off request';

  @override
  String get adminAccessRequiredMessage =>
      'Only admins can access this feature.';

  @override
  String get adminAccessRequiredTitle => 'Admin Access Required';

  @override
  String get adminActive => 'Admin Active';

  @override
  String get adminBankDetails => 'Admin Bank Details';

  @override
  String get adminBankDetailsDesc =>
      'Use admin bank details (invoices created by admin only)';

  @override
  String get adminBankDetailsOption => 'Admin Bank Details';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get adminDashboardSubtitle => 'Manage organization and app';

  @override
  String get administrator => 'Administrator';

  @override
  String get administratorDesc => 'Full access and organization management';

  @override
  String get adminOptionSubtitle => 'Bank Details';

  @override
  String get adminOptionTitle => 'Admin';

  @override
  String get adminTitle => 'Admin';

  @override
  String get advancedConfiguration => 'Advanced Configuration';

  @override
  String get advancedTab => 'Advanced';

  @override
  String get allCategories => 'All';

  @override
  String get allCaughtUp =>
      'You\'re all caught up! New notifications will appear here.';

  @override
  String get allCertificationsTitle => 'All Certifications';

  @override
  String get allDocumentsUpToDate => 'All documents are up to date.';

  @override
  String get allEmployees => 'All Employees';

  @override
  String get allEmployeesConflict =>
      'All employees have conflicts during this time slot';

  @override
  String get allEmployeesOption => 'All Employees';

  @override
  String get allFilter => 'All';

  @override
  String get allInvoices => 'All Invoices';

  @override
  String get allInvoicesSubtitle => 'Auto-generate for all users';

  @override
  String get allowanceFirstAidCasual => 'First Aid Allowance (Casual)';

  @override
  String get allowanceFirstAidWeekly => 'First Aid Allowance (Weekly)';

  @override
  String get allowanceLaundry => 'Laundry Allowance';

  @override
  String get allowancesSection => 'Allowances (Enabled)';

  @override
  String get allowanceUniform => 'Uniform Allowance';

  @override
  String get allowPriceCapOverride => 'Allow Price Cap Override';

  @override
  String get allowPriceCapOverrideOption => 'Allow Price Cap Override';

  @override
  String get allowPriceCapOverrideOptionDesc => 'Allow prices above NDIS caps';

  @override
  String get allowPriceOverrideSubtitle =>
      'Enable price adjustments beyond standard caps';

  @override
  String get allowPriceOverrideTitle => 'Allow Price Cap Override';

  @override
  String get allowPricesAboveNDIS => 'Allow prices above NDIS caps';

  @override
  String get allPricingDataSubtitle => 'complete database';

  @override
  String get allPricingDataTitle => 'All Pricing Data';

  @override
  String get allRateLimitsReset => 'All rate limits reset';

  @override
  String get allRatesConfiguredMessage =>
      'All selected NDIS items have configured base service rates.';

  @override
  String get allShifts => 'All Shifts';

  @override
  String get allValidationTypes => 'All';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get amount => 'Amount';

  @override
  String get analyticsOverview => 'Analytics Overview';

  @override
  String get apiSecurity => 'API Security';

  @override
  String get apiUsage => 'API Usage';

  @override
  String get apiUsageDashboard => 'API Usage Dashboard';

  @override
  String get apiUsageDashboardDesc =>
      'Monitor API traffic and errors in real-time';

  @override
  String get appearance => 'APPEARANCE';

  @override
  String get apply => 'Apply';

  @override
  String get applyOverrides => 'Apply Overrides';

  @override
  String get applyTax => 'Apply Tax';

  @override
  String get applyTaxOption => 'Apply Tax';

  @override
  String get applyTaxOptionDesc => 'Include tax calculations';

  @override
  String get appName => 'CareNest';

  @override
  String get appointment => 'Appointment';

  @override
  String get appointmentDateLabel => 'Appointment Date';

  @override
  String get appointmentDetailsCareNotes => 'Care Notes';

  @override
  String get appointmentDetailsCommunicationStyle => 'Communication Style';

  @override
  String get appointmentDetailsDietaryNeeds => 'Dietary Needs';

  @override
  String get appointmentDetailsImportantClientNeeds => 'Important client needs';

  @override
  String get appointmentDetailsNavigationTitle => 'Navigation';

  @override
  String get appointmentDetailsOpenMaps => 'Get Directions';

  @override
  String get appointmentDetailsPreferences => 'Client Preferences';

  @override
  String get appointmentDetailsSpecialRequirements => 'Special Requirements';

  @override
  String get appointmentDetailsViewAllHistory => 'View All History';

  @override
  String get appointmentDetailsVisitHistory => 'Visit History';

  @override
  String get appointments => 'Appointments';

  @override
  String get appointmentSchedules => 'Appointment schedules';

  @override
  String get approvals => 'Approvals';

  @override
  String get approveAction => 'Approve';

  @override
  String get approveButton => 'APPROVE';

  @override
  String get approved => 'Approved';

  @override
  String get approvedTab => 'APPROVED';

  @override
  String get appSettings => 'App Settings';

  @override
  String get appSettingsSection => 'App Settings';

  @override
  String get aprInitial => 'Apr';

  @override
  String get areaChart => 'Area Chart';

  @override
  String get areYouSureAddBusiness =>
      'Are you sure you want to add this business?';

  @override
  String get articleType => 'Article';

  @override
  String get assignButton => 'Assign';

  @override
  String get assignedShifts => 'Assigned Shifts';

  @override
  String get assigning => 'Assigning...';

  @override
  String get assignment => 'Assignment';

  @override
  String get assignmentComplete => 'Assignment Complete';

  @override
  String get assignmentDetails => 'Assignment Details';

  @override
  String get assignmentDetailsCopied =>
      'Assignment details copied to clipboard';

  @override
  String get assignmentDetailsSubtitle =>
      'Review the details of the assignment below';

  @override
  String get assignmentId => 'Assignment ID';

  @override
  String get assignmentList => 'Assignment List';

  @override
  String get assignments => 'Assignments';

  @override
  String assignmentsCountLabel(String count) {
    return '$count assignments';
  }

  @override
  String get assignmentSuccessful => 'Assignment Successful!';

  @override
  String get assignmentSuccessfulCaps => 'ASSIGNMENT SUCCESSFUL!';

  @override
  String attachedFilesCountLabel(Object count) {
    return 'Attached Files ($count)';
  }

  @override
  String get attachedFilesLabel => 'Attached Files';

  @override
  String get attachmentRemoved => 'Attachment removed';

  @override
  String get attachmentsTitle => 'Attachments';

  @override
  String attempts(String count) {
    return 'Attempts: $count';
  }

  @override
  String get attentionRequired => 'ATTENTION REQUIRED';

  @override
  String get auditCertifications => 'Audit Certifications';

  @override
  String get auditCertificationsDesc =>
      'Review and approve employee certifications';

  @override
  String get augInitial => 'Aug';

  @override
  String get automaticInvoiceGeneration => 'Automatic Invoice Generation';

  @override
  String get automaticInvoiceGenerationDesc =>
      'This will automatically generate invoices for all employees and their assigned clients in your organization. No manual selection required.';

  @override
  String get automaticInvoiceGenerationTitle => 'Automatic Invoice Generation';

  @override
  String get autoUpdatePricing => 'Auto-update Pricing';

  @override
  String get autoUpdatePricingDesc =>
      'Automatically update prices when NDIS guide changes';

  @override
  String get availableLabel => 'Available';

  @override
  String get averageRate => 'Average Rate';

  @override
  String get averageRateLabel => 'Average Rate';

  @override
  String get avgBaseRateStat => 'Avg Base Rate';

  @override
  String get avgBaseRateSubtitle => 'projected monthly';

  @override
  String get avgChange => 'Avg Change';

  @override
  String get avgRate => 'Avg Rate';

  @override
  String avgRateInsightLabel(String percentage) {
    return '• Average service rate decreased by $percentage% - consider rate review';
  }

  @override
  String get avgRateLabel => 'Avg Rate';

  @override
  String get avgRateStat => 'Avg Rate';

  @override
  String get avgResponseTime => 'Avg Response Time';

  @override
  String get backAction => 'Back';

  @override
  String get backButton => 'Back';

  @override
  String get bankDetails => 'Bank Details';

  @override
  String get bankDetailsAdmin => 'Admin Bank Details';

  @override
  String get bankDetailsDesc => 'Manage bank account details';

  @override
  String get bankDetailsEmployee => 'Employee Bank Details';

  @override
  String get bankDetailsMissingMessage =>
      'We could not find bank details for your organization.\n\nSince you selected \"Use Admin Bank Details\", please ensure valid bank details are saved in the Settings or Admin Tools.';

  @override
  String get bankDetailsMissingTitle => 'Bank Details Missing';

  @override
  String get bankDetailsNote =>
      'Note: Invoice creation is restricted to admin users.';

  @override
  String get bankDetailsNotSet =>
      'Employee bank details are not set yet. Please add your bank details first.';

  @override
  String get bankDetailsRequiredError =>
      'Bank details are missing for both employee and admin. Please add bank details before generating invoices.';

  @override
  String get bankDetailsSubtitle =>
      'Select which bank details to use on the invoice';

  @override
  String get bankDetailsTitle => 'Bank Details';

  @override
  String get banking => 'Banking';

  @override
  String get bankingPayouts => 'BANKING & PAYOUTS';

  @override
  String get bankingWarning =>
      'Updating banking details may require re-verification. Payments might be delayed.';

  @override
  String get bankNameLabel => 'BANK NAME';

  @override
  String get barChart => 'Bar Chart';

  @override
  String get basedUnit => 'Based';

  @override
  String get baseRate => 'Base Rate';

  @override
  String get baseRateHourlyLabel => 'Base Rate (Hourly)';

  @override
  String get baseRateLabel => 'Base Rate';

  @override
  String baseRateSaveError(Object error) {
    return 'Failed to save base rate: $error';
  }

  @override
  String get baseRateSaveSuccess => 'Base rate saved successfully';

  @override
  String get baseRateSection => 'Base Rate';

  @override
  String get baseRatesVerified => 'Base Rates Verified';

  @override
  String get baseRateTooltip =>
      'We treat fallback sources (base-rate, ndis_default, fallback) as missing\nso you can configure organization/client-specific base rates.\nUse the View Missing Items list to add custom pricing.';

  @override
  String get basicConfiguration => 'Basic Configuration';

  @override
  String get blockedIpAddresses => 'Blocked IP Addresses';

  @override
  String blockedUntil(String date) {
    return 'Blocked until: $date';
  }

  @override
  String get breakAllowed => 'Break Allowed';

  @override
  String get breakDurationLabel => 'Break Duration';

  @override
  String get breakLabel => 'Break';

  @override
  String get bsbLabel => 'BSB';

  @override
  String get buildingRelationshipsStep =>
      'Building employee-client relationships...';

  @override
  String get bulkImport => 'Bulk Import';

  @override
  String get bulkOperationLimit => 'Bulk Operation Limit';

  @override
  String get bulkOperations => 'Bulk Operations';

  @override
  String get bulkOperationsDesc =>
      'Manage and optimize your service pricing across different regions and categories';

  @override
  String get bulkOperationsHelpTitle => 'Bulk Operations Help';

  @override
  String get bulkOperationsSmallDesc =>
      'Import and export data in batch operations';

  @override
  String get bulkOperationsSubtitle => 'Import/export and batch updates';

  @override
  String get bulkOperationsTitle => 'Bulk Operations';

  @override
  String get bulkPriceUpdateSubtitle => 'Update multiple prices at once';

  @override
  String get bulkPriceUpdateTitle => 'Bulk Price Update';

  @override
  String get bulkUpdatesDesc => 'Perform mass updates on your pricing data';

  @override
  String get bulkUpdatesQuickAction => 'Bulk Updates';

  @override
  String get bulkUpdatesQuickDesc => 'Mass update pricing data';

  @override
  String get bulkUpdatesTitle => 'Bulk Updates';

  @override
  String get bulkUpdateSubtitle => 'Update multiple rates';

  @override
  String bulkApproved(String count, String total) {
    return 'Approved $count of $total';
  }

  @override
  String bulkInvoicesGenerated(String invoices, String appointments) {
    return 'Generated $invoices invoice(s) from $appointments appointment(s)';
  }

  @override
  String bulkMessagesScheduled(String count) {
    return 'Scheduled for $count recipient(s)';
  }

  @override
  String bulkMessagesSent(String count) {
    return 'Sent to $count recipient(s)';
  }

  @override
  String bulkRejected(String count, String total) {
    return 'Rejected $count of $total';
  }

  @override
  String get bulkRejectReasonHint => 'Reason for rejection';

  @override
  String get bulkRejectTitle => 'Reject Timesheets';

  @override
  String bulkShiftsAssigned(String succeeded, String failed) {
    return 'Assigned $succeeded shift(s), $failed failed';
  }

  @override
  String get business => 'Business';

  @override
  String get businessAddedSuccess => 'Business details added successfully';

  @override
  String get businessAddFailed => 'Failed to add business. Please try again.';

  @override
  String get businessAddress => 'Business Address';

  @override
  String get businessAddressRequired => 'Please enter business address';

  @override
  String get businessDetails => 'Business Details';

  @override
  String get businessDetailsAddedSuccessfully =>
      'Business details added successfully';

  @override
  String get businessEmail => 'Business Email';

  @override
  String get businessEmailRequired => 'Please enter business email';

  @override
  String get businessesTitle => 'Businesses';

  @override
  String get businessInformation => 'Business Information';

  @override
  String get businessList => 'Business List';

  @override
  String get businessName => 'Business Name';

  @override
  String get businessNameRequired => 'Please enter business name';

  @override
  String get businessOverview => 'Business Overview';

  @override
  String get businessOverviewDesc =>
      'Monitor your business performance at a glance';

  @override
  String get businessPhone => 'Business Phone';

  @override
  String get businessPhoneRequired => 'Please enter business phone';

  @override
  String get byLabel => 'By';

  @override
  String calls(String count, String avgTime) {
    return 'Calls: $count • Avg: ${avgTime}ms';
  }

  @override
  String callsAndLast(String calls, String lastActivity) {
    return 'Calls: $calls • Last: $lastActivity';
  }

  @override
  String get camera => 'Camera';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get cancelButtonCaps => 'CANCEL';

  @override
  String get cannotSchedulePast => 'Cannot schedule appointments in the past';

  @override
  String get capacityBuilding => 'Capacity Building';

  @override
  String get capitalSupport => 'Capital Support';

  @override
  String get capturedReceipt => 'Captured Receipt';

  @override
  String get casualLabel => 'Casual';

  @override
  String get category => 'Category';

  @override
  String get categoryLabel => 'Category';

  @override
  String get categoryUpdatesSubtitle => 'Update entire service categories';

  @override
  String get categoryUpdatesTitle => 'Category Updates';

  @override
  String categoryValueLabel(String category) {
    return 'Category: $category';
  }

  @override
  String get certificationAuditTitle => 'Certification Audit';

  @override
  String get certificationNameLabel => 'Certification Name';

  @override
  String get certificationsSubtitle => 'Upload and manage your certifications';

  @override
  String get certificationsTitle => 'Certifications';

  @override
  String get change => 'Change';

  @override
  String get changeDateLabel => 'Changed';

  @override
  String get changedByLabel => 'Changed By';

  @override
  String get changeLabel => 'Change';

  @override
  String get changeNdisItem => 'Change NDIS Item';

  @override
  String get changePassword => 'Change Password';

  @override
  String get changePasswordSubtitle => 'Update your account password';

  @override
  String get changePasswordTitle => 'Change Password';

  @override
  String get changePhoto => 'Change Photo';

  @override
  String get chartVisualizationPlaceholder =>
      'Chart visualization\nwould appear here';

  @override
  String get checkPricesAgainstNDIS => 'Check prices against NDIS price caps';

  @override
  String get chooseClientFromListDesc =>
      'Choose a client from the list to view pricing.';

  @override
  String get chooseEmpAndClientsDesc =>
      'Choose employees and their clients for invoice';

  @override
  String get chooseEmployees => 'Choose Employees';

  @override
  String get chooseEmployeesButton => 'Choose Employees';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get chooseModule => 'Choose a module to manage your pricing';

  @override
  String get chooseModuleDesc => 'Choose a module to manage your pricing';

  @override
  String get city => 'City';

  @override
  String get cityRequired => 'Please enter city';

  @override
  String get classificationEmploymentSection => 'Classification & Employment';

  @override
  String get clear => 'Clear';

  @override
  String get clearAll => 'Clear All';

  @override
  String get clearAllNotifications => 'Clear All Notifications';

  @override
  String get clearAllNotificationsConfirm =>
      'Are you sure you want to clear all notifications? This action cannot be undone.';

  @override
  String get clearButton => 'Clear';

  @override
  String get clearFiltersAction => 'Clear filters';

  @override
  String get clearPriceHistory => 'Clear Price History';

  @override
  String get clearPriceHistoryDesc => 'Remove all historical pricing data';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get client => 'Client';

  @override
  String get clientAddedSuccess => 'Client added successfully!';

  @override
  String get clientAddFailed => 'Failed to add client. Please try again.';

  @override
  String clientBaseRateSaveError(Object error) {
    return 'Failed to save client base rate: $error';
  }

  @override
  String get clientBaseRateSaveSuccess => 'Client base rate saved successfully';

  @override
  String clientCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'clients',
      one: 'client',
    );
    return '$_temp0';
  }

  @override
  String get clientDetails => 'Client Details';

  @override
  String get clientEmailLabel => 'Client Email';

  @override
  String get clientInvoicesTab => 'Client Invoices';

  @override
  String get clientInformation => 'Client Information';

  @override
  String get clientInformationTitle => 'Client Information';

  @override
  String clientInfoTemplate(String clientName, String clientState) {
    return 'Client: $clientName ($clientState)';
  }

  @override
  String get clientLabel => 'CLIENT';

  @override
  String get clientName => 'Client Name';

  @override
  String get clientOptionSubtitle => 'Bill the client';

  @override
  String get clientOptionTitle => 'Client';

  @override
  String get clientPricingReview => 'Client Pricing Review';

  @override
  String get clientPricingReviewDesc =>
      'Review and manage client pricing before invoicing';

  @override
  String get clientPricingReviewTitle => 'Client Pricing Review';

  @override
  String get clients => 'Clients';

  @override
  String get clientsCaps => 'CLIENTS';

  @override
  String clientsCountTitle(String count) {
    return 'Clients ($count)';
  }

  @override
  String get clientsLabel => 'CLIENTS';

  @override
  String get clientSpecificPricing => 'Client-Specific Pricing';

  @override
  String get clientSpecificRate => 'Client-Specific Rate';

  @override
  String get clientSpecificRateLabel => 'Client-Specific Rate';

  @override
  String get clockIn => 'Clock in';

  @override
  String get clockOut => 'Clock out';

  @override
  String get closeAction => 'Close';

  @override
  String get closeButton => 'Close';

  @override
  String codeLabelValue(String code) {
    return 'Code: $code';
  }

  @override
  String get comingSoonMsg => 'New rate feature coming soon!';

  @override
  String get commandDeskSortRecentTitle => 'Sort Command Desk by recent use';

  @override
  String get commandDeskSortRecentSubtitle =>
      'Float recently used admin sections to the top';

  @override
  String get companyNameLabel => 'COMPANY NAME/LEGAL NAME';

  @override
  String get complete => 'Complete';

  @override
  String get completedOps => 'Completed';

  @override
  String get completedStatus => 'Completed';

  @override
  String completedWithErrors(Object count) {
    return 'Completed with $count errors';
  }

  @override
  String completeMsg(int percentage) {
    return '$percentage% complete';
  }

  @override
  String get complianceAuditTitle => 'COMPLIANCE AUDIT';

  @override
  String get complianceChecklists => 'Compliance Checklists';

  @override
  String get complianceChecklistsDesc => 'Manage compliance checklists';

  @override
  String get complianceChecklistsSubtitle =>
      'Daily and weekly compliance checks';

  @override
  String get complianceChecklistsTitle => 'Compliance Checklists';

  @override
  String get complianceStatusUnknown => 'unknown';

  @override
  String get configFinance => 'Configuration & Finance';

  @override
  String get configuration => 'Configuration';

  @override
  String get configurationResetSuccess => 'Configuration reset to defaults';

  @override
  String get configurationsContent => 'Configurations Content';

  @override
  String get configurationsTab => 'Configurations';

  @override
  String get configure => 'Configure';

  @override
  String get configureEmailSettingsFirst =>
      'Please configure Email Settings first.';

  @override
  String configureIntegrationHint(String name) {
    return 'Configure $name integration';
  }

  @override
  String get configurePricing => 'Configure pricing';

  @override
  String get confirmAddBusiness =>
      'Are you sure you want to add this business?';

  @override
  String get confirmAddClient => 'Are you sure you want to add this client?';

  @override
  String get confirmAndEdit => 'CONFIRM & EDIT';

  @override
  String get confirmButton => 'Confirm';

  @override
  String get confirmPasswordHint => 'Confirm Password';

  @override
  String get confirmPasswordRequired => 'Please confirm your password';

  @override
  String get confirmSelectionButton => 'Confirm Selection';

  @override
  String connected(String time) {
    return 'Connected: $time';
  }

  @override
  String get contactDetails => 'Contact Details';

  @override
  String get contactInformation => 'Contact Information';

  @override
  String get contactTab => 'Contact';

  @override
  String contentLabel(String type) {
    return 'Content: $type';
  }

  @override
  String get contentTypeLabel => 'Content Type';

  @override
  String get contentUrlLabel => 'Content URL';

  @override
  String get continueButton => 'Continue';

  @override
  String get copyright => '© 2026 CareNest. All rights reserved.';

  @override
  String get coreSupport => 'Core Support';

  @override
  String get createAccount => 'Create account';

  @override
  String get createAction => 'Create';

  @override
  String get createButton => 'Create';

  @override
  String get createdLabel => 'Created';

  @override
  String get createFirstInvoice => 'Create your first invoice to get started';

  @override
  String get createInvoice => 'Create Invoice';

  @override
  String get createNewOrg => 'Create New Organization';

  @override
  String get createNewOrgDesc => 'Set up your own organization';

  @override
  String get createNewShift => 'Create New Shift';

  @override
  String get createPricingItem => 'Create pricing item';

  @override
  String get createRequest => 'Create Request';

  @override
  String get createShift => 'Create Shift';

  @override
  String get createShiftToStart => 'Create a new shift to get started';

  @override
  String get creatingHoliday => 'Creating Holiday...';

  @override
  String get currencySymbol => '\$';

  @override
  String get currentBalances => 'Current Balances';

  @override
  String get currentLabel => 'Current';

  @override
  String get currentPrice => 'Current Price';

  @override
  String get currentPriceLabel => 'Current Price:';

  @override
  String get currentRateLabel => 'Current Rate';

  @override
  String get currentRatesTab => 'Current Rates';

  @override
  String get custom => 'Custom';

  @override
  String customPrice(String price) {
    return 'Custom Price: \$$price';
  }

  @override
  String get customPriceHourlyLabel => 'Custom Price (\$/hour)';

  @override
  String get customPricingAppliedOrgWide =>
      'Custom pricing will be applied organization-wide.';

  @override
  String get customPricingRemoved => 'Custom pricing removed successfully';

  @override
  String get customPricingSaved => 'Custom pricing saved successfully';

  @override
  String get customReportBuilder => 'Custom Report Builder';

  @override
  String get customReportBuilderDesc =>
      'Create custom validation reports with specific criteria';

  @override
  String get dailyValidationSummary => 'Daily Validation Summary';

  @override
  String get dailyValidationSummaryDesc =>
      'Comprehensive daily report of all validation activities';

  @override
  String get dangerZoneSection => 'Danger Zone';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get dashboardAddExpenseDesc => 'Create a new expense entry';

  @override
  String get dashboardApprovalsDesc => 'Review pending expenses';

  @override
  String get dashboardOverview => 'Dashboard Overview';

  @override
  String get dashboardOverviewDesc => 'View pricing analytics and insights';

  @override
  String get dashboardOverviewSubtitle => 'View pricing analytics and insights';

  @override
  String get dashboardOverviewTitle => 'Dashboard Overview';

  @override
  String get dashboardQuickActions => 'Quick Actions';

  @override
  String get dashboardRecentExpenses => 'Recent Expenses';

  @override
  String get dashboardReportsDesc => 'View expense analytics';

  @override
  String get dashboardViewAll => 'View All';

  @override
  String get dataManagement => 'Data Management';

  @override
  String get dataRefreshedSuccess => 'Data refreshed successfully';

  @override
  String get dateCannotBePast => 'Date cannot be in the past';

  @override
  String get dateFormatAppBarTitle => 'Date Format';

  @override
  String get dateFormatInfoMessage =>
      'Choose how to interpret ambiguous numeric dates (e.g., 1/2/2025).';

  @override
  String get dateFormatSaved => 'Date format preference saved';

  @override
  String get dateFormatSubtitle => 'Control parsing of ambiguous dates';

  @override
  String get dateFormatTitle => 'Date Format';

  @override
  String get dateLabel => 'Date';

  @override
  String get dateLabelCaps => 'DATE:';

  @override
  String get datesLabel => 'Dates';

  @override
  String get dateTimeLabel => 'Date & Time';

  @override
  String get dayMonthYear => 'Day/Month/Year';

  @override
  String get dayMonthYearExample => 'Example: 1/2/2025 → February 1, 2025';

  @override
  String get dayOfWeek => 'Day of Week';

  @override
  String get decInitial => 'Dec';

  @override
  String get declineButton => 'DECLINE';

  @override
  String get declined => 'Declined';

  @override
  String get declinedTab => 'DECLINED';

  @override
  String get declineRequestTitle => 'DECLINE REQUEST';

  @override
  String get decreases => 'Decreases';

  @override
  String get defaultCurrency => 'Default Currency';

  @override
  String get defaultMarkup => 'Default Markup';

  @override
  String get defaultState => 'NSW';

  @override
  String get defaultUnit => 'unit';

  @override
  String get delete => 'Delete';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountConfirmMessage =>
      'This starts account deletion in-app. After approval, your account is deactivated and records required for payroll, tax, audit, and care obligations are retained for up to 90 days before permanent deletion. Do you want to continue?';

  @override
  String get deleteAccountConfirmTitle => 'Delete Account';

  @override
  String get deleteAccountSubtitle =>
      'Start account deletion and 90-day retention process';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deleteButton => 'Delete';

  @override
  String get deleteExpenseMessage =>
      'Are you sure you want to delete this expense? This action cannot be undone.';

  @override
  String get deleteExpenseTitle => 'Delete Expense';

  @override
  String get deleteInvoice => 'Delete Invoice';

  @override
  String get deleteInvoiceButton => 'Delete Invoice';

  @override
  String deleteInvoiceConfirm(String invoiceNumber) {
    return 'Are you sure you want to delete invoice $invoiceNumber? This action cannot be undone.';
  }

  @override
  String deleteInvoiceConfirmMessage(String number) {
    return 'Are you sure you want to delete invoice $number? This action cannot be undone.';
  }

  @override
  String get deleteInvoiceConfirmTitle => 'Delete Invoice';

  @override
  String get deleteInvoiceTitle => 'Delete Invoice';

  @override
  String deleteItemConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get deleteItemTitle => 'Delete Item';

  @override
  String deleteRateConfirm(String serviceName) {
    return 'Are you sure you want to delete the rate for $serviceName?';
  }

  @override
  String get deleteRateTitle => 'Delete Rate';

  @override
  String get deleteSelectedAction => 'Delete selected';

  @override
  String deleteSelectedItemsConfirm(String count) {
    return 'Are you sure you want to delete $count selected items?';
  }

  @override
  String get deleteSelectedItemsTitle => 'Delete Selected Items';

  @override
  String get deletingInvoiceMessage => 'Deleting invoice...';

  @override
  String get deliveryStatusLabel => 'Delivery Status';

  @override
  String get description => 'Description';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get deselectAll => 'Deselect All';

  @override
  String get detailedAnalyticsInsights => 'Detailed analytics and insights';

  @override
  String get detailedPricingInfo => 'Detailed Pricing Info';

  @override
  String get detailedPricingInfoOption => 'Detailed Pricing Info';

  @override
  String get detailedPricingInfoOptionDesc =>
      'Include comprehensive pricing details';

  @override
  String get detailsLabel => 'Details';

  @override
  String get didntReceiveCode => 'Didn\'t receive code?';

  @override
  String get diffLabel => 'Diff';

  @override
  String get disableAction => 'Disable';

  @override
  String get disabled => 'Disabled';

  @override
  String get discount => 'Discount';

  @override
  String get dismissAction => 'Dismiss';

  @override
  String get doneButton => 'Done';

  @override
  String downloadingMsg(String template) {
    return 'Downloading $template...';
  }

  @override
  String get downloadTemplatesDesc =>
      'Get properly formatted CSV templates for seamless data import';

  @override
  String get downloadTemplatesTitle => 'Download Templates';

  @override
  String get dueDate => 'Due Date';

  @override
  String get dueDateLabel => 'Due Date';

  @override
  String get dueLabel => 'Due: ';

  @override
  String get duplicateEntry => 'Duplicate Entry';

  @override
  String get durationLabel => 'Duration';

  @override
  String get durationMinutesLabel => 'Duration (minutes)';

  @override
  String get earnings => 'Earnings';

  @override
  String get earningsDashboard => 'Earnings Dashboard';

  @override
  String get earningsDashboardDesc =>
      'View earnings, projections, and tax estimates';

  @override
  String get earningsDashboardTitle => 'EARNINGS DASHBOARD';

  @override
  String get earningsDesc =>
      'View your pay summary, projections, and tax estimates.';

  @override
  String get earningsHistoryThisMonth => 'EARNINGS HISTORY (THIS MONTH)';

  @override
  String get earningsHistoryThisWeek => 'EARNINGS HISTORY (THIS WEEK)';

  @override
  String get edit => 'Edit';

  @override
  String get editAction => 'Edit';

  @override
  String get editAssignment => 'Edit Assignment';

  @override
  String get editButton => 'Edit';

  @override
  String get editClient => 'Edit Client';

  @override
  String get editContactDetails => 'Edit Contact Details';

  @override
  String get editDetailsTitle => 'EDIT DETAILS';

  @override
  String get editExpense => 'Edit Expense';

  @override
  String get editExpenseTitle => 'Edit Expense';

  @override
  String get editNdisItem => 'Edit NDIS Item';

  @override
  String get editNdisItemTitle => 'Edit NDIS Item';

  @override
  String get editOrganization => 'Edit Organization';

  @override
  String get editPrices => 'Edit Prices';

  @override
  String get editPricesAction => 'Edit Prices';

  @override
  String editPricingRuleDialog(String name) {
    return 'Edit rule: $name';
  }

  @override
  String get editRateTooltip => 'Edit Rate';

  @override
  String editValidationRuleMsg(String name) {
    return 'Edit validation rule: $name';
  }

  @override
  String get effectiveDate => 'Effective Date';

  @override
  String get effectiveDateLabel => 'Effective';

  @override
  String get emailAddress => 'Email Address';

  @override
  String get emailAddressLabel => 'Email Address';

  @override
  String get emailHint => 'Enter your email';

  @override
  String get emailInvalid => 'Please enter a valid email address';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailRequired => 'Email is required';

  @override
  String get emailSettings => 'Email Settings';

  @override
  String get emailSettingsDesc => 'Configure invoice email settings';

  @override
  String get employee => 'Employee';

  @override
  String get employeeBankDetails => 'Employee Bank Details';

  @override
  String get employeeBankDetailsDesc =>
      'Use the employee\'s saved bank details';

  @override
  String get employeeBankDetailsOption => 'Employee Bank Details';

  @override
  String employeeCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'employees',
      one: 'employee',
    );
    return '$_temp0';
  }

  @override
  String get employeeFallback => 'Employee';

  @override
  String get employeeInvoice => 'Employee Invoice';

  @override
  String get employeeInvoiceSubtitle =>
      'Generate pay-rate invoices for employees';

  @override
  String get employeeInvoicesTab => 'Employee Invoices';

  @override
  String get employeeLabel => 'EMPLOYEE';

  @override
  String get employeeOptionSubtitle => 'Bill the employee';

  @override
  String get employeeOptionTitle => 'Employee';

  @override
  String get employeePayRates => 'Employee Pay Rates';

  @override
  String get employeePayRatesDesc => 'Manage employee salaries & hourly rates';

  @override
  String get employeePayRatesTitle => 'Employee Pay Rates';

  @override
  String get employees => 'Employees';

  @override
  String get employeesLabel => 'EMPLOYEES';

  @override
  String get employeesSelected => 'employees selected';

  @override
  String employeesSelectedCount(String count) {
    return '$count selected';
  }

  @override
  String get employeesTitle => 'Employees';

  @override
  String get employeeTracking => 'Employee Insights';

  @override
  String get employeeTrackingDesc =>
      'View employee insights, work status & shifts';

  @override
  String get employmentTypeLabel => 'Employment Type';

  @override
  String get enableAction => 'Enable';

  @override
  String get enableBulkOperations => 'Enable Bulk Operations';

  @override
  String get enableBulkOperationsDesc => 'Allow bulk import/export and updates';

  @override
  String get enabled => 'Enabled';

  @override
  String get enableForRegularlyOccurring =>
      'Enable for regularly occurring expenses';

  @override
  String get enableNotifications => 'Enable Notifications';

  @override
  String get enableNotificationsDesc =>
      'Receive notifications for pricing changes and alerts';

  @override
  String get enablePriceHistory => 'Enable Price History';

  @override
  String get enablePriceHistoryDesc =>
      'Maintain detailed history of all price changes';

  @override
  String get enablePriceValidation => 'Enable Price Validation';

  @override
  String get enablePriceValidationDesc =>
      'Validate prices against configured rules';

  @override
  String get enableQuietHours => 'Enable Quiet Hours';

  @override
  String get enableRecurringBilling => 'Enable Recurring Billing';

  @override
  String get endDateBeforeStartDate => 'End date cannot be before start date';

  @override
  String get endDateBeforeStartDateError =>
      'End date must be on or after start date';

  @override
  String get endDateError => 'End date cannot be before start date';

  @override
  String get endLabel => 'End';

  @override
  String get endsLabel => 'Ends';

  @override
  String get endTimeBeforeStartTime => 'End time cannot be before start time';

  @override
  String get endTimeError => 'End time cannot be before start time';

  @override
  String get endTimeLabel => 'End Time';

  @override
  String get enhancedInvoice => 'Enhanced Invoice';

  @override
  String get enhancedInvoiceSubtitle =>
      'Generate invoices with pricing integration';

  @override
  String get enhancedInvoiceTitle => 'Enhanced Invoice Generation';

  @override
  String get enterAbn => 'Enter ABN';

  @override
  String get enterAccountNumber => 'Account number';

  @override
  String get enterBankName => 'Enter bank name';

  @override
  String get enterBsb => '000-000';

  @override
  String get enterEmailHint => 'Enter your email address';

  @override
  String get enterHourlyRateHint => 'Enter hourly rate';

  @override
  String get enterItemCodeError => 'Please enter item code';

  @override
  String get enterItemNameError => 'Please enter item name';

  @override
  String get enterNewPriceHint => 'Enter new price';

  @override
  String get enterPostcode => '1234';

  @override
  String get enterPriceAction => 'Enter Price';

  @override
  String get enterprisePlan => 'Enterprise Plan';

  @override
  String get enterReasonHint => 'Enter reason for declining';

  @override
  String get enterStreetAddress => 'Enter street address';

  @override
  String get enterTradingName => 'Enter trading name';

  @override
  String get enterUnitPriceError => 'Please enter unit price';

  @override
  String get enterValidPrice => 'Please enter a valid price';

  @override
  String get enterVerificationCode => 'Enter Verification Code';

  @override
  String entries(String count) {
    return '$count entries';
  }

  @override
  String errorFetchingWorkedTime(Object error) {
    return 'Error fetching worked time: $error';
  }

  @override
  String errorGeneratingInvoices(Object error) {
    return 'Error generating invoices: $error';
  }

  @override
  String get errorGenericMessage =>
      'An unexpected error occurred. Please try again.';

  @override
  String get errorGenericTitle => 'SOMETHING WENT WRONG';

  @override
  String errorInitializingAssignment(String error) {
    return 'Failed to initialize assignment: $error';
  }

  @override
  String get errorInvalidDateRange => 'End date must be on or after start date';

  @override
  String get errorLoadingAssignments => 'Error Loading Assignments';

  @override
  String errorLoadingAssignmentsError(Object error) {
    return 'Error loading client assignments: $error';
  }

  @override
  String errorLoadingClients(String error) {
    return 'Error loading clients: $error';
  }

  @override
  String get errorLoadingDashboard => 'Couldn\'t load your dashboard';

  @override
  String get errorLoadingEmployees => 'Error Loading Employees';

  @override
  String get errorLoadingInvoice => 'Error loading invoice';

  @override
  String get errorLoadingInvoices => 'Error loading invoices';

  @override
  String errorLoadingLineItems(String error) {
    return 'Error loading line items: $error';
  }

  @override
  String errorLoadingRecommendations(String error) {
    return 'Error loading recommendations: $error';
  }

  @override
  String get errorLoadingRequests => 'Couldn\'t load request summary';

  @override
  String get errorLoadingRoles => 'Error loading roles';

  @override
  String get errorLoadingTypes => 'Error loading types';

  @override
  String get errorNegativeTaxRate =>
      'Tax rate cannot be negative when tax is applied';

  @override
  String get errorNetworkMessage =>
      'Unable to connect to the server. Please check your internet connection and try again.';

  @override
  String get errorNetworkTitle => 'CONNECTION ERROR';

  @override
  String get errorOccurred => 'An error occurred';

  @override
  String get errorOccurredStep => 'Error occurred';

  @override
  String get errorOrgIdNotFound => 'Organization ID not found';

  @override
  String get errorPdfFileNotFound => 'PDF file not found';

  @override
  String errorPickingFiles(Object error) {
    return 'Error picking files: $error';
  }

  @override
  String errorPickingImage(String error) {
    return 'Error picking image: $error';
  }

  @override
  String errorProcessingClient(Object error) {
    return 'Error processing client: $error';
  }

  @override
  String errorProcessingInvoiceData(Object error) {
    return 'Error processing invoice data: $error';
  }

  @override
  String errorProcessingLineItem(Object error, Object name) {
    return 'Error processing line item for $name: $error';
  }

  @override
  String errorResettingAll(String error) {
    return 'Error resetting all: $error';
  }

  @override
  String errorResettingRateLimit(String error) {
    return 'Error resetting rate limit: $error';
  }

  @override
  String errorRetrievingAssignments(Object email, Object error) {
    return 'Error retrieving assignments for $email: $error';
  }

  @override
  String errorRetrievingClientData(Object error) {
    return 'Error retrieving client data: $error';
  }

  @override
  String errorRetrievingInvoiceData(Object error) {
    return 'Error retrieving invoice data: $error';
  }

  @override
  String errorSavingOrganization(String error) {
    return 'Error saving organization: $error';
  }

  @override
  String get errorSelectAtLeastOneEmployee =>
      'Please select at least one employee';

  @override
  String errorSendingInvoiceEmail(Object error) {
    return 'Error sending invoice email: $error';
  }

  @override
  String errorSendingInvoices(Object error) {
    return 'Error sending invoices: $error';
  }

  @override
  String get errorTitle => 'Error';

  @override
  String errorUnblockingIp(String error) {
    return 'Error unblocking IP: $error';
  }

  @override
  String errorUpdatingFallbackBaseRate(String error) {
    return 'Error updating fallback base rate: $error';
  }

  @override
  String errorUpdatingRate(String error) {
    return 'Error updating rate: $error';
  }

  @override
  String errorUploadingLogo(String error) {
    return 'Failed to upload logo: $error';
  }

  @override
  String errorViewingPdf(Object error) {
    return 'Error viewing PDF: $error';
  }

  @override
  String get estimatedTax => 'Estimated Tax';

  @override
  String get eveningShiftLabel => 'Evening Shift';

  @override
  String get exceedsCap => 'Exceeds Cap';

  @override
  String get exceedsCapWarning => 'Exceeds cap!';

  @override
  String get exceedsLabel => 'Exceeds';

  @override
  String get excessLabel => 'Excess:';

  @override
  String get expense => 'Expense';

  @override
  String get expenseAmount => 'Amount';

  @override
  String get expenseAmountError => 'Please enter an amount';

  @override
  String get expenseAmountHint => 'Enter amount';

  @override
  String get expenseAmountInvalid => 'Please enter a valid number';

  @override
  String get expenseAmountLabel => 'Amount';

  @override
  String get expenseApprovedSnack => 'Expense approved';

  @override
  String get expenseAttachmentsTitle => 'Expense Attachments';

  @override
  String get expenseButtonSubmit => 'Submit Expense';

  @override
  String get expenseButtonSubmitting => 'Submitting...';

  @override
  String get expenseButtonUpdate => 'Update Expense';

  @override
  String get expenseButtonUploading => 'Uploading files...';

  @override
  String get expenseCategory => 'Category';

  @override
  String get expenseCategoryLabel => 'Category';

  @override
  String expenseClientError(String error) {
    return 'Error loading clients: $error';
  }

  @override
  String get expenseClientHint => 'Select a client';

  @override
  String get expenseClientLabel => 'Client (Optional)';

  @override
  String get expenseDate => 'Date';

  @override
  String get expenseDateLabel => 'Date';

  @override
  String get expenseDeletedSnack => 'Expense deleted';

  @override
  String get expenseDescriptionHint => 'Enter expense description';

  @override
  String get expenseDescriptionLabel => 'Description';

  @override
  String get expenseDetails => 'Expense Details';

  @override
  String get expenseDetailsTitle => 'Expense Details';

  @override
  String get expenseFrequencyLabel => 'Frequency';

  @override
  String get expenseList => 'Expense List';

  @override
  String get expenseManagement => 'EXPENSE MANAGEMENT';

  @override
  String get expenseManagementDesc =>
      'Monitor and manage organization expenses';

  @override
  String get expenseManagementWelcome =>
      'Welcome! Use the tabs to manage expenses, approvals, and reports. Tap any stat card for details.';

  @override
  String get expenseNetworkError =>
      'Network error. Please check your connection and try again.';

  @override
  String get expenseRecurringLabel => 'Recurring Expense';

  @override
  String get expenseRecurringSubtitle =>
      'Enable for regularly occurring expenses';

  @override
  String get expenseRejectedSnack => 'Expense rejected';

  @override
  String get expenseRetryButton => 'Retry';

  @override
  String get expenses => 'Expenses';

  @override
  String get expensesAddButton => 'Add New Expense';

  @override
  String get expensesAllExpenses => 'All Expenses';

  @override
  String get expensesDetailsTitle => 'Expense Details';

  @override
  String get expensesEmptyDashboardMessage =>
      'Add expenses to view dashboard statistics';

  @override
  String get expensesEmptyDashboardTitle => 'No Expense Data';

  @override
  String get expensesEmptyMessage => 'Add your first expense to get started';

  @override
  String get expensesEmptyTitle => 'No Expenses Found';

  @override
  String expensesFailedLoad(String error) {
    return 'Failed to load expenses: $error';
  }

  @override
  String get expenseSizeError =>
      'One or more files are too large. Please reduce file size and try again.';

  @override
  String get expensesSettingsComingSoon => 'Expense settings coming soon...';

  @override
  String get expensesTabAdd => 'Add Expense';

  @override
  String get expensesTabApprovals => 'Approvals';

  @override
  String get expensesTabDashboard => 'Dashboard';

  @override
  String get expensesTabList => 'Expense List';

  @override
  String get expensesTabRecurring => 'Recurring';

  @override
  String get expensesTabReports => 'Reports';

  @override
  String get expensesTitle => 'Expense Management';

  @override
  String get expenseSubmitGenericError => 'Failed to submit expense';

  @override
  String get expenseSubmitSuccess => 'Expense submitted successfully';

  @override
  String get expenseSubmittedSuccessfully => 'Expense submitted successfully';

  @override
  String get expensesWelcomeDismiss => 'Dismiss';

  @override
  String get expensesWelcomeMessage =>
      'Use the tabs to manage expenses, approvals, and reports. Tap any stat card for details.';

  @override
  String get expensesWelcomeTitle => 'Welcome!';

  @override
  String get expenseTitle => 'Title';

  @override
  String get expenseTitleError => 'Please enter a title';

  @override
  String get expenseTitleHint => 'Enter expense title';

  @override
  String get expenseTitleLabel => 'Title';

  @override
  String get expenseUpdatedSuccessfully => 'Expense updated successfully';

  @override
  String get expenseUpdateSuccess => 'Expense updated successfully';

  @override
  String get expenseUploadError =>
      'File upload failed. Please check your internet connection and try again.';

  @override
  String expenseUploadProgress(int count) {
    return 'Uploading $count file(s)...';
  }

  @override
  String get expired => 'Expired';

  @override
  String get expiredCaps => 'EXPIRED';

  @override
  String get expiredFilter => 'Expired';

  @override
  String get expiredStatus => 'Expired';

  @override
  String get expires => 'Expires';

  @override
  String expiresDetailLabel(String date) {
    return 'Expires: $date';
  }

  @override
  String expiresLabel(String date) {
    return 'Expires: $date';
  }

  @override
  String get expiringSoonStatus => 'Expiring Soon';

  @override
  String get expiryDateHint => 'Resgistration expiry date';

  @override
  String get expiryDateLabel => 'EXPIRY DATE';

  @override
  String get exportAction => 'Export';

  @override
  String get exportAnalytics => 'Export analytics';

  @override
  String get exportComingSoon => 'Export functionality coming soon!';

  @override
  String get exportConfiguration => 'Export Configuration';

  @override
  String get exportConfigurationDesc =>
      'Export current pricing configuration to file';

  @override
  String get exportDataDesc => 'Export your pricing data to various formats';

  @override
  String get exportDataQuickAction => 'Export Data';

  @override
  String get exportDataQuickDesc => 'Download current data';

  @override
  String get exportDataTitle => 'Export Data';

  @override
  String get exportingConfigurationMsg => 'Exporting configuration...';

  @override
  String get exportingHistory => 'Exporting price history to CSV...';

  @override
  String exportingMsg(String type) {
    return 'Exporting $type...';
  }

  @override
  String get exportingRatesMsg => 'Exporting rates to CSV...';

  @override
  String get exportPricingDataSubtitle =>
      'Download current pricing information';

  @override
  String get exportPricingDataTitle => 'Export Pricing Data';

  @override
  String get failedAttempts => 'Failed Attempts';

  @override
  String failedLoadFallbackBaseRate(String error) {
    return 'Failed to load fallback base rate: $error';
  }

  @override
  String get failedOps => 'Failed';

  @override
  String failedToApplyOverrides(int count) {
    return 'Failed to apply $count override(s).';
  }

  @override
  String get failedToAssignShift => 'Failed to assign shift';

  @override
  String get failedToCreateRequest => 'Failed to create request';

  @override
  String get failedToCreateShift => 'Failed to create shift';

  @override
  String failedToFetchEmployeesError(String error) {
    return 'Failed to fetch employees: $error';
  }

  @override
  String failedToGetAssignments(Object error) {
    return 'Failed to get assignments: $error';
  }

  @override
  String failedToGetAssignmentsLog(String email, String error) {
    return 'Failed to get assignments for $email: $error';
  }

  @override
  String failedToLoadApiUsage(String error) {
    return 'Failed to load API usage data: $error';
  }

  @override
  String failedToLoadBusinessOverview(String error) {
    return 'Failed to load business overview: $error';
  }

  @override
  String get failedToLoadClients => 'Failed to load clients';

  @override
  String get failedToLoadEmployees => 'Failed to load employees';

  @override
  String get failedToLoadNdisItems =>
      'Failed to load NDIS items. Please try again.';

  @override
  String get failedToLoadRecommendations => 'Failed to load recommendations';

  @override
  String get failedToLoadShifts => 'Failed to Load Shifts';

  @override
  String get failedToLoadStats => 'Failed to load business statistics';

  @override
  String failedToProcessValidationSummary(Object error) {
    return 'Failed to process validation summary: $error';
  }

  @override
  String failedToResetAll(String message) {
    return 'Failed to reset all: $message';
  }

  @override
  String failedToResetRateLimit(String message) {
    return 'Failed to reset rate limit: $message';
  }

  @override
  String failedToSaveInvoice(Object error, Object name) {
    return 'Failed to save invoice for client: $name, error: $error';
  }

  @override
  String failedToSaveSettings(String error) {
    return 'Failed to save configuration: $error';
  }

  @override
  String get failedToSendCode =>
      'Failed to send verification code. Please try again.';

  @override
  String failedToUnblockIp(String message) {
    return 'Failed to unblock IP: $message';
  }

  @override
  String get failedToUpdateOrganization => 'Failed to update organization';

  @override
  String get failedUpdateFallbackBaseRate =>
      'Failed to update fallback base rate';

  @override
  String get fallbackBaseRate => 'Fallback Base Rate';

  @override
  String get fallbackBaseRateSection => 'Fallback Base Rate';

  @override
  String get fallbackCurrencyHint => 'AUD';

  @override
  String get fallbackRateHint => 'e.g., 35.00';

  @override
  String get fallbackRateUpdatedSuccess => 'Fallback base rate updated';

  @override
  String get febInitial => 'Feb';

  @override
  String get feedbackDescriptionHint =>
      'What happened? What did you expect to happen?';

  @override
  String get feedbackDescriptionLabel => 'Description';

  @override
  String get feedbackDescriptionRequired => 'Please describe the issue';

  @override
  String get feedbackError => 'Failed to submit feedback. Please try again.';

  @override
  String get feedbackInfoNote =>
      'Device info will be included to help us debug.';

  @override
  String get feedbackSubmit => 'Submit Feedback';

  @override
  String get feedbackSubtitle => 'Describe the issue or share your suggestions';

  @override
  String get feedbackSuccess => 'Thank you for your feedback!';

  @override
  String get feedbackSuccessMessage =>
      'Your feedback helps us improve CareNest.';

  @override
  String get feedbackTitle => 'Submit Feedback';

  @override
  String get feedbackTitleHint => 'Brief summary of the issue';

  @override
  String get feedbackTitleLabel => 'Issue Title';

  @override
  String get feedbackTitleRequired => 'Please enter a title';

  @override
  String get fetchingClientsStep => 'Fetching clients...';

  @override
  String get fetchingEmployeesStep => 'Fetching employees...';

  @override
  String get fetchingOrgDataStep => 'Fetching organization data...';

  @override
  String get fileTypeDoc => 'DOC';

  @override
  String get fileTypeImg => 'IMG';

  @override
  String get fileTypePdf => 'PDF';

  @override
  String get fileTypeTxt => 'TXT';

  @override
  String get filter => 'Filter';

  @override
  String get filterAction => 'Filter';

  @override
  String get filterByPricing => 'Filter by Pricing';

  @override
  String get filterByState => 'Filter by State';

  @override
  String get filtered => 'Filtered';

  @override
  String get filtersAppliedMsg => 'Filters applied';

  @override
  String get filtersClearedMsg => 'Filters cleared';

  @override
  String get filterServiceRatesTitle => 'Filter Service Rates';

  @override
  String get financialSummary => 'Financial Summary';

  @override
  String get financialSummaryTitle => 'Financial Summary';

  @override
  String get firstNameHint => 'First Name';

  @override
  String get firstNameRequired => 'Please enter first name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordHeader => 'Forgot Password?';

  @override
  String get forgotPasswordSubtitle =>
      'Don\'t worry! Enter your email address and we\'ll send you a verification code to reset your password.';

  @override
  String get forgotPasswordSendFailed =>
      'We could not send the reset code. Check your connection and try again.';

  @override
  String get forgotPasswordTitle => 'Forgot Password';

  @override
  String get formatOptions => 'FORMAT OPTIONS';

  @override
  String get frequency => 'Frequency';

  @override
  String get from => 'From';

  @override
  String get fromLabel => 'From';

  @override
  String get fromLabelCaps => 'FROM:';

  @override
  String fromLastWeekStat(String count) {
    return '$count from last week';
  }

  @override
  String get futureEndDateError => 'End date cannot be in the future';

  @override
  String get gallery => 'Gallery';

  @override
  String get generalInformation => 'General Information';

  @override
  String get generalPricingSettings => 'General Pricing Settings';

  @override
  String get generalSettings => 'General Settings';

  @override
  String get generalTab => 'General';

  @override
  String get generate => 'Generate';

  @override
  String get generateAgainButton => 'Generate Again';

  @override
  String get generateAllInvoicesButton => 'Generate All Invoices';

  @override
  String get generatedInvoicesStat => 'Generated Invoices';

  @override
  String get generatedInvoicesTitle => 'Generated Invoices';

  @override
  String get generateInvoice => 'Generate Invoice';

  @override
  String get generateInvoicesButton => 'Generate Invoices';

  @override
  String get generateInvoiceTitle => 'Generate Invoice';

  @override
  String get generatePayslip => 'Generate Payslip';

  @override
  String get generateReport => 'Generate Report';

  @override
  String get generateSubtitle => 'Create new invoice for clients';

  @override
  String get generatingInvoices => 'Generating...';

  @override
  String get generatingInvoicesStep => 'Generating invoices...';

  @override
  String get generatingInvoicesTitle => 'Generating Invoices...';

  @override
  String generatingReport(String type) {
    return 'Generating $type report...';
  }

  @override
  String get generationCompleteDesc =>
      'All invoices have been generated successfully.';

  @override
  String get generationCompletedStep => 'Invoice generation completed';

  @override
  String get generationCompleteTitle => 'Generation Complete!';

  @override
  String get generationFailedTitle => 'Generation Failed';

  @override
  String get getStarted => 'Get Started';

  @override
  String get getStartedDesc => 'Set up your business and client information';

  @override
  String get goBackButton => 'Go Back';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goToDashboard => 'Go to Dashboard';

  @override
  String get grantPermission => 'GRANT PERMISSION';

  @override
  String get grossIncome => 'Gross Income';

  @override
  String growthStat(String percentage) {
    return '$percentage% growth';
  }

  @override
  String growthStatLabel(String percentage) {
    return '$percentage% growth';
  }

  @override
  String get headquarters => 'Headquarters';

  @override
  String get helpAction => 'Help';

  @override
  String get highIntensity => 'High Intensity';

  @override
  String get highIntensityCaps => 'HIGH INTENSITY';

  @override
  String get highIntensityCare => 'High Intensity Care';

  @override
  String historicalRecords(int count) {
    return '$count historical records';
  }

  @override
  String historicalRecordsStat(String count) {
    return '$count historical records';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get paymentStatus => 'Payment status';

  @override
  String get balanceDue => 'Balance due';

  @override
  String get payNow => 'Pay now';

  @override
  String get recordButton => 'Record';

  @override
  String get setupRecurringPayment => 'Set up recurring payment';

  @override
  String get issueCreditNote => 'Issue credit note';

  @override
  String get reason => 'Reason';

  @override
  String get issueButton => 'Issue';

  @override
  String get partialPayment => 'Partial';

  @override
  String get holiday => 'Holiday';

  @override
  String get holidayAddedSuccessfully =>
      'Your holiday has been added successfully';

  @override
  String get holidayCreated => 'Holiday Created!';

  @override
  String get holidayDetails => 'Holiday Details';

  @override
  String get holidayList => 'Holiday List';

  @override
  String get holidayListDesc => 'Manage company holidays';

  @override
  String get holidayName => 'Holiday Name';

  @override
  String get holidayRateLabel => 'Holiday Rate';

  @override
  String get holidays => 'Holidays';

  @override
  String get homeTitle => 'Home';

  @override
  String get hourlyLabel => 'Hourly';

  @override
  String get hoursAbbrev => 'hrs';

  @override
  String get hoursSuffix => 'hours';

  @override
  String get imDone => 'I\'m done';

  @override
  String get importComingSoon => 'Import functionality coming soon...';

  @override
  String importCompletedMsg(String type) {
    return 'Import completed successfully for $type';
  }

  @override
  String get importConfiguration => 'Import Configuration';

  @override
  String get importConfigurationDesc =>
      'Import pricing configuration from file';

  @override
  String get importConfigurationDialogHint =>
      'Import configuration dialog would open here';

  @override
  String get importDataDesc =>
      'Upload CSV or Excel files to import pricing data in bulk';

  @override
  String get importDataQuickAction => 'Import Data';

  @override
  String get importDataQuickDesc => 'Upload CSV or Excel files';

  @override
  String get importDataTitle => 'Import Data';

  @override
  String importFailedMsg(String error) {
    return 'Import failed: $error';
  }

  @override
  String get importFromCsv => 'Import from CSV';

  @override
  String improvementStat(String percentage) {
    return '$percentage% improvement';
  }

  @override
  String get inactive => 'Inactive';

  @override
  String get includeComprehensivePricing =>
      'Include comprehensive pricing details';

  @override
  String get includeExpenses => 'Include Expenses';

  @override
  String get includeExpensesOption => 'Include Expenses';

  @override
  String get includeExpensesOptionDesc => 'Add expense items to invoices';

  @override
  String get includeExpensesSubtitle => 'Add expense items to the invoice';

  @override
  String get includeExpensesTitle => 'Include Expenses';

  @override
  String get includeTaxCalculations => 'Include tax calculations';

  @override
  String get includeTaxSubtitle => 'Add tax calculations to the invoice';

  @override
  String get includeTaxTitle => 'Include Tax (GST)';

  @override
  String get increases => 'Increases';

  @override
  String initiatingMsg(String type) {
    return 'Initiating $type...';
  }

  @override
  String get inProgressStatus => 'In Progress';

  @override
  String get institutionLabel => 'INSTITUTION';

  @override
  String get integrationAccountingSystemDescription =>
      'Integration with external accounting software';

  @override
  String get integrationAccountingSystemName => 'Accounting System';

  @override
  String get integrationCrmSystemDescription =>
      'Customer relationship management system integration';

  @override
  String get integrationCrmSystemName => 'CRM System';

  @override
  String get integrationNdisPriceGuideApiDescription =>
      'Automatic synchronization with NDIS price guide updates';

  @override
  String get integrationNdisPriceGuideApiName => 'NDIS Price Guide API';

  @override
  String get integrationsTab => 'Integrations';

  @override
  String invalidAssignmentsStructure(Object email) {
    return 'Invalid assignments data structure for $email';
  }

  @override
  String get invalidDuration => 'Invalid duration';

  @override
  String get invalidPrice => 'Invalid price';

  @override
  String get invalidPriceEntered => 'Invalid price entered';

  @override
  String get invalidPriceError => 'Please enter a valid price';

  @override
  String get invalidScheduleData => 'Invalid schedule data format';

  @override
  String get invalidTimeFormat => 'Invalid time format';

  @override
  String get invalidValue => 'Invalid';

  @override
  String get invoice => 'Invoice';

  @override
  String get invoiceConfiguration => 'Invoice Configuration';

  @override
  String get invoiceConfigurationTitle => 'Invoice Configuration';

  @override
  String invoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
      zero: 'No invoices',
    );
    return '$_temp0';
  }

  @override
  String get invoiceDate => 'Invoice Date';

  @override
  String get invoiceDeletedSuccess => 'Invoice deleted successfully';

  @override
  String invoiceDeleteError(String error) {
    return 'Failed to delete invoice: $error';
  }

  @override
  String get invoiceDetails => 'Invoice Details';

  @override
  String get invoiceDetailsTitle => 'Invoice Details';

  @override
  String get invoiceGenerationCancelled =>
      'Invoice generation cancelled by user';

  @override
  String get invoiceList => 'Invoice List';

  @override
  String get invoiceListSubtitle => 'View and manage generated invoices';

  @override
  String get invoiceManagement => 'INVOICE MANAGEMENT';

  @override
  String get invoiceNotFound => 'Invoice not found';

  @override
  String get invoiceNumber => 'Invoice Number';

  @override
  String get invoiceNumberLabel => 'Invoice Number';

  @override
  String get invoicePeriod => 'Invoice Period';

  @override
  String get invoicePeriodTitle => 'Invoice Period';

  @override
  String get invoicePreviewTitle => 'Invoice Preview';

  @override
  String get invoicesCaps => 'INVOICES';

  @override
  String get invoicesGenerated => 'Invoices Generated';

  @override
  String get invoiceSharedSuccess => 'Invoice shared';

  @override
  String invoicesReadyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices ready',
      one: '1 invoice ready',
    );
    return '$_temp0';
  }

  @override
  String get invoicesSentError => 'Failed to send invoices';

  @override
  String get invoicesSentSuccess => 'Invoices sent successfully!';

  @override
  String get invoiceStatusLabel => 'Invoice Status';

  @override
  String get invoicesTitle => 'Invoices';

  @override
  String get invoiceTypeClient => 'Client Invoice (bill the client)';

  @override
  String get invoiceTypeEmployee => 'Employee Invoice (bill the employee)';

  @override
  String get invoiceTypeLabel => 'Invoice Type';

  @override
  String get invoiceTypeRequiredError => 'Invoice type must be selected';

  @override
  String get invoiceTypeSubtitle => 'Choose who will be billed on the invoice';

  @override
  String get invoiceTypeTitle => 'Invoice Type';

  @override
  String get invoiceTypeWarning => 'Select an invoice type before generating';

  @override
  String ipsCurrentlyBlocked(String count) {
    return '$count IPs currently blocked';
  }

  @override
  String ipUnblockedSuccess(String ip) {
    return 'IP address $ip unblocked successfully';
  }

  @override
  String get isMandatoryLabel => 'Is Mandatory';

  @override
  String get isNdisRegistered => 'Is this organization NDIS registered?';

  @override
  String get issueDateLabel => 'Issue Date';

  @override
  String get issuerFieldLabel => 'Issuer';

  @override
  String issuerLabel(String issuer) {
    return 'Issuer: $issuer';
  }

  @override
  String get itemCode => 'Item Code';

  @override
  String get itemCodeHint => 'e.g., 01_001_0103_1_1';

  @override
  String get itemCodeLabel => 'Item Code';

  @override
  String get itemDeletedSuccess => 'Item deleted successfully!';

  @override
  String get itemDescriptionHint => 'Brief description of the service';

  @override
  String itemInfoTemplate(String itemName, String itemNumber) {
    return '$itemName ($itemNumber)';
  }

  @override
  String get itemLabel => 'Item';

  @override
  String get itemName => 'Item Name';

  @override
  String get itemNameHint => 'e.g., Assistance with personal activities';

  @override
  String get itemNameLabel => 'Item Name';

  @override
  String itemNumberLabel(int number) {
    return 'Item $number';
  }

  @override
  String get itemsLabel => 'Items';

  @override
  String get itemsMissingClientRate =>
      'Items missing client-specific base rate:';

  @override
  String itemsMissingOrgRate(Object count) {
    return 'Items missing organization base rate ($count):';
  }

  @override
  String get itemStatusActivated => 'activated';

  @override
  String itemStatusChanged(String status) {
    return 'Item $status successfully!';
  }

  @override
  String get itemStatusDeactivated => 'deactivated';

  @override
  String get itemsUnit => 'items';

  @override
  String itemTimestampLabel(String itemCode, String timestamp) {
    return 'Item: $itemCode • $timestamp';
  }

  @override
  String get janInitial => 'Jan';

  @override
  String get jobLabel => 'Job';

  @override
  String get jobLabelCaps => 'JOB:';

  @override
  String get jobRoleFallback => 'Employee';

  @override
  String get joinExistingOrg => 'Join Existing Organization';

  @override
  String get joinExistingOrgDesc => 'Enter organization code to join';

  @override
  String get joinOrganization => 'Join Organization';

  @override
  String joinOrganizationMessage(String name) {
    return 'Join our organization: $name';
  }

  @override
  String get joinOrgSection => 'Join Organization';

  @override
  String get julInitial => 'Jul';

  @override
  String get junInitial => 'Jun';

  @override
  String get keyMetrics => 'Key Metrics';

  @override
  String get knowYourBusiness => 'Businesses Your\nClients Use';

  @override
  String get knowYourClient => 'Know Your\nClient!';

  @override
  String last(String date) {
    return 'Last: $date';
  }

  @override
  String lastModified(String date) {
    return 'Last modified: $date';
  }

  @override
  String get lastMonth => 'Last Month';

  @override
  String get lastNameHint => 'Last Name';

  @override
  String get lastNameRequired => 'Please enter last name';

  @override
  String lastSynced(String time) {
    return 'Last synced: $time';
  }

  @override
  String lastSyncedTimeAgo(String timeAgo) {
    return 'Last synced: $timeAgo';
  }

  @override
  String get workedTimeQueuedOffline =>
      'Saved offline. This shift will sync automatically when you are back online.';

  @override
  String get lastUpdatedColumn => 'Last Updated';

  @override
  String get lastUpdatedLabel => 'Last Updated';

  @override
  String get leaveTracker => 'Leave Insights';

  @override
  String get leaveTrackerDesc =>
      'View balances, forecast leave, and submit requests.';

  @override
  String get leaveTypeLabel => 'Leave Type';

  @override
  String get legalName => 'Legal Name';

  @override
  String get levelLabel => 'Level';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get lineChart => 'Line Chart';

  @override
  String get lineTotalLabel => 'Line Total';

  @override
  String linkLabel(String url) {
    return 'Link: $url';
  }

  @override
  String get liveData => 'Live Data';

  @override
  String get liveSse => 'Live (SSE)';

  @override
  String liveStreamUnavailable(String statusCode) {
    return 'Live stream unavailable ($statusCode)';
  }

  @override
  String get liveTracking => 'Live Insights';

  @override
  String get loadingAppointmentDetails => 'Loading appointment details...';

  @override
  String get loadingBusinesses => 'Loading businesses...';

  @override
  String get loadingClients => 'Loading clients...';

  @override
  String get loadingClientsText => 'Loading clients...';

  @override
  String get loadingDashboard => 'Loading Dashboard...';

  @override
  String get loadingEarnings => 'Loading Earnings...';

  @override
  String get loadingEmployeesAndClients => 'Loading employees and clients...';

  @override
  String get loadingInvoiceDetails => 'Loading invoice details...';

  @override
  String loadingInvoiceMessage(String number) {
    return 'Loading invoice $number...';
  }

  @override
  String get loadingInvoices => 'Loading invoices...';

  @override
  String get loadingMessage => 'Loading...';

  @override
  String get loadingNdisItems => 'Loading NDIS items';

  @override
  String get loadingOverview => 'Loading Overview...';

  @override
  String get location => 'Location';

  @override
  String get locationNotSet => 'Location not set';

  @override
  String get locationUnavailable => 'Location unavailable';

  @override
  String get loginLink => 'Login';

  @override
  String get loginSubtitle => 'Sign in to continue';

  @override
  String get loginTitle => 'Login';

  @override
  String get loginWelcome => 'Welcome Back';

  @override
  String get logoutButton => 'Logout';

  @override
  String get logoutConfirmMessage => 'Are you sure you want to logout?';

  @override
  String get logoutConfirmTitle => 'Logout';

  @override
  String get logoutSubtitle => 'Sign out of your account';

  @override
  String get manageAndOptimizeDesc =>
      'Manage and optimize your service pricing';

  @override
  String get manageChecklistsTitle => 'Manage Checklists';

  @override
  String get managerApprovalMessage =>
      'All requests will be sent for a manager\'s approval';

  @override
  String get manageTraining => 'Manage Training';

  @override
  String get manageTrainingDesc => 'Create and update training modules';

  @override
  String get manageTrainingTitle => 'Manage Training';

  @override
  String get marInitial => 'Mar';

  @override
  String get markAllRead => 'Mark All Read';

  @override
  String get markAsCompletedButton => 'Mark as Completed';

  @override
  String get markAsPaid => 'Mark Paid';

  @override
  String markAsPaidConfirm(String invoiceNumber) {
    return 'Mark invoice $invoiceNumber as paid?';
  }

  @override
  String markAsPaidError(String invoiceNumber) {
    return 'Failed to mark invoice $invoiceNumber as paid.';
  }

  @override
  String markAsPaidSuccess(String invoiceNumber) {
    return 'Invoice $invoiceNumber marked as paid.';
  }

  @override
  String get markAsPaidTitle => 'Mark as Paid';

  @override
  String get markAsRead => 'Mark as read';

  @override
  String maximumPriceLabel(String price) {
    return 'Maximum: $price';
  }

  @override
  String get maxPrice => 'Max Price';

  @override
  String get maxPriceVariation => 'Max Price Variation';

  @override
  String get mayInitial => 'May';

  @override
  String get messageLabel => 'Message';

  @override
  String get metricHours => 'Hours';

  @override
  String get metricMargin => 'Margin';

  @override
  String get metricRate => 'Rate';

  @override
  String get metricRevenue => 'Revenue';

  @override
  String get mileageAdmin => 'Mileage Admin';

  @override
  String get mileageAdminDesc => 'Review & approve employee trips';

  @override
  String get mileageTracker => 'Mileage Insights';

  @override
  String get mileageTrackerDesc =>
      'Monitor your trips, calculate distance, and log reimbursable mileage.';

  @override
  String get minimumDuration => 'Minimum duration is 30 minutes';

  @override
  String get minimumDuration30 => 'Minimum appointment duration is 30 minutes';

  @override
  String get missingBaseRate => 'Missing Base Rate';

  @override
  String missingBaseRatesMessage(Object count, Object items) {
    return 'Base service rates are missing or using fallback for $count NDIS item(s): $items. Please add custom pricing or set price overrides.';
  }

  @override
  String get missingBaseRatesTitle => 'Missing Base Rates';

  @override
  String get missingClientIdError => 'Missing client ID for saving pricing';

  @override
  String get missingData => 'Missing Data';

  @override
  String get missingItemsDetected => 'Missing Base Rates Detected';

  @override
  String get missingItemsTitle => 'Missing Items';

  @override
  String get missingUserContext => 'Missing user context: userEmail';

  @override
  String get missingUserEmail => 'User email is missing. Cannot save pricing.';

  @override
  String get modifiedLabel => 'MODIFIED';

  @override
  String get moduleBadgeActions => 'Action Center';

  @override
  String get moduleBadgeBulk => 'Bulk Queue';

  @override
  String get moduleBadgeHistory => 'Change History';

  @override
  String get moduleBadgeNdis => 'NDIS Catalog';

  @override
  String get moduleBadgeOverview => 'Overview';

  @override
  String get moduleBadgeRates => 'Rate Coverage';

  @override
  String get moduleKeyInsightActionCenter =>
      'Central queue for pricing follow-ups';

  @override
  String get moduleKeyInsightAllRatesConfigured =>
      'All employee rates are configured';

  @override
  String moduleKeyInsightBacklog(String pending, String total) {
    return '$pending of $total items are pending updates';
  }

  @override
  String moduleKeyInsightBatchSuggestion(String batch) {
    return 'Suggested batch size: $batch';
  }

  @override
  String get moduleKeyInsightClearQueue => 'No pending actions in queue';

  @override
  String moduleKeyInsightCoverage(String custom, String total) {
    return '$custom/$total items with custom pricing';
  }

  @override
  String get moduleKeyInsightHealthy => 'Compliance signals are healthy';

  @override
  String moduleKeyInsightHistory(String count) {
    return '$count priced items are tracked in history';
  }

  @override
  String moduleKeyInsightMissingRates(String count) {
    return '$count employees still missing pay rates';
  }

  @override
  String moduleKeyInsightPendingActions(String count) {
    return '$count items need immediate action';
  }

  @override
  String moduleKeyInsightQuotable(String count) {
    return '$count quotable supports need tracked handling';
  }

  @override
  String moduleKeyInsightViolations(String count) {
    return '$count compliance issues need review';
  }

  @override
  String moduleLastUpdatedDays(String days) {
    return 'Last updated ${days}d ago';
  }

  @override
  String get moduleMetricActionableItems => 'Actionable Items';

  @override
  String get moduleMetricAvailableActions => 'Available Modules';

  @override
  String get moduleMetricAvgBaseRate => 'Avg Base Rate';

  @override
  String get moduleMetricBulkCandidates => 'Bulk Candidates';

  @override
  String get moduleMetricCatalogItems => 'Catalog Items';

  @override
  String get moduleMetricCompliance => 'Compliance';

  @override
  String get moduleMetricConfiguredRates => 'Configured Rates';

  @override
  String get moduleMetricCoverage => 'Coverage';

  @override
  String get moduleMetricCustomPrices => 'Custom Prices';

  @override
  String get moduleMetricRecommendedBatch => 'Recommended Batch';

  @override
  String get moduleMetricRevenue => 'Revenue';

  @override
  String get moduleMetricTrackedEntries => 'Insights Entries';

  @override
  String get moduleMetricWeeklyChanges => 'Weekly Changes';

  @override
  String get moduleNoDataYet => 'No data available yet';

  @override
  String get moduleNoTrackedChanges => 'No insights changes yet';

  @override
  String moduleRatesCoverage(String configured, String total) {
    return '$configured/$total rates configured';
  }

  @override
  String get moduleStatusHealthy => 'Healthy';

  @override
  String get moduleStatusIdle => 'Idle';

  @override
  String get moduleStatusNeedsAction => 'Needs Action';

  @override
  String get moduleStatusReady => 'Ready';

  @override
  String get moduleStatusRecentlyUpdated => 'Recently Updated';

  @override
  String get monitorPricingPerformance =>
      'Monitor your pricing performance and trends';

  @override
  String get monthDayYearExample => 'Example: 1/2/2025 → January 2, 2025';

  @override
  String get monthDayYearUs => 'Month/Day/Year (US)';

  @override
  String get monthlySummary => 'Monthly Summary';

  @override
  String get monthlyToggle => 'MONTHLY';

  @override
  String get moreButton => 'More';

  @override
  String get moreLabel => 'More';

  @override
  String get multiOrgRollupTitle => 'MULTI-ORG ROLLUP';

  @override
  String get myRequests => 'My Requests';

  @override
  String get naLabel => 'N/A';

  @override
  String get nameLabel => 'Name';

  @override
  String get ndisCapActionGoBack => 'Go back to adjust prices';

  @override
  String get ndisCapActionProceed => 'Proceed with invoice generation anyway';

  @override
  String get ndisCapActionTitle => 'What would you like to do?';

  @override
  String get ndisCapExceededMessage =>
      'The following items exceed NDIS price caps:';

  @override
  String get ndisCapExceededTitle => 'NDIS Price Cap Exceeded';

  @override
  String get ndisCapHighIntensity => 'High Intensity';

  @override
  String get ndisCapLabel => 'NDIS Cap';

  @override
  String get ndisCapStandard => 'Standard';

  @override
  String get ndisComplianceCheckSubtitle => 'Verify NDIS pricing compliance';

  @override
  String get ndisComplianceCheckTitle => 'NDIS Compliance Check';

  @override
  String get ndisCore => 'NDIS Core';

  @override
  String get ndisItemCardSemantics => 'NDIS item card';

  @override
  String get ndisItemCreatedSuccess => 'NDIS item created successfully!';

  @override
  String get ndisItemManagement => 'NDIS Item Management';

  @override
  String get ndisItemManagementTitle => 'NDIS Item Management';

  @override
  String get ndisItemRequired => 'NDIS Service Item is required';

  @override
  String get ndisItems => 'NDIS Items';

  @override
  String get ndisItemsCardSubtitle => 'item codes';

  @override
  String get ndisItemsCardTitle => 'NDIS Items';

  @override
  String ndisItemsCount(int count) {
    return '$count NDIS items';
  }

  @override
  String get ndisItemsOnlySubtitle => 'items and rates';

  @override
  String get ndisItemsOnlyTitle => 'NDIS Items Only';

  @override
  String ndisItemsStat(String count) {
    return '$count NDIS items';
  }

  @override
  String get ndisItemUpdatedSuccess => 'NDIS item updated successfully!';

  @override
  String get ndisLabel => 'NDIS';

  @override
  String get ndisPricing => 'NDIS Pricing';

  @override
  String get ndisPricingDesc => 'Manage NDIS rates and compliance';

  @override
  String get ndisPricingManagementSubtitle =>
      'Manage custom pricing for NDIS support items';

  @override
  String get ndisPricingManagementTitle => 'NDIS Pricing Management';

  @override
  String get ndisPricingSubtitle => 'Manage NDIS rates and compliance';

  @override
  String get ndisPricingTitle => 'NDIS Pricing';

  @override
  String get ndisRegistration => 'NDIS Registration';

  @override
  String get ndisServiceItemLabel => 'NDIS Service Item';

  @override
  String get ndisTab => 'NDIS';

  @override
  String get ndisTemplateDesc =>
      'Complete NDIS service items with codes and descriptions';

  @override
  String get ndisTemplateTitle => 'NDIS Items';

  @override
  String get netPay => 'Net Pay';

  @override
  String get newAction => 'New';

  @override
  String get newBadge => 'New';

  @override
  String get newBusiness => 'New Business';

  @override
  String get newBusinessTitle => 'New Business';

  @override
  String get newClientTitle => 'New Client';

  @override
  String get newPasswordHint => 'New Password';

  @override
  String get newPrice => 'New Price';

  @override
  String get newPricingItemAdded => 'New pricing item added';

  @override
  String get newRequest => 'New Request';

  @override
  String get newRequestTitle => 'New Request';

  @override
  String newThisMonthStat(String count) {
    return '$count new this month';
  }

  @override
  String get nextButton => 'Next';

  @override
  String get nextShiftCaps => 'NEXT SHIFT';

  @override
  String get nextWeek => 'Next week';

  @override
  String get nightShiftLabel => 'Night Shift';

  @override
  String get no => 'No';

  @override
  String get noActiveConnections => 'No active connections';

  @override
  String get noAppointments => 'No appointments';

  @override
  String get noAssignedClientsError =>
      'No assigned clients found. Please check your assignments.';

  @override
  String get noAssignmentData => 'No assignment data available';

  @override
  String noAssignmentFoundForClient(Object id, Object name) {
    return 'No assignment found for client $name ($id)';
  }

  @override
  String get noAssignmentsFound => 'No Assignments Found';

  @override
  String noAssignmentsFoundLog(String email) {
    return 'No assignments found for employee: $email';
  }

  @override
  String get noAssignmentsMessage =>
      'Assignments for this organization will appear here.';

  @override
  String get noAvailableEmployees => 'No Available Employees';

  @override
  String get noBankDetails => 'No bank details saved yet.';

  @override
  String get noBusinessesFoundSubtitle =>
      'Add your first business to get started';

  @override
  String get noBusinessesFoundTitle => 'No Businesses Found';

  @override
  String get noCareNotes => 'No care notes available';

  @override
  String get noCertificationsFound => 'No certifications found.';

  @override
  String get noCertificationsMessage =>
      'No certifications found.\nUpload one to get started.';

  @override
  String get noChangesToSave => 'No changes to save';

  @override
  String get noChecklistsFound => 'No checklists found.';

  @override
  String get noChecklistsMessage => 'No checklists available.';

  @override
  String get noClient => 'No Client';

  @override
  String get noClientAssignmentsForOverride =>
      'No client assignments with NDIS items available for price override.';

  @override
  String get noClientDataFound => 'No client data found';

  @override
  String get noClientDetailsFound => 'No client details found';

  @override
  String get noClientsAssigned => 'No clients assigned to this employee';

  @override
  String get noClientsAssignedText => 'No clients assigned to this employee';

  @override
  String get noClientsAvailable => 'There are no clients available to assign.';

  @override
  String get noClientsFound => 'No clients found';

  @override
  String get noClientsFoundDesc =>
      'No clients with assignments found in this organization.';

  @override
  String get noClientsFoundError => 'No clients found for this organization';

  @override
  String get noClientsFoundSubtitle => 'Add your first client to get started';

  @override
  String get noClientsFoundTitle => 'No Clients Found';

  @override
  String get noClientsProcessedError =>
      'No clients could be processed. Please check assignments and try again.';

  @override
  String get noClientsWithAssignmentsFound =>
      'No clients with assignments found';

  @override
  String get noData => 'No Data';

  @override
  String get noDataForChart => 'No data for chart';

  @override
  String get noDate => 'No date';

  @override
  String get noDescriptionAvailable => 'No description available';

  @override
  String get noEmployeesAvailable =>
      'There are no employees available to select for invoice generation.';

  @override
  String get noEmployeesAvailableDesc =>
      'There are no employees available to select for invoice generation.';

  @override
  String get noEmployeesFound => 'No Employees Found';

  @override
  String get noEmployeesFoundError =>
      'No employees found for this organization';

  @override
  String get noEmployeesYet => 'No employees available';

  @override
  String get noEmployeesSelected => 'No employees selected';

  @override
  String get noEmployeesSelectedCaps => 'NO EMPLOYEES SELECTED';

  @override
  String get noEmployeesSelectedText => 'No employees selected';

  @override
  String get noExpenseData => 'No Expense Data';

  @override
  String get noHistorySubtitle => 'No timesheet history found';

  @override
  String get noHistoryTitle => 'No History';

  @override
  String get noInvoiceableAppointments =>
      'No completed appointments to invoice';

  @override
  String get noInvoicesFound => 'No invoices found';

  @override
  String get noInvoicesGenerated => 'No invoices generated yet.';

  @override
  String get noInvoicesToSave => 'No invoices to save';

  @override
  String get noItemsFoundForClientDesc => 'No items found for this client.';

  @override
  String get noItemsToValidate => 'No items to validate';

  @override
  String get noMatchingItemsFoundCaps => 'NO MATCHING ITEMS FOUND';

  @override
  String get noMatchingItemsFoundNormal => 'No matching NDIS items found.';

  @override
  String get noMatchingRequests => 'No matching requests';

  @override
  String get noMatchingRequestsMessage => 'Try adjusting your filters.';

  @override
  String get noMatchingShifts => 'No matching shifts';

  @override
  String get noMatchingShiftsMessage => 'Try adjusting your search.';

  @override
  String get noModulesFound => 'No modules found.';

  @override
  String get noNdisItemsForOverride => 'No NDIS items found';

  @override
  String get noNdisItemsFound => 'No NDIS items found.';

  @override
  String get noNdisItemsFoundInAssignments =>
      'No NDIS items found in selected assignments.';

  @override
  String noNdisItemsFoundMatch(String query) {
    return 'No NDIS items found matching \"$query\"';
  }

  @override
  String get noNdisItemsLoadedCaps => 'NO NDIS ITEMS LOADED';

  @override
  String get noNdisItemsLoadedNormal => 'No NDIS items loaded.';

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get noOption => 'No';

  @override
  String get noOrganizationIdAvailable => 'No organization ID available';

  @override
  String get noPeriodSelected => 'No period selected (using default)';

  @override
  String get noPeriodSelectedText => 'No period selected (using default)';

  @override
  String get noPreferences => 'No preferences set';

  @override
  String get noPricingRatesFound => 'No pricing rates found';

  @override
  String get noRateLimitConfig => 'No rate limit configuration data';

  @override
  String get noRateLimitedUsers => 'No users are currently rate limited';

  @override
  String get noRecentExpenses => 'No recent expenses';

  @override
  String get noRequestsFound => 'No requests found';

  @override
  String get noRequestsFoundCaps => 'NO REQUESTS FOUND';

  @override
  String get noRequestsMessage => 'Create a new request to get started.';

  @override
  String get noRequestsToDisplay => 'No requests to display';

  @override
  String get noResultsFound => 'No results found';

  @override
  String get noResultsMessage => 'No items found matching your criteria.';

  @override
  String get noResultsTitle => 'NO RESULTS';

  @override
  String get normalUser => 'Normal User';

  @override
  String get normalUserDesc => 'Access basic invoice features';

  @override
  String get noSchedulesAdded => 'No schedules added yet';

  @override
  String get noSchedulesMessage =>
      'Create your first schedule to get started with assignment management';

  @override
  String get noSelectedEmployeesError =>
      'No selected employees found to generate invoices';

  @override
  String get noServiceRatesFoundSubtitle =>
      'Try adjusting your search criteria or add new service rates to get started.';

  @override
  String get noServiceRatesFoundTitle => 'No Service Rates Found';

  @override
  String get noShiftsScheduled => 'No Shifts Scheduled';

  @override
  String get noSubmittedTimesheets =>
      'No submitted timesheets awaiting approval';

  @override
  String get noSupportItemsFound => 'No support items found';

  @override
  String get noSupportItemsTitle => 'No support items';

  @override
  String get notAvailableLabel => 'N/A';

  @override
  String get noteHint => 'Type your note here...';

  @override
  String get noteLabel => 'Note';

  @override
  String get notes => 'Notes';

  @override
  String notesDetailLabel(String notes) {
    return 'Notes: $notes';
  }

  @override
  String get notesLabel => 'Notes';

  @override
  String get notesOptionalLabel => 'Notes (Optional)';

  @override
  String get nothingScheduledToday => 'Nothing scheduled today';

  @override
  String get notification => 'Notification';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsAndAlerts => 'Notifications & Alerts';

  @override
  String get notificationsDisabledMessage =>
      'Enable them in system settings to receive shift and invoice alerts.';

  @override
  String get notificationsDisabledTitle => 'Notifications are off';

  @override
  String get notificationsSubtitle => 'Manage notification preferences';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get noTeamMembersFound => 'No team members found';

  @override
  String get noTrainingModulesMessage => 'No training modules available.';

  @override
  String get notRegistered => 'NOT REGISTERED';

  @override
  String get highIntensityItemMismatch =>
      'This schedule is flagged high intensity — select a high-intensity NDIS item.';

  @override
  String get silAssignShiftsTooltip => 'Assign shifts via Schedule Assignment';

  @override
  String get silBadgeShort => 'SIL';

  @override
  String get silQuoteNoProperty => 'No property';

  @override
  String get silAddQuoteLine => 'Add support line';

  @override
  String get silRemoveQuoteLine => 'Remove support line';

  @override
  String get silSupportLine => 'Support line';

  @override
  String get silAddressLine1 => 'Street address';

  @override
  String get silAddressSuburb => 'Suburb';

  @override
  String get silAddressState => 'State';

  @override
  String get silAddressPostcode => 'Postcode';

  @override
  String get silAmendRoCTooltip => 'Amend supports';

  @override
  String get silAmendRoCTitle => 'Amend roster of care';

  @override
  String get silAmendNote => 'Reason for the amendment';

  @override
  String get silAmendNoteRequired =>
      'A change note is required for the amendment history.';

  @override
  String get silAmendDone => 'Roster of care amended.';

  @override
  String get silQuotesSectionTitle => 'Your SIL quotes';

  @override
  String get silSignQuote => 'Sign';

  @override
  String get silSignQuoteTitle => 'Sign your SIL quote';

  @override
  String get silSignatoryName => 'Signatory Name *';

  @override
  String get silSignatoryRole => 'Signatory Role';

  @override
  String get silTypedSignature => 'Type your name';

  @override
  String get silSignConsent =>
      'I agree to these supports and the service agreement terms.';

  @override
  String get silSignDone => 'Quote signed. Your service agreement is active.';

  @override
  String get silSignFailed => 'Could not sign the quote. Try again.';

  @override
  String silQuoteSignedBy(Object name) {
    return 'Signed by $name';
  }

  @override
  String get silRatioRulesTitle => 'Ratio rules';

  @override
  String get silRatioRulesDesc => 'Staffing guardrails per shift type';

  @override
  String get silRatioRuleNew => 'New ratio rule';

  @override
  String get silRatioRuleName => 'Rule name';

  @override
  String get silRatioShiftType => 'Shift type';

  @override
  String get silRatioStaff => 'Staff';

  @override
  String get silRatioParticipants => 'Participants';

  @override
  String get silRatioPer => 'staff per';

  @override
  String get silRatioMinParticipants => 'Min participants';

  @override
  String get silRatioMaxParticipants => 'Max participants';

  @override
  String get silRatioMaxParticipantsHint => '0 = unbounded';

  @override
  String get silRatioAppliesTo => 'Applies to';

  @override
  String get silRatioProperties => 'Properties';

  @override
  String get silRatioDesignCategories => 'SIL design categories';

  @override
  String get silRatioActive => 'Active';

  @override
  String get silRatioEmpty => 'No ratio rules yet. Add one to guard staffing.';

  @override
  String get silRatioCreated => 'Ratio rule created.';

  @override
  String get silRatioUpdated => 'Ratio rule updated.';

  @override
  String get silRatioDeactivated => 'Ratio rule deactivated.';

  @override
  String get silRatioAny => 'Any (all properties)';

  @override
  String get silTabRatioRules => 'Ratios';

  @override
  String get silRatioRuleEdit => 'Edit ratio rule';

  @override
  String get silActionFailed => 'Action failed. Try again.';

  @override
  String get silEmailClientAction => 'Email client';

  @override
  String get silEmailClientConfirm =>
      'Send this quote to the client\'s email address using the organisation\'s Email Settings account?';

  @override
  String silEmailClientSent(Object to) {
    return 'Quote emailed to $to.';
  }

  @override
  String get ndisStatusApplying => 'Application in progress';

  @override
  String get notSet => 'Not set';

  @override
  String get notSetLabel => 'Not Set';

  @override
  String get notStartedStatus => 'Not Started';

  @override
  String get noUnassignedShifts => 'No unassigned shifts';

  @override
  String get noUpcomingAppointments => 'NO UPCOMING APPOINTMENTS';

  @override
  String get noUpcomingShifts => 'No upcoming shifts';

  @override
  String get noUpcomingShiftsMessage =>
      'You have no upcoming shifts scheduled.';

  @override
  String get noValidClientsError =>
      'No valid clients found for invoice generation';

  @override
  String get noValidRelationshipsError =>
      'No valid employee-client relationships found';

  @override
  String get novInitial => 'Nov';

  @override
  String get noVisitHistory => 'No previous visits with this client';

  @override
  String get now => 'Now';

  @override
  String get octInitial => 'Oct';

  @override
  String get off => 'Off';

  @override
  String get offlineBannerMessage =>
      'You are offline. Changes will sync when connected.';

  @override
  String get offlineActionBlocked =>
      'You are offline. Reconnect to perform this action.';

  @override
  String get offlineStatus => 'STATUS: OFFLINE';

  @override
  String get offlineSyncTitle => 'OFFLINE SYNC';

  @override
  String get ok => 'OK';

  @override
  String get okButton => 'OK';

  @override
  String get okLabel => 'OK';

  @override
  String get oldPrice => 'Old Price';

  @override
  String get on => 'On';

  @override
  String get oneClickGenerationTitle => 'ONE-CLICK GENERATION';

  @override
  String get oneClickInvoiceGeneration => 'One-Click Invoice Generation';

  @override
  String get oopsTitle => 'Oops!';

  @override
  String get open => 'OPEN';

  @override
  String get openDashboard => 'Open Dashboard';

  @override
  String get openHub => 'OPEN HUB';

  @override
  String get openingCustomReportBuilder => 'Opening custom report builder...';

  @override
  String get openMap => 'Open Map';

  @override
  String get openPricingManagement => 'Open Pricing Management';

  @override
  String get openSystemSettings => 'Open Settings';

  @override
  String get openWith => 'Open with';

  @override
  String get operationHistoryDesc => 'View history of all bulk operations';

  @override
  String get operationHistoryTitle => 'Operation History';

  @override
  String get optional => 'Optional';

  @override
  String optionalDocumentSuffix(String document) {
    return '$document (Optional)';
  }

  @override
  String get uploaded => 'Uploaded';

  @override
  String get tapToUpload => 'Tap to upload';

  @override
  String get uploadFailed => 'We could not upload that document. Try again.';

  @override
  String get deleteFailed => 'We could not delete that document. Try again.';

  @override
  String missingRequiredDocuments(String documents) {
    return 'Upload these required documents before continuing:\n- $documents';
  }

  @override
  String get documentDeleteConfirmTitle => 'Remove document?';

  @override
  String documentDeleteConfirmBody(String document) {
    return '$document will be removed from this application. You can upload it again later.';
  }

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get optionCustom => 'Custom';

  @override
  String get optionGstExclusive => 'GST Exclusive';

  @override
  String get optionGstInclusive => 'GST Inclusive';

  @override
  String get optionHybrid => 'Hybrid';

  @override
  String get optionNdisStandard => 'NDIS Standard';

  @override
  String get optionNearestCent => 'Round to nearest cent';

  @override
  String get optionNoRounding => 'No rounding';

  @override
  String get optionRoundDown => 'Round down';

  @override
  String get optionRoundUp => 'Round up';

  @override
  String get or => 'or';

  @override
  String get organization => 'Organization';

  @override
  String get organizationCode => 'Organization Code';

  @override
  String get organizationCodeHint => 'Organization Code';

  @override
  String organizationCodeParam(String code) {
    return 'Organization Code: $code';
  }

  @override
  String get organizationCodeRequired => 'Please enter organization code';

  @override
  String get organizationDetails => 'Organization Details';

  @override
  String get organizationEmailLabel => 'Organization Email';

  @override
  String get organizationFallback => 'Organization';

  @override
  String get organizationFallbackBaseRate => 'Organization Fallback Base Rate';

  @override
  String get organizationFallbackDesc =>
      'Used when no client or organization-specific price exists.';

  @override
  String get organizationIdNotAvailable => 'Organization ID not available';

  @override
  String get organizationIdRequiredError =>
      'Cannot save invoices: organizationId is null or empty';

  @override
  String get organizationLabel => 'Organization';

  @override
  String get organizationManagement => 'Organization Management';

  @override
  String get organizationNameHint => 'Organization Name';

  @override
  String get organizationNameRequired => 'Please enter organization name';

  @override
  String get organizationVerificationNeedsEmailMessage =>
      'No dedicated organization email is set yet. Add an organization contact email in Edit Details to enable separate organization verification.';

  @override
  String organizationVerificationPendingMessage(Object email) {
    return 'Send a verification email to confirm $email as the public organization address.';
  }

  @override
  String get organizationVerificationPendingTitle =>
      'ORGANIZATION VERIFICATION PENDING';

  @override
  String get organizationVerificationSentFailure =>
      'Failed to send organization verification email.';

  @override
  String organizationVerificationSentMessage(Object email, Object date) {
    return 'A verification email was already sent to $email on $date. Use resend if it did not arrive.';
  }

  @override
  String get organizationVerificationSentSuccess =>
      'Organization verification email sent.';

  @override
  String organizationVerificationVerifiedMessage(Object email) {
    return 'This organization email is verified and can be used as the public contact address: $email.';
  }

  @override
  String get organizationVerifiedTitle => 'ORGANIZATION VERIFIED';

  @override
  String get organizationRate => 'Organization Rate';

  @override
  String get organizationSaved => 'Organization details saved';

  @override
  String get organizationSection => 'Organization';

  @override
  String get organizationSetupSection => 'Organization Setup';

  @override
  String get organizationWidePricing => 'Organization-Wide Pricing';

  @override
  String get orgContextMissingError =>
      'Organization context missing. Cannot open Pricing Settings.';

  @override
  String get orgIdNotAvailable => 'Organization ID not available';

  @override
  String get orgWideRateLabel => 'Organization-Wide Rate';

  @override
  String get orSignupLink => 'Or use this link to signup directly:';

  @override
  String get ownerAdminEmailLabel => 'Owner / Admin Email';

  @override
  String get other => 'Other';

  @override
  String get otLabel => 'OT';

  @override
  String get overallScore => 'OVERALL SCORE';

  @override
  String get overCapLabel => 'Over cap';

  @override
  String get overdue => 'Overdue';

  @override
  String get overridePriceLabel => 'Override Price';

  @override
  String get overtime => 'Overtime';

  @override
  String get overtimeAfter2hLabel => 'After 2 Hours (200%)';

  @override
  String get overtimeFirst2h => 'Overtime (First 2h)';

  @override
  String get overtimeFirst2hLabel => 'First 2 Hours (150%)';

  @override
  String get overtimeOver2h => 'Overtime (>2h)';

  @override
  String get overtimeSection => 'Overtime (Total Hourly)';

  @override
  String get ownerToolsSection => 'Owner Tools';

  @override
  String get paid => 'Paid';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordMinLength =>
      'Password must be at least 8 characters, with an uppercase letter, a number, and a special character';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get passwordUpdatedSuccess => 'Password updated successfully!';

  @override
  String get passwordUpdateFailed => 'Updating password Failed!';

  @override
  String get past => 'Past';

  @override
  String get payHistoryTitle => 'PAY HISTORY';

  @override
  String get paymentStatusLabel => 'Payment Status';

  @override
  String get payPointLabel => 'Pay Point';

  @override
  String get payRatesUpdatedSuccess => 'Pay rates updated successfully';

  @override
  String payRateTitle(String rate, String unit) {
    return 'PAY RATE: $rate/$unit';
  }

  @override
  String get payTypeLabel => 'Pay Type';

  @override
  String get pdfDocumentLabel => 'PDF Document';

  @override
  String get pdfGeneratedTapToView =>
      'Invoice PDF generated! Tap again to view.';

  @override
  String get pdfGeneratingLines => 'Generating invoice lines...';

  @override
  String get pdfGenerationFailed => 'Failed to generate invoice PDF';

  @override
  String get pdfHolidaysUnavailable =>
      'Could not fetch holiday data. Proceeding without it.';

  @override
  String get pdfInitFailed =>
      'Couldn\'t start invoice generation. Please try again.';

  @override
  String pdfLinesGenerated(String count) {
    return '$count line item(s) generated. Review and proceed.';
  }

  @override
  String get pdfLoadError => 'Failed to load invoice PDF';

  @override
  String get pdfNoFile => 'PDF generation failed or yielded no file.';

  @override
  String get pdfNoLineItems => 'No line items available to generate PDF.';

  @override
  String pdfRegeneratedMessage(String number) {
    return 'PDF regenerated for invoice $number';
  }

  @override
  String get pdfSetupFailed =>
      'Couldn\'t set up the invoice. Please try again.';

  @override
  String get pdfShiftsFailed => 'Couldn\'t process shifts. Please try again.';

  @override
  String pdfViewError(String error) {
    return 'Error viewing invoice: $error';
  }

  @override
  String get penaltyRatesSection => 'Penalty Rates (Total Hourly)';

  @override
  String get pending => 'Pending';

  @override
  String get pendingApproval => 'Pending Approval';

  @override
  String get pendingApprovalFilter => 'Pending Approval';

  @override
  String pendingOperations(int count) {
    return '$count pending operations';
  }

  @override
  String pendingOpsStat(String count) {
    return '$count pending operations';
  }

  @override
  String get pendingTab => 'PENDING';

  @override
  String get pendingUpdates => 'Pending Updates';

  @override
  String get pendingUpdatesLabel => 'Pending Updates';

  @override
  String get pendingUpdatesStat => 'Pending Updates';

  @override
  String get pendingUpdatesSubtitle => 'vs last quarter';

  @override
  String get pendingUploads => 'PENDING UPLOADS';

  @override
  String get perAnnumLabel => 'Per Annum';

  @override
  String get percentage => 'Percentage';

  @override
  String percentageOfTotalStat(String percentage) {
    return '$percentage% of total';
  }

  @override
  String get perHour => 'Per Hour';

  @override
  String get perHourLabel => 'Per Hour';

  @override
  String get perHourSuffix => '/hr';

  @override
  String get periodExceedsLimitError =>
      'Selected period cannot exceed 3 months';

  @override
  String get permanentLabel => 'Permanent';

  @override
  String get permissionCamera =>
      'Camera access is required to scan receipts for your organization\'s expenses.';

  @override
  String get permissionRequired => 'PERMISSION REQUIRED';

  @override
  String get permissionStorage => 'Storage access is required to save files.';

  @override
  String get permissionsUpdated => 'Permissions Updated Successfully';

  @override
  String get persistenceConfirmationFailed => 'Persistence confirmation failed';

  @override
  String get personalCareAssistance => 'Personal Care Assistance';

  @override
  String get personalDetailsAndContact =>
      'Personal details and contact information';

  @override
  String get personalInfoSection => 'Personal Information';

  @override
  String perUnit(String unit) {
    return 'per $unit';
  }

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get phoneRequired => 'Please enter phone number';

  @override
  String get photo => 'Photo';

  @override
  String get photoTipsSubtitle =>
      'A great photo builds trust and makes your profile stand out.';

  @override
  String get photoUploadedSuccessfully => 'Photo uploaded successfully';

  @override
  String get pieChart => 'Pie Chart';

  @override
  String get pleaseEnterCustomPrice => 'Please enter a custom price to proceed';

  @override
  String get pleaseEnterPrice => 'Please enter a price';

  @override
  String get pleaseSelectJob => 'Please select a job';

  @override
  String get pleaseSelectLeaveType => 'Please select a leave type';

  @override
  String get postcodeLabel => 'POSTCODE';

  @override
  String preflightError(Object error) {
    return 'Error during rate check: $error';
  }

  @override
  String preflightMissingRates(Object count, Object items) {
    return 'Base service rates are missing or using fallback for $count NDIS item(s): $items. Please add custom pricing or set price overrides.';
  }

  @override
  String get preflightNoNdisItems =>
      'No NDIS items found in selected assignments.';

  @override
  String get preflightRefreshing => 'Refreshing pricing…';

  @override
  String get preflightSuccess =>
      'All selected NDIS items have configured base service rates.';

  @override
  String get previousWeek => 'Previous week';

  @override
  String get priceAdjustmentSubtitle => 'Apply percentage increases/decreases';

  @override
  String get priceAdjustmentTitle => 'Price Adjustment';

  @override
  String get priceAnalyticsSubtitle => 'View pricing trends and insights';

  @override
  String get priceAnalyticsTitle => 'Price Analytics';

  @override
  String get priceDecreases => 'Price Decreases';

  @override
  String priceDisplay(String symbol, String price) {
    return '$symbol$price';
  }

  @override
  String get priceExceedsCap => 'Price exceeds NDIS cap';

  @override
  String get priceFieldLabel => 'Price (e.g., 65.17)';

  @override
  String get priceHistory => 'Price History';

  @override
  String get priceHistoryClearedConfirm =>
      'Are you sure you want to clear all price history data? This action cannot be undone.';

  @override
  String get priceHistoryClearedSuccess => 'Price history cleared';

  @override
  String get priceHistoryClearedTitle => 'Clear Price History';

  @override
  String get priceHistoryDesc => 'Monitor pricing changes over time';

  @override
  String get priceHistoryRetention => 'Price History Retention (days)';

  @override
  String get priceHistorySubtitle => 'Monitor pricing changes over time';

  @override
  String get priceHistorySubtitleLabel => 'View rate changes';

  @override
  String get priceHistoryTitle => 'Price History';

  @override
  String get priceIncreases => 'Price Increases';

  @override
  String get priceOverride => 'Price Override';

  @override
  String priceOverrideApplied(Object count) {
    return '$count price override(s) applied';
  }

  @override
  String priceOverridesAppliedMessage(int count) {
    return 'Price overrides applied for $count item(s)';
  }

  @override
  String get priceOverrideSubtitle =>
      'Review and adjust pricing for NDIS items before generating invoices.';

  @override
  String get priceOverrideTitle => 'PRICE OVERRIDE';

  @override
  String get priceRange => 'Price Range';

  @override
  String get priceSourceCustom => 'Custom Price';

  @override
  String get priceSourceManual => 'Manual override';

  @override
  String get priceSourceMissing => 'Missing pricing';

  @override
  String get priceSourceNdis => 'NDIS Price';

  @override
  String get priceSourceUnknown => 'Unknown source';

  @override
  String get priceTrendsTitle => 'Price Trends';

  @override
  String get priceUnusuallyHigh => 'Price unusually high';

  @override
  String get priceUpdatesCardSubtitle => 'bulk adjustments';

  @override
  String get priceUpdatesCardTitle => 'Price Updates';

  @override
  String get pricing => 'Pricing';

  @override
  String get pricingAnalytics => 'Pricing Analytics';

  @override
  String get pricingAnalyticsSubtitle => 'Analyze pricing performance';

  @override
  String get pricingAnalyticsTitle => 'Pricing Analytics';

  @override
  String get pricingConfiguration => 'Pricing Configuration';

  @override
  String get pricingConfigurationTitle => 'Pricing Configuration';

  @override
  String get pricingDashboardSubtitle => 'Manage your organization\'s pricing';

  @override
  String get pricingDashboardTitle => 'PRICING DASHBOARD';

  @override
  String get pricingFilterAll => 'All';

  @override
  String get pricingFilterCustom => 'Custom Pricing';

  @override
  String get pricingFilterHighIntensity => 'High Intensity';

  @override
  String get pricingFilterStandard => 'Standard Pricing';

  @override
  String pricingInfoBanner(String state) {
    return 'Pricing shown for Standard rates in $state. Custom pricing will override standard rates for your organization.';
  }

  @override
  String pricingInfoMessage(Object intensity, Object state) {
    return 'Pricing shown for $intensity rates in $state. Tap the price icon to set custom pricing.';
  }

  @override
  String get pricingInfoTitle => 'PRICING INFO';

  @override
  String get pricingInsightsSubtitle => 'Pricing insights';

  @override
  String get pricingManagement => 'Pricing Management';

  @override
  String get pricingManagementDesc =>
      'Manage and optimize your service pricing across different regions and categories';

  @override
  String get pricingManagementTitle => 'Pricing Management';

  @override
  String get pricingModel => 'Pricing Model';

  @override
  String get pricingModules => 'Pricing Modules';

  @override
  String get pricingModulesTitle => 'Pricing Modules';

  @override
  String get pricingOverviewSubtitle =>
      'Comprehensive pricing management and analytics dashboard';

  @override
  String get pricingOverviewTitle => 'Pricing Overview';

  @override
  String get pricingParameters => 'Pricing Parameters';

  @override
  String get pricingRuleDeleted => 'Pricing rule deleted';

  @override
  String get pricingRulesTab => 'Pricing Rules';

  @override
  String get pricingRulesTitle => 'Pricing Rules';

  @override
  String get pricingScopeLabel => 'Pricing Scope';

  @override
  String get pricingSettingsTooltip => 'Pricing Settings';

  @override
  String get pricingSourceClientSpecific => 'Client Specific';

  @override
  String get pricingSourceFallback => 'Fallback';

  @override
  String get pricingSourceTooltip => 'Pricing source for this item';

  @override
  String get pricingTrendsByCategory => 'Pricing Trends by Category';

  @override
  String get pricingTypeFixed => 'Fixed';

  @override
  String get pricingUpdateMessage =>
      'Here\'s what\'s happening with your pricing today.';

  @override
  String get pricingValidation => 'Pricing Validation';

  @override
  String get pricingValidationTitle => 'Pricing Validation';

  @override
  String get primaryAccount => 'PRIMARY ACCOUNT';

  @override
  String get proceedButton => 'Proceed';

  @override
  String get processedLabel => 'Processed';

  @override
  String get processingAssignment => 'Processing assignment...';

  @override
  String processingEmployeeStep(String name) {
    return 'Processing employee: $name';
  }

  @override
  String get processingImportMsg => 'Processing import...';

  @override
  String get profilePhoto => 'Profile Photo';

  @override
  String get profileSettings => 'Profile Settings';

  @override
  String get profileSettingsSubtitle => 'Update your personal information';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profitMargin => 'Profit Margin';

  @override
  String get projectedMonthlyStat => 'projected monthly';

  @override
  String get projectedPayUpcoming => 'PROJECTED PAY (UPCOMING)';

  @override
  String get providerNamePlaceholder => 'Provider Name';

  @override
  String get publicHoliday => 'Public Holiday';

  @override
  String get publicHolidayPenaltyLabel => 'Public Holiday (250%)';

  @override
  String get publicHolidayRate => 'Public Holiday Rate';

  @override
  String get pushNotification => 'Push Notification';

  @override
  String get quickActions => 'Quick Actions';

  @override
  String get quickActionsDesc => 'Frequently used pricing tools';

  @override
  String get quickActionsSubtitle => 'Frequently used pricing tools';

  @override
  String get quickActionsTitle => 'Quick Actions';

  @override
  String get quickCaptureTitle => 'QUICK CAPTURE';

  @override
  String get quickInsights => 'Quick Insights';

  @override
  String rateBelowAwardWarning(String minRate) {
    return 'Rate is below Award minimum ($minRate)';
  }

  @override
  String get rateColumn => 'Rate';

  @override
  String get rateConsistency => 'Rate Consistency';

  @override
  String get rateDeletedSuccess => 'Rate deleted successfully';

  @override
  String get rateHistoryContent => 'Rate History Content';

  @override
  String get rateHistoryTab => 'Rate History';

  @override
  String get rateLimit => 'Rate Limit';

  @override
  String get rateLimitedUsers => 'Rate-limited Users (by IP)';

  @override
  String rateLimitResetFor(String ip) {
    return 'Rate limit reset for $ip';
  }

  @override
  String get ratesTemplateDesc => 'Pricing rates for all service categories';

  @override
  String get ratesTemplateTitle => 'Service Rates';

  @override
  String get ratesUnit => 'rates';

  @override
  String get rateUpdatedActivity => 'Rate updated';

  @override
  String get readyToGenerateInvoice => 'Ready to generate invoice';

  @override
  String get readyToGenerateInvoiceText => 'Ready to generate invoice';

  @override
  String get realTimeTooltip => 'Real-time';

  @override
  String get reasonHint => 'Reason for leave...';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get reasonOptionalLabel => 'REASON (OPTIONAL)';

  @override
  String receiptDetected(String amount, String category) {
    return 'We detected: \$$amount - $category';
  }

  @override
  String get receiptScanned => 'Receipt Scanned!';

  @override
  String get recentActivity => 'Recent Activity';

  @override
  String get recentExpenses => 'Recent Expenses';

  @override
  String get recentExpensesCaps => 'RECENT EXPENSES';

  @override
  String recentFailedAttempts(String count) {
    return '$count recent failed attempts';
  }

  @override
  String get recheckRates => 'Re-check Rates';

  @override
  String get recordsUnit => 'records';

  @override
  String get recurring => 'Recurring';

  @override
  String get recurringExpense => 'Recurring Expense';

  @override
  String get refreshAction => 'Refresh';

  @override
  String get refreshingPricingMessage => 'Refreshing pricing…';

  @override
  String get region => 'Region';

  @override
  String get regionalDataSubtitle => 'pricing variations';

  @override
  String get regionalDataTitle => 'Regional Data';

  @override
  String get regionalRatesCardSubtitle => 'pricing variations';

  @override
  String get regionalRatesCardTitle => 'Regional Rates';

  @override
  String get regionalTemplateDesc => 'Location-based pricing variations';

  @override
  String get regionalTemplateTitle => 'Regional Rates';

  @override
  String get regionalUpdatesSubtitle => 'Update rates for specific regions';

  @override
  String get regionalUpdatesTitle => 'Regional Updates';

  @override
  String get regionLabel => 'Region';

  @override
  String get regionsUnit => 'regions';

  @override
  String get registeredProvider => 'Registered Provider';

  @override
  String get registrationNumberEnter => 'Enter registration number';

  @override
  String get registrationNumberLabel => 'REGISTRATION NUMBER';

  @override
  String get regularLabel => 'Regular';

  @override
  String get rejectAction => 'Reject';

  @override
  String get reloadAllTooltip => 'Reload All';

  @override
  String get rememberPassword => 'Remember your password?';

  @override
  String get removeCustomPricingTooltip => 'Remove custom pricing';

  @override
  String get reportGeneratedActivity => 'Report generated';

  @override
  String get reports => 'Reports';

  @override
  String get reportsTabTitle => 'REPORTS TAB';

  @override
  String get requestApprovalInfo =>
      'All requests will be sent for a manager\'s approval';

  @override
  String get requestedInvoiceNotFound =>
      'The requested invoice could not be found.';

  @override
  String requestError(String error) {
    return 'Error: $error';
  }

  @override
  String get requestFailed => 'Request failed';

  @override
  String get requestsDashboard => 'Requests Dashboard';

  @override
  String get requestsDashboardDesc => 'Manage time-off and shift requests';

  @override
  String get requestsDashboardTitle => 'REQUESTS DASHBOARD';

  @override
  String get requestSent => 'Request sent';

  @override
  String get requestSentMessage => 'Your request has been sent for approval';

  @override
  String get requestsLabel => 'Requests';

  @override
  String requestsPerMinutes(String max, String minutes) {
    return '$max requests per $minutes minutes';
  }

  @override
  String get requestsTitle => 'Requests';

  @override
  String get requestTypeShift => 'Shift';

  @override
  String get requestTypeShiftExchange => 'Shift Exchange';

  @override
  String get requestTypeTimeOff => 'Time Off';

  @override
  String get requireApproval => 'Require Approval for Changes';

  @override
  String get requireApprovalDesc =>
      'Require manager approval for price changes';

  @override
  String get requireClientRates => 'Require client-specific base rates';

  @override
  String get required => 'Required';

  @override
  String get requiredField => 'Required';

  @override
  String get requiredValidation => 'Required';

  @override
  String get requiresAttention => 'Requires Attention';

  @override
  String get resend => 'Resend';

  @override
  String get resendVerification => 'Resend Verification';

  @override
  String get emailVerificationRequiredTitle => 'Email verification required';

  @override
  String emailVerificationSentTo(String email) {
    return 'We sent a verification link to $email. Please open your inbox and verify your account before signing in.';
  }

  @override
  String get emailVerificationPrompt =>
      'Please verify your email address before signing in. Check your inbox for a verification link.';

  @override
  String get gotItButton => 'Got it';

  @override
  String get resendEmailButton => 'Resend email';

  @override
  String get getSupportButton => 'Get support';

  @override
  String get reset => 'Reset';

  @override
  String get resetAll => 'Reset All';

  @override
  String get resetConfiguration => 'Reset Configuration';

  @override
  String get resetConfigurationConfirm =>
      'Are you sure you want to reset all settings to their default values? This action cannot be undone.';

  @override
  String get resetConfigurationTitle => 'Reset Configuration';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get resetPasswordDesc =>
      'Create a new secure password for your account';

  @override
  String get resetPriceTooltip => 'Reset Price';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get resetToDefaultsDesc => 'Reset all settings to default values';

  @override
  String get resetToDefaultsTooltip => 'Reset to Defaults';

  @override
  String resolutionRateStat(String percentage) {
    return '$percentage% resolution rate';
  }

  @override
  String get resolve => 'Resolve';

  @override
  String get resolveAction => 'Resolve';

  @override
  String get resolvedData => 'Resolved';

  @override
  String get restrictedOwnerOnly => 'Restricted: Owner access only';

  @override
  String get retake => 'RETAKE';

  @override
  String get retryButton => 'Retry';

  @override
  String get revenueAnalysis => 'Revenue Analysis';

  @override
  String get revenueBreakdown => 'Revenue Breakdown';

  @override
  String get revenueByCategoryTitle => 'Revenue by Service Category';

  @override
  String get revenueByPeriod => 'Revenue by Period';

  @override
  String get revenueByPeriodChartDesc =>
      'Revenue comparison over different time periods';

  @override
  String get revenueByPeriodTitle => 'Revenue by Period';

  @override
  String get revenueByServiceCategory => 'Revenue by Service Category';

  @override
  String get revenueCaps => 'REVENUE';

  @override
  String get revenueCategoryChartDesc =>
      'Revenue breakdown by service category';

  @override
  String revenueInsightLabel(String percentage) {
    return '• Revenue increased by $percentage% compared to last period';
  }

  @override
  String get revenueStat => 'Revenue';

  @override
  String get revenueTrend => 'Revenue Trend';

  @override
  String get revenueTrendChartDesc =>
      'Displays the revenue trend over the selected period';

  @override
  String get revenueTrendTitle => 'Revenue Trend';

  @override
  String get reviewAndOverridePrices => 'Review and Override Prices';

  @override
  String get reviewButton => 'Review';

  @override
  String get reviewedByLabel => 'Reviewed by';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleEmployee => 'Employee';

  @override
  String get roleManagementTitle => 'ROLE MANAGEMENT';

  @override
  String get roundingMethod => 'Rounding Method';

  @override
  String get ruleGeographicLoadingDescription =>
      'Applies geographic loading based on service location';

  @override
  String get ruleGeographicLoadingName => 'Geographic Loading Rules';

  @override
  String get ruleMinimumRateValidationDescription =>
      'Validates minimum hourly rates for different service types';

  @override
  String get ruleMinimumRateValidationName => 'Minimum Rate Validation';

  @override
  String get ruleNdisPriceCapValidationDescription =>
      'Ensures prices do not exceed NDIS price guide limits';

  @override
  String get ruleNdisPriceCapValidationName => 'NDIS Price Cap Validation';

  @override
  String get ruleNeverSync => 'Never';

  @override
  String get rulePerformanceReport => 'Rule Performance Report';

  @override
  String get rulePerformanceReportDesc =>
      'Performance metrics for all validation rules';

  @override
  String get rulePriorityHigh => 'High';

  @override
  String get rulePriorityLow => 'Low';

  @override
  String get rulePriorityMedium => 'Medium';

  @override
  String get ruleStatusConnected => 'Connected';

  @override
  String get ruleStatusDisconnected => 'Disconnected';

  @override
  String get runningValidationRule => 'Running validation rule...';

  @override
  String get runNow => 'Run Now';

  @override
  String get runNowAction => 'Run Now';

  @override
  String get salaryLabel => 'Salary';

  @override
  String get saturdayPenaltyLabel => 'Saturday (150%)';

  @override
  String get saturdayRate => 'Saturday Rate';

  @override
  String get save => 'Save';

  @override
  String get saveButton => 'Save';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get saveChangesCaps => 'SAVE CHANGES';

  @override
  String get saveCustomPriceAction => 'Save Custom Price';

  @override
  String savedCustomPrices(Object count) {
    return 'Successfully saved $count custom prices';
  }

  @override
  String get saveFailed => 'Save failed';

  @override
  String get saveProgressButton => 'Save Progress';

  @override
  String get saveRatesAction => 'Save Rates';

  @override
  String scanToJoin(String name) {
    return 'Scan to join $name';
  }

  @override
  String get scheduleAssignmentTitle => 'Schedule Assignment';

  @override
  String get scheduleConfiguration => 'Schedule Configuration';

  @override
  String get scheduleConfigurationSubtitle =>
      'Set the date, time, and other details';

  @override
  String get scheduleDataInconsistent =>
      'Schedule data is inconsistent. Please refresh and try again.';

  @override
  String get scheduleDetails => 'Schedule Details';

  @override
  String get scheduledSuffix => 'scheduled';

  @override
  String scheduleError(String number, String error) {
    return 'Schedule $number: $error';
  }

  @override
  String get scheduleLabel => 'Schedule';

  @override
  String get scheduleTitle => 'Schedule';

  @override
  String get search => 'Search';

  @override
  String get searchByItemNameOrCode => 'Search by item name or code...';

  @override
  String get searchClientsHint => 'Search clients...';

  @override
  String get searchEmployeesHint => 'Search employees...';

  @override
  String get searchHistory => 'Search History...';

  @override
  String get searchHistoryHint => 'Search price history...';

  @override
  String get searchInvoices => 'Search Invoices';

  @override
  String get searchItems => 'Search NDIS items...';

  @override
  String get searchItemsHint => 'Enter item number or name';

  @override
  String get searchNdisPlaceholderCaps =>
      'SEARCH BY ITEM NUMBER OR DESCRIPTION';

  @override
  String get searchNdisPlaceholderNormal =>
      'Search by Item Number or Description';

  @override
  String get searchPricingRulesHint => 'Search pricing rules...';

  @override
  String get searchRequestsHint => 'Search requests...';

  @override
  String get searchServiceRatesHint => 'Search service rates...';

  @override
  String get searchShiftsHint => 'Search by employee or client...';

  @override
  String get searchTimesheetsHint => 'Search by client email...';

  @override
  String get searchValidationHint => 'Search validation results...';

  @override
  String get securedWith256Bit => 'Secured with 256-bit SSL encryption';

  @override
  String get security => 'Security';

  @override
  String get securityDashboard => 'Security Dashboard';

  @override
  String get securityDashboardSubtitle => 'API usage and security metrics';

  @override
  String get securitySection => 'Security';

  @override
  String get securityStatus => 'Security Status';

  @override
  String get selectAll => 'Select All';

  @override
  String get selectBankDetails => 'Select which bank details to display';

  @override
  String get selectClientPrompt => 'Select a client';

  @override
  String get selectClientsHeader => 'SELECT CLIENTS';

  @override
  String get selectClientToViewPricing => 'Select a client to view pricing';

  @override
  String get selectDate => 'Select Date';

  @override
  String get selectDateRange => 'Select Date Range';

  @override
  String get selectDateRangeLabel => 'Select Date Range';

  @override
  String selectedCount(String count) {
    return '$count selected';
  }

  @override
  String selectedEmployeesInfo(
    Object clientCount,
    Object clientLabel,
    Object employeeCount,
    Object employeeLabel,
  ) {
    return 'SELECTED: $employeeCount $employeeLabel WITH $clientCount $clientLabel';
  }

  @override
  String get selectedItemsDeletedSuccess =>
      'Selected items deleted successfully!';

  @override
  String get selectEmployee => 'Select employee';

  @override
  String get selectEmployees => 'Select Employees';

  @override
  String get selectEmployeesAndClients => 'Select Employees & Clients';

  @override
  String get selectEmployeesModalTitle => 'Select Employees';

  @override
  String get selectEmployeesOption => 'Select Employees';

  @override
  String get selectExpiryDate => 'Select Expiry Date';

  @override
  String get selectExpiryDateError => 'Please select expiry date';

  @override
  String get selectFile => 'Select File (PDF, JPG, PNG)';

  @override
  String get selectFileError => 'Please select a file';

  @override
  String get selectJob => 'Select Job';

  @override
  String get selectLeaveType => 'Select Leave Type';

  @override
  String get selectLeaveTypeHint => 'Select leave type';

  @override
  String get selectLevelFirstHint => 'Choose a level to show pay points.';

  @override
  String get selectNdisItem => 'Please select an NDIS Service Item';

  @override
  String get selectNdisItemTitle => 'SELECT NDIS ITEM';

  @override
  String get selectNdisItemTitleNormal => 'Select NDIS Item';

  @override
  String get selectNdisServiceItem => 'Select NDIS Service Item';

  @override
  String get selectPeriod => 'Select Period';

  @override
  String get selectPeriodButton => 'Select Period';

  @override
  String get selectStreamFirstHint => 'Choose a stream to unlock levels.';

  @override
  String get selectTime => 'Select';

  @override
  String get sendForApproval => 'Send for approval';

  @override
  String get sendVerification => 'Send Verification';

  @override
  String get sending => 'Sending...';

  @override
  String get sendInvoiceTooltip => 'Send Invoice';

  @override
  String get sendVerificationCode => 'Send Verification Code';

  @override
  String get sent => 'Sent';

  @override
  String get sepInitial => 'Sep';

  @override
  String get serviceColumn => 'Service';

  @override
  String get serviceDistribution => 'Service Distribution';

  @override
  String get serviceDistributionChartDesc =>
      'Breakdown of revenue by service category';

  @override
  String get serviceDistributionTitle => 'Service Distribution';

  @override
  String get serviceRateManagement => 'Service Rate Management';

  @override
  String get serviceRateManagementSubtitle =>
      'Manage and optimize your service pricing across different regions and categories';

  @override
  String get serviceRateManagementTitle => 'Service Rate Management';

  @override
  String get serviceRates => 'Service Rates';

  @override
  String get serviceRatesCardSubtitle => 'rate structures';

  @override
  String get serviceRatesCardTitle => 'Service Rates';

  @override
  String get serviceRatesDesc => 'Configure service pricing structures';

  @override
  String get serviceRatesSubtitle => 'Configure service pricing structures';

  @override
  String get serviceRatesTitle => 'Service Rates';

  @override
  String serviceTypesCount(int count) {
    return '$count service types';
  }

  @override
  String serviceTypesStat(String count) {
    return '$count service types';
  }

  @override
  String get setCustomPriceOrgLabel => 'Set custom price for this organization';

  @override
  String get setOrganizationEmail => 'Set Organization Email';

  @override
  String get setCustomPriceTooltip => 'Set custom price';

  @override
  String get setFallbackRate => 'Set Fallback Rate';

  @override
  String setPayRatesTitle(String name) {
    return 'Set Pay Rates: $name';
  }

  @override
  String get setPriceOverridesButton => 'Set Price Overrides';

  @override
  String get settings => 'Settings';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get settingsTitle => 'SETTINGS';

  @override
  String get severityError => 'Error';

  @override
  String get severityInfo => 'Info';

  @override
  String get severityLabel => 'Severity';

  @override
  String get severityWarning => 'Warning';

  @override
  String get share => 'Share';

  @override
  String get shareableLinkLabel => 'Shareable Link';

  @override
  String get shareCodeInvite => 'Share code to invite members.';

  @override
  String get shareInvoice => 'Share Invoice';

  @override
  String sharingInvoiceMessage(String number) {
    return 'Sharing invoice $number...';
  }

  @override
  String get shiftAssignedSuccessfully => 'Shift assigned successfully';

  @override
  String get shiftAssignment => 'Shift Assignment';

  @override
  String get shiftAssignmentComplete => 'Shift Assignment Complete!';

  @override
  String get shiftDetails => 'Shift Details';

  @override
  String get shiftExchange => 'Shift Exchange';

  @override
  String get shiftExchangeDesc =>
      'Offer swaps or claim open shifts from colleagues.';

  @override
  String get shiftExchangeSubtitle => 'Swap or offer shifts';

  @override
  String shiftIndex(int index) {
    return 'Shift $index';
  }

  @override
  String shiftIndexDetails(int index) {
    return 'Shift $index Details';
  }

  @override
  String get shiftRequestSubtitle => 'New shift request';

  @override
  String shiftsCount(int count) {
    return '$count Shifts';
  }

  @override
  String shortcutsAvailable(int count) {
    return '$count shortcuts available';
  }

  @override
  String shortcutsAvailableStat(String count) {
    return '$count shortcuts available';
  }

  @override
  String get showYourBestSide => 'Show Your Best Side';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signingIn => 'Signing you in...';

  @override
  String get signupLink => 'Sign Up';

  @override
  String get signupPrompt => 'Don\'t have an account?';

  @override
  String get signupSubtitle =>
      'Join us and start managing your invoices efficiently';

  @override
  String get signupTitle => 'Create Account';

  @override
  String get signupInvalidOrganizationCode =>
      'That organisation code is not valid. Check the code and try again.';

  @override
  String get signupInvalidResponse =>
      'We could not finish creating your account. Please try again.';

  @override
  String signupEmailVerificationSent(String email) {
    return 'Account created. Check $email for a verification link before signing in.';
  }

  @override
  String get signupVerificationDeferred =>
      'Account created. Sign in and request email verification from Settings.';

  @override
  String get signupFormInvalid =>
      'Some details are not valid yet. Check the form and try again.';

  @override
  String get reenterPassword => 'Re-enter password';

  @override
  String get smartAssign => 'Smart Assign';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get sort => 'Sort';

  @override
  String get sortAZ => 'Name A–Z';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortOldest => 'Oldest first';

  @override
  String get sortZA => 'Name Z–A';

  @override
  String get sourceClientSpecific => 'Client-specific custom price';

  @override
  String get sourceCustom => 'Custom';

  @override
  String get sourceFallback => 'Fallback';

  @override
  String get sourceFallbackBaseRate => 'Organization fallback base rate';

  @override
  String get sourceLabel => 'Source';

  @override
  String get sourceManualEntry => 'Manual price entry';

  @override
  String get sourceManualOverride => 'Manual override';

  @override
  String get sourceNdisCap => 'NDIS Cap';

  @override
  String get sourceOrganization => 'Organization';

  @override
  String get sourceOrganizationWide => 'Organization-wide custom price';

  @override
  String get sourceStandardRate => 'Standard price';

  @override
  String get standardCaps => 'STANDARD';

  @override
  String get standardHours => 'Standard Hours';

  @override
  String get standardNdisRateLabel => 'Standard NDIS Rate';

  @override
  String get standardRateUnavailable =>
      'Standard rate unavailable for selected state';

  @override
  String get startBeforeEnd => 'Start time must be before end time';

  @override
  String get startButton => 'Start';

  @override
  String get startChecklistButton => 'Start Checklist';

  @override
  String get startedLabel => 'Started';

  @override
  String get startLabel => 'Start';

  @override
  String get startsLabel => 'Starts';

  @override
  String get startTimeLabel => 'Start Time';

  @override
  String get startTracking => 'START INSIGHTS';

  @override
  String get statActive => 'Active';

  @override
  String get state => 'State';

  @override
  String get stateFilterAll => 'All States';

  @override
  String get stateRegion => 'STATE / REGION';

  @override
  String get stateRequired => 'Please enter state';

  @override
  String get statFiltered => 'Filtered';

  @override
  String get statInactive => 'Inactive';

  @override
  String get statsPendingApproval => 'Pending Approval';

  @override
  String get statsThisMonth => 'This Month';

  @override
  String get statsTotalExpenses => 'Total Expenses';

  @override
  String get statTotal => 'Total';

  @override
  String get status => 'Status';

  @override
  String get statusActive => 'Active';

  @override
  String get statusAll => 'All';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusApprovedShift => 'Approved';

  @override
  String get statusChangesSubtitle => 'Activate/deactivate multiple items';

  @override
  String get statusChangesTitle => 'Status Changes';

  @override
  String get statusCompletedShift => 'Completed';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusInformation => 'Status Information';

  @override
  String get statusInformationTitle => 'Status Information';

  @override
  String get statusLabel => 'Status';

  @override
  String get statusOverdue => 'Overdue';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusPartial => 'Partially Paid';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusPendingShift => 'Pending';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get statusSent => 'Sent';

  @override
  String get statusUnderReview => 'Under Review';

  @override
  String get statusUnresolved => 'Unresolved';

  @override
  String get stopCurrentTimer =>
      'Please stop the current timer before starting a new one.';

  @override
  String get storage => 'Storage';

  @override
  String get streamLabel => 'Stream';

  @override
  String get streetAddressHint => 'Street Address';

  @override
  String get streetAddressRequired => 'Please enter street address';

  @override
  String get submitAssignment => 'Submit Assignment';

  @override
  String get submitButton => 'Submit';

  @override
  String get submitExpense => 'Submit Expense';

  @override
  String get submitRequest => 'Submit Request';

  @override
  String get submitRequestButton => 'Submit Request';

  @override
  String get submittedByLabel => 'Submitted by';

  @override
  String get submitting => 'Submitting...';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String get success => 'Success';

  @override
  String get successfulLabel => 'Successful';

  @override
  String get successMessage => 'Success!';

  @override
  String get successRate => 'Success Rate';

  @override
  String get successTitle => 'Success';

  @override
  String get sundayPenaltyLabel => 'Sunday (200%)';

  @override
  String get sundayRate => 'Sunday Rate';

  @override
  String get supportCoordinationCategory => 'Support Coordination';

  @override
  String get supportItemNameUnavailable => 'Support item name unavailable';

  @override
  String get sync => 'Sync';

  @override
  String get synced => 'Synced';

  @override
  String syncingIntegration(String name) {
    return 'Syncing $name...';
  }

  @override
  String get syncNow => 'Sync Now';

  @override
  String get systemActive => 'System Active';

  @override
  String get systemActiveLabel => 'System Active';

  @override
  String get systemBehavior => 'System Behavior';

  @override
  String get systemDefault => 'System Default';

  @override
  String get systemIntegrations => 'System Integrations';

  @override
  String get systemMaintenance => 'System Maintenance';

  @override
  String get tabAdvanced => 'Advanced';

  @override
  String get tabAnalytics => 'Analytics';

  @override
  String get tabBulk => 'Bulk';

  @override
  String get tabDataSubtitle => 'Data';

  @override
  String get tabExport => 'Export';

  @override
  String get tabGeneralSettings => 'General Settings';

  @override
  String get tabHistory => 'History';

  @override
  String get tabImport => 'Import';

  @override
  String get tabIntegrations => 'Integrations';

  @override
  String get tabPriceChanges => 'Price Changes';

  @override
  String get tabPricingRules => 'Pricing Rules';

  @override
  String get tabReports => 'Reports';

  @override
  String get tabTrends => 'Trends';

  @override
  String get tabUpdatesSubtitle => 'Updates';

  @override
  String get tabValidationResults => 'Validation Results';

  @override
  String get tabValidationRules => 'Validation Rules';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get tapToChangeLogo => 'Tap to change logo';

  @override
  String get tapToSelect => 'Tap to Select';

  @override
  String get tapToViewPdf => 'Tap to view PDF';

  @override
  String get tax => 'Tax';

  @override
  String get taxAmountLabel => 'Tax Amount';

  @override
  String get taxCalculation => 'Tax Calculation';

  @override
  String get taxEstimatorSubtitle => 'Based on ATO Resident Rates 2024-2025';

  @override
  String taxEstimatorTitle(String frequency) {
    return 'TAX ESTIMATOR ($frequency)';
  }

  @override
  String get taxFreqAnnually => 'Annually';

  @override
  String get taxFreqFortnightly => 'Fortnightly';

  @override
  String get taxFreqMonthly => 'Monthly';

  @override
  String get taxFrequencyLabel => 'TAX FREQUENCY:';

  @override
  String get taxFreqWeekly => 'Weekly';

  @override
  String get taxIdAbn => 'Tax ID (ABN)';

  @override
  String get taxRate => 'Tax Rate';

  @override
  String get taxRateHint => '10.0';

  @override
  String get taxRateLabel => 'Tax Rate';

  @override
  String get taxRateNegativeError =>
      'Tax rate cannot be negative when tax is applied';

  @override
  String get teamDashboardSubtitle => 'Manage teams and emergency broadcasts';

  @override
  String get teamDashboardTitle => 'TEAM COORDINATION';

  @override
  String get teamSection => 'Teams';

  @override
  String get themeAppBarTitle => 'THEME';

  @override
  String get themeInfoMessage => 'Choose your preferred appearance mode.';

  @override
  String get themeSubtitle => 'Choose app appearance';

  @override
  String get themeTitle => 'Theme';

  @override
  String get thisMonth => 'This Month';

  @override
  String get thisMonthExpenses => 'This Month';

  @override
  String thisMonthStat(String count) {
    return '$count this month';
  }

  @override
  String get thisQuarterLabel => 'This Quarter';

  @override
  String get thisWeek => 'This Week';

  @override
  String get thisWeekLabel => 'This Week';

  @override
  String get thisYear => 'This Year';

  @override
  String get timeClock => 'Time Clock';

  @override
  String get timeClockDesc =>
      'Monitor your work hours. Clock in at start, out at finish.';

  @override
  String timeConflictBetween(String schedule1, String schedule2, String date) {
    return 'Time conflict between schedules $schedule1 and $schedule2 on $date';
  }

  @override
  String get timeConflictExisting =>
      'Time conflict with existing schedule on this date';

  @override
  String get timeLabelCaps => 'TIME:';

  @override
  String get timeOffRequestSubtitle => 'Request leave';

  @override
  String get timeOffTitle => 'Time off';

  @override
  String get timerAlreadyRunning => 'Timer Already Running';

  @override
  String get timeRange1Year => '1 year';

  @override
  String get timeRange30Days => '30 days';

  @override
  String get timeRange6Months => '6 months';

  @override
  String get timeRange7Days => '7 days';

  @override
  String get timeRange90Days => '90 days';

  @override
  String get timeRangeLabel => 'Time Range';

  @override
  String get timeRangeLast30Days => 'Last 30 Days';

  @override
  String get timesheet => 'Timesheet';

  @override
  String get timesheetTitle => 'Timesheet';

  @override
  String get timesheetExportFailed => 'Failed to export timesheet';

  @override
  String timesheetExportSuccess(String path) {
    return 'Exported timesheet: $path';
  }

  @override
  String get timestampLabel => 'Timestamp';

  @override
  String get timeUpdatedSuccessfully => 'Time updated successfully';

  @override
  String get timeValidationError => 'Time validation error';

  @override
  String get timeWorked => 'Time Worked';

  @override
  String get tipBulkActions =>
      'Tip: Use the checkboxes to select multiple items for bulk actions.';

  @override
  String get titleLabel => 'Title';

  @override
  String get to => 'to';

  @override
  String get today => 'Today';

  @override
  String get todayLabel => 'Today';

  @override
  String get toggleUnit => 'Toggle';

  @override
  String get toLabel => 'to';

  @override
  String get toLabelCaps => 'TO:';

  @override
  String get topEndpoints => 'Top Endpoints';

  @override
  String get topPerformingServices => 'Top Performing Services';

  @override
  String topServiceInsightLabel(String serviceName) {
    return '• $serviceName is the top revenue generator';
  }

  @override
  String get topUsers => 'Top Users';

  @override
  String get total => 'Total';

  @override
  String get totalAmountLabel => 'Total Amount';

  @override
  String get totalApiCalls => 'Total API Calls';

  @override
  String get totalChanges => 'Total Changes';

  @override
  String get totalClients => 'Total Clients';

  @override
  String get totalClientsStat => 'Total Clients';

  @override
  String get totalEarningsTitle => 'TOTAL EARNINGS';

  @override
  String get totalEmployeesStat => 'Total Employees';

  @override
  String get totalExpenses => 'Total Expenses';

  @override
  String get totalHours => 'Total hours';

  @override
  String get totalHoursEstimatedLabel => 'Total Hours (Estimated)';

  @override
  String get totalHoursTitle => 'TOTAL HOURS';

  @override
  String get totalIssues => 'Total Issues';

  @override
  String get totalLabel => 'Total';

  @override
  String get totalOperations => 'Total Operations';

  @override
  String get totalRatesStat => 'Total Rates';

  @override
  String get totalRatesSubtitle => '+12 this month';

  @override
  String get totalRevenue => 'Total Revenue';

  @override
  String get totalServices => 'Total Services';

  @override
  String get totalServicesLabel => 'Total Services';

  @override
  String get totalServicesStat => 'Total Services';

  @override
  String get totalShifts => 'Total Shifts';

  @override
  String get totalWorkHoursToday => 'Total work hours today';

  @override
  String get trackExpenses => 'Expense Insights';

  @override
  String get trackExpensesDesc =>
      'Monitor your daily spending and manage reimbursements.';

  @override
  String get trackPricingChanges => 'Monitor pricing changes over time';

  @override
  String get tradingAs => 'Trading As';

  @override
  String get tradingNameLabel => 'TRADING NAME';

  @override
  String get trainingCompliance => 'Training & Compliance';

  @override
  String get trainingComplianceDesc =>
      'Manage certifications, complete training, and monitor compliance.';

  @override
  String get trainingComplianceTitle => 'Training & Compliance';

  @override
  String get trainingModulesSubtitle => 'Complete mandatory training';

  @override
  String get trainingModulesTitle => 'Training Modules';

  @override
  String get trendDecreasing => 'Decreasing';

  @override
  String get trendIncreasing => 'Increasing';

  @override
  String get trendStable => 'Stable';

  @override
  String get tryAgainButton => 'Try Again';

  @override
  String get typeLabel => 'Type';

  @override
  String get typeLabelCaps => 'TYPE:';

  @override
  String get typeNoteHint => 'Type your note here...';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get unblockThisIp => 'Unblock this IP';

  @override
  String get undo => 'Undo';

  @override
  String get unit => 'Unit';

  @override
  String get unitDay => 'Day';

  @override
  String get unitEach => 'Each';

  @override
  String get unitHour => 'Hour';

  @override
  String get unitKilometer => 'Kilometer';

  @override
  String get unitLabel => 'Unit';

  @override
  String get unitMonth => 'Month';

  @override
  String get unitPrice => 'Unit Price';

  @override
  String get unitPriceHint => '0.00';

  @override
  String get unitPriceLabel => 'Unit Price (\$)';

  @override
  String get unitWeek => 'Week';

  @override
  String get unknown => 'Unknown';

  @override
  String get unknownClient => 'Unknown Client';

  @override
  String get unknownDate => 'Unknown date';

  @override
  String get unknownEmployee => 'Unknown Employee';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get unknownItem => 'Unknown Item';

  @override
  String get unknownOrg => 'Unknown Org';

  @override
  String get unknownValidationError => 'Unknown validation error';

  @override
  String get unpaid => 'Unpaid';

  @override
  String unreadCount(int count) {
    return '$count unread';
  }

  @override
  String get unverified => 'Unverified';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get upcomingShifts => 'UPCOMING SHIFTS';

  @override
  String get updateAction => 'Update';

  @override
  String get updateBankDetails => 'Update Bank Details';

  @override
  String get updateButton => 'Update';

  @override
  String updatedTodayStat(String count) {
    return '$count updated today';
  }

  @override
  String get updateExpense => 'Update Expense';

  @override
  String get updatePriceOverridesButton => 'Update Price Overrides';

  @override
  String get updates => 'Updates';

  @override
  String get updatesTemplateDesc => 'Bulk price adjustments and modifications';

  @override
  String get updatesTemplateTitle => 'Price Updates';

  @override
  String get updatesUnit => 'updates';

  @override
  String get uploadAndSave => 'Upload & Save';

  @override
  String get uploadButton => 'Upload';

  @override
  String get uploadButtonAction => 'Upload';

  @override
  String get uploadCertificationTitle => 'Upload Certification';

  @override
  String get uploadingFiles => 'Uploading file(s)...';

  @override
  String get uploadPhoto => 'Upload Photo';

  @override
  String get uploadProfilePhoto => 'Upload Profile Photo';

  @override
  String urgentStat(String count) {
    return '$count urgent';
  }

  @override
  String get useClientBaseRates => 'Use client-specific base rates';

  @override
  String get userLabelCaps => 'USER:';

  @override
  String get utilization => 'Utilization';

  @override
  String utilizationInsightLabel(String percentage) {
    return '• Utilization rate improved by $percentage% - good efficiency trend';
  }

  @override
  String get validatePrices => 'Validate Prices';

  @override
  String get validatePricesOption => 'Validate Prices';

  @override
  String get validatePricesOptionDesc => 'Check prices against NDIS price caps';

  @override
  String get validation => 'Validation';

  @override
  String get validationCompletedActivity => 'Validation completed';

  @override
  String validationDetailsTitle(String id) {
    return 'Validation Details - $id';
  }

  @override
  String get validationError => 'Validation Error';

  @override
  String get validationErrors => 'Validation Errors';

  @override
  String validationFailed(Object error) {
    return 'Validation failed: $error';
  }

  @override
  String get validationIssueResolved =>
      'Validation issue resolved successfully';

  @override
  String get validationIssues => 'Validation Issues';

  @override
  String get validationReportsTitle => 'Validation Reports';

  @override
  String get validationResults => 'Validation Results';

  @override
  String get validationResultsTabTitle => 'VALIDATION RESULTS TAB';

  @override
  String get validationRules => 'Validation Rules';

  @override
  String get validationRulesTabTitle => 'VALIDATION RULES TAB';

  @override
  String get validationRuleStatusUpdated => 'Validation rule status updated';

  @override
  String get validationSourceService => 'price_validation_service';

  @override
  String get validBadge => 'VALID';

  @override
  String get validPairsStat => 'Valid Pairs';

  @override
  String get validPositiveAmountError =>
      'Please enter a valid positive amount.';

  @override
  String get verificationCodeSent => 'Verification code sent successfully!';

  @override
  String get verified => 'Verified';

  @override
  String get emailVerifiedSuccess =>
      'Email verified successfully. You can now sign in.';

  @override
  String get verificationLinkInvalid =>
      'This verification link is invalid or has expired.';

  @override
  String get emailVerificationFailed =>
      'Failed to verify email. Please request a new verification email.';

  @override
  String get resendVerificationFailedTitle => 'Resend Failed';

  @override
  String get resendVerificationFailed =>
      'We could not send the verification link. Please try again.';

  @override
  String verificationLinkSent(String email) {
    return 'Verification link sent to $email.';
  }

  @override
  String get verifyCode => 'Verify Code';

  @override
  String get verifyOtpTitle => 'Verify OTP';

  @override
  String get version => 'Version';

  @override
  String versionFormat(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get versionLabel => 'Version';

  @override
  String versionWithBuild(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get videoType => 'Video';

  @override
  String get viewAction => 'View';

  @override
  String get viewAll => 'View All';

  @override
  String get viewAllAssignments => 'View All Assignments';

  @override
  String get viewAssignments => 'View Assignments';

  @override
  String get viewAssignmentsDesc => 'View all employee assignments';

  @override
  String get viewButton => 'View';

  @override
  String get viewDetailsAction => 'View Details';

  @override
  String get viewDetailsButton => 'VIEW DETAILS';

  @override
  String get viewEarnings => 'VIEW EARNINGS';

  @override
  String get viewGeneratedPdfs => 'View Generated PDFs';

  @override
  String get viewHistoryTooltip => 'View History';

  @override
  String get viewInvoice => 'View Invoice';

  @override
  String get viewInvoiceButton => 'View Invoice';

  @override
  String get viewMap => 'View Map';

  @override
  String get viewMissingItems => 'View Missing Items';

  @override
  String get viewOffers => 'VIEW OFFERS';

  @override
  String get viewPdfTooltip => 'View PDF';

  @override
  String get violationsLabel => 'violations';

  @override
  String get visualChartsAndTrends => 'Visual charts and trends analysis';

  @override
  String get volume => 'Volume';

  @override
  String get vsLastMonth => 'vs last month';

  @override
  String vsLastMonthStat(String percentage) {
    return '$percentage% vs last month';
  }

  @override
  String vsLastMonthStatRange(String percentage) {
    return '$percentage% vs last month';
  }

  @override
  String get vsLastQuarterStat => 'vs last quarter';

  @override
  String get warning => 'Warning';

  @override
  String get was => 'Was';

  @override
  String wasPriceLabel(String price) {
    return 'Was: $price';
  }

  @override
  String get webEncryptionLimitationError =>
      'Error generating invoices: Web platform limitation with encryption. Please use the mobile or desktop app for this feature.';

  @override
  String get websiteLabel => 'WEBSITE';

  @override
  String get weekendRate => 'Weekend Rate';

  @override
  String get weekendRateLabel => 'Weekend Rate';

  @override
  String get weeklySummary => 'Weekly Summary';

  @override
  String get weeklyToggle => 'WEEKLY';

  @override
  String get weeklyTrendsAnalysis => 'Weekly Trends Analysis';

  @override
  String get weeklyTrendsAnalysisDesc =>
      'Weekly analysis of validation trends and patterns';

  @override
  String weekTotalLabel(String hours) {
    return 'Week total $hours';
  }

  @override
  String get welcomeBack => 'Welcome back! 👋';

  @override
  String get weSentCode => 'We sent a 6-digit code to your email';

  @override
  String get wideUnit => 'Wide';

  @override
  String get withinCapLabel => 'Within cap';

  @override
  String get workerDashboardSubtitle => 'Access your shifts and tasks';

  @override
  String get workerDashboardTitle => 'WORKER DASHBOARD';

  @override
  String get workerSection => 'Worker';

  @override
  String get workerShiftHistorySubtitle =>
      'View your past shifts and timesheets';

  @override
  String get workerShiftHistoryTitle => 'SHIFT HISTORY';

  @override
  String get workforceAnalytics => 'Workforce Analytics';

  @override
  String get workforceAnalyticsDesc => 'View financial & operational metrics';

  @override
  String get yes => 'Yes';

  @override
  String get yesOption => 'Yes';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get zipCode => 'Zip Code';

  @override
  String get zipCodeHint => 'ZIP Code';

  @override
  String get zipCodeRequired => 'Please enter ZIP code';

  @override
  String get paymentSettingsTitle => 'PAYMENT SETTINGS';

  @override
  String get paymentSettingsStripePayoutTitle => 'Stripe payout account';

  @override
  String get paymentSettingsStripePayoutSubtitle =>
      'Link your bank account to receive payments directly from clients. We use Stripe Connect to ensure secure and compliant payouts for your NDIS business.';

  @override
  String get paymentSettingsConnected => 'CONNECTED';

  @override
  String get paymentSettingsActionNeeded => 'ACTION NEEDED';

  @override
  String get paymentSettingsAccountConnectedTitle => 'ACCOUNT CONNECTED';

  @override
  String get paymentSettingsNotConnectedTitle => 'NOT CONNECTED';

  @override
  String get paymentSettingsActiveDesc =>
      'Your Stripe account is active and ready to receive payouts.';

  @override
  String get paymentSettingsConnectDesc =>
      'Connect your account to start accepting payments.';

  @override
  String get paymentSettingsConnectButton => 'CONNECT WITH STRIPE';

  @override
  String get paymentSettingsViewDashboardButton => 'VIEW STRIPE DASHBOARD';

  @override
  String get paymentSettingsErrorOrgMissing =>
      'Organization data is unavailable';

  @override
  String get paymentSettingsErrorLaunch => 'Could not launch Stripe';

  @override
  String get paymentSettingsDashboardNotImplemented =>
      'Dashboard link is not available yet';

  @override
  String get paymentSettingsExistingAccountTitle =>
      'Connect existing Stripe account';

  @override
  String get paymentSettingsExistingAccountSubtitle =>
      'Link an existing Stripe account to receive invoice payments directly from your clients. This is optional and only used when your organization already has a Stripe account.';

  @override
  String get paymentSettingsLinkExistingButton => 'LINK EXISTING ACCOUNT';

  @override
  String get paymentSettingsOAuthStartFailed =>
      'Failed to start the Stripe OAuth flow';

  @override
  String get paymentSettingsStatusUnavailable => 'STATUS UNAVAILABLE';

  @override
  String get paymentSettingsStatusUnavailableDesc =>
      'We could not confirm whether your Stripe account can take payments. Retry the check — if setup was already finished, payouts are unaffected.';

  @override
  String get stripeActionInProgress => 'Contacting Stripe…';

  @override
  String get paymentSettingsCheckingStatus => 'CHECKING STRIPE STATUS…';

  @override
  String get paymentSettingsRetryStatusCheck => 'RETRY STATUS CHECK';

  @override
  String get paymentSettingsSubscriptionCardTitle => 'APP SUBSCRIPTION';

  @override
  String get paymentSettingsSubscriptionCardDesc =>
      'Activate your CareNest subscription to unlock invoicing, payments, scheduling and timesheets. Subscriptions are handled by the app store.';

  @override
  String get subscriptionSubscribeButton => 'SUBSCRIBE';

  @override
  String get stripeOpeningBrowser => 'OPENING STRIPE…';

  @override
  String get stripeDisconnecting => 'DISCONNECTING…';

  @override
  String get stripeDisconnected => 'Stripe account disconnected.';

  @override
  String get subscriptionTitle => 'SUBSCRIPTION';

  @override
  String get subscriptionDescription =>
      'Unlock every CareNest feature for your organization with a monthly subscription. The subscription covers your whole organization, and one payment activates all team members.';

  @override
  String get subscriptionPricePerMonth => 'Monthly subscription';

  @override
  String get subscriptionFeature1 =>
      'Unlimited invoice generation and client management';

  @override
  String get subscriptionFeature2 =>
      'Stripe payouts directly to your organization\'s bank account';

  @override
  String get subscriptionFeature3 =>
      'Recurring invoice consent and automatic charges';

  @override
  String get subscriptionFeature4 =>
      'Email and PDF delivery of invoices and receipts';

  @override
  String get subscriptionActiveLabel => 'SUBSCRIPTION ACTIVE';

  @override
  String get subscriptionAwaitingStoreApproval => 'AWAITING STORE APPROVAL';

  @override
  String get subscriptionPendingBanner =>
      'WAITING FOR STORE APPROVAL\nYour subscription activates automatically as soon as the store confirms the payment. You can keep using the app and return to this screen at any time.';

  @override
  String get subscriptionPriceConfirmedAtCheckout =>
      'Price confirmed at checkout';

  @override
  String get subscriptionRestoreNotConfirmed =>
      'The store has not confirmed a purchase yet. If you were charged, wait a moment and tap RESTORE PURCHASES again.';

  @override
  String get subscriptionBuyButton => 'SUBSCRIBE NOW';

  @override
  String get subscriptionRestoreButton => 'Restore purchases';

  @override
  String get subscriptionManageButton => 'Manage subscription';

  @override
  String get subscriptionProductPlaceholder =>
      'The subscription product is not yet available. The app-store product IDs have not been created. Placeholder IDs are shown below for configuration:';

  @override
  String get subscriptionIosPlaceholder =>
      'iOS product ID: YOUR_IOS_MONTHLY_PRODUCT_ID';

  @override
  String get subscriptionAndroidPlaceholder =>
      'Android product ID: YOUR_ANDROID_MONTHLY_PRODUCT_ID';

  @override
  String get subscriptionStatusActive => 'Your subscription is active';

  @override
  String get subscriptionStatusGrace =>
      'Your subscription is in a grace period';

  @override
  String get subscriptionStatusExpired => 'Your subscription has expired';

  @override
  String get subscriptionStatusUnknown => 'No subscription on file';

  @override
  String get subscriptionError =>
      'Could not verify your subscription. Please try again later.';

  @override
  String get recurringPaymentTitle => 'RECURRING PAYMENT';

  @override
  String recurringPaymentSubtitle(
    String orgName,
    String frequency,
    String invoiceNumber,
    String amount,
  ) {
    return 'I authorise $orgName to charge my saved payment method on the $frequency cadence to pay CareNest invoice $invoiceNumber ($amount). I can cancel at any time before the next scheduled charge.';
  }

  @override
  String get recurringPaymentFrequencyWeekly => 'weekly';

  @override
  String get recurringPaymentFrequencyFortnightly => 'fortnightly';

  @override
  String get recurringPaymentFrequencyMonthly => 'monthly';

  @override
  String get recurringPaymentConsentCheckbox =>
      'I understand and agree to the recurring-payment terms';

  @override
  String get recurringPaymentAcceptButton => 'ACCEPT AND SAVE';

  @override
  String get recurringPaymentCancelButton => 'CANCEL';

  @override
  String get recurringPaymentError =>
      'Could not set up recurring payments. Please try again later.';

  @override
  String get recurringPaymentSetupReady =>
      'Recurring-payment consent is ready. The client can open the link to save their payment method.';

  @override
  String recurringPaymentSetupUrlHint(String url) {
    return 'Open this link in your browser: $url';
  }

  @override
  String get stripeDashboardTitle => 'PAYMENT DASHBOARD';

  @override
  String get stripeDashboardSubtitle =>
      'Money collected on your linked Stripe account.';

  @override
  String get stripeDashboardRefreshFailed =>
      'Could not refresh payment data. Pull to retry.';

  @override
  String get stripeAccountHealth => 'ACCOUNT HEALTH';

  @override
  String get stripeChargesEnabled => 'CHARGES ON';

  @override
  String get stripeChargesDisabled => 'CHARGES OFF';

  @override
  String get stripePayoutsEnabled => 'PAYOUTS ON';

  @override
  String get stripePayoutsDisabled => 'PAYOUTS OFF';

  @override
  String get stripeDetailsPending => 'VERIFICATION PENDING';

  @override
  String get stripeDetailsDone => 'VERIFIED';

  @override
  String get stripeRequirementsTitle => 'Action needed on your Stripe account';

  @override
  String get stripeRequirementsNone =>
      'No pending requirements. Your account is in good standing.';

  @override
  String get stripeCompleteVerification => 'COMPLETE VERIFICATION';

  @override
  String get stripeVerificationLaunched =>
      'Opening Stripe verification in your browser.';

  @override
  String get stripeBalance => 'BALANCE';

  @override
  String get stripeAvailable => 'Available';

  @override
  String get stripePending => 'Pending';

  @override
  String get stripeNextPayout => 'Next payout';

  @override
  String get stripeNoPayouts => 'No payouts yet. Paid invoices will land here.';

  @override
  String get stripeBankLabel => 'Destination';

  @override
  String get stripeRevenue30d => 'REVENUE (30 DAYS)';

  @override
  String get stripeRevenueTotal => 'Collected';

  @override
  String get stripeRevenueInvoices => 'invoices paid';

  @override
  String get stripeRecentPayments => 'RECENT PAYMENTS';

  @override
  String get stripeNoPayments => 'No payments recorded yet.';

  @override
  String get stripePayoutHistory => 'PAYOUT HISTORY';

  @override
  String get stripeRiskTitle => 'REFUNDS & DISPUTES';

  @override
  String get stripeRiskEmpty => 'No refunds or disputes. Good news.';

  @override
  String get stripeDisputeRespondBy => 'Respond by';

  @override
  String get stripeViewInvoice => 'VIEW INVOICE';

  @override
  String get stripeRefund => 'REFUND';

  @override
  String get stripeRefundTitle => 'Issue refund (dev only)';

  @override
  String get stripeRefundAmountHint => 'Amount in AUD (empty = full)';

  @override
  String get stripeRefundConfirm => 'ISSUE REFUND';

  @override
  String get stripeRefundCancel => 'CANCEL';

  @override
  String get stripeRefundIssued => 'Refund issued.';

  @override
  String get stripeRefundFailed => 'Refund failed. Please try again.';

  @override
  String get stripePaid => 'PAID';

  @override
  String get stripePartial => 'PARTIAL';

  @override
  String get stripePendingStatus => 'PENDING';

  @override
  String get stripeOverdue => 'OVERDUE';

  @override
  String get stripeRefunded => 'REFUNDED';

  @override
  String get stripeStatus => 'Status';

  @override
  String get paymentSettingsPendingTitle => 'VERIFICATION PENDING';

  @override
  String get paymentSettingsPendingDesc =>
      'Your Stripe account is linked but setup is incomplete. Finish Stripe onboarding to start receiving payouts.';

  @override
  String get silManagement => 'SIL Management';

  @override
  String get silManagementDesc =>
      'Supported independent living: properties, occupancy, rosters and quotes.';

  @override
  String get silTabProperties => 'Properties';

  @override
  String get silTabQuotes => 'Quotes';

  @override
  String get silTabRostersOfCare => 'Rosters';

  @override
  String get silStatusActive => 'active';

  @override
  String get silStatusInactive => 'inactive';

  @override
  String get silCreate => 'Create';

  @override
  String get silNoProperties => 'No SIL properties yet.';

  @override
  String get silPropertyFABLabel => 'Property';

  @override
  String get silNewProperty => 'New SIL property';

  @override
  String get silPropertyName => 'Name';

  @override
  String get silPropertyType => 'Type';

  @override
  String get silDesignCategory => 'SIL design category';

  @override
  String get silNumberOfRooms => 'Number of rooms';

  @override
  String silRoomsCount(int count) {
    return '$count rooms';
  }

  @override
  String get silNoQuotes => 'No SIL quotes yet.';

  @override
  String silQuoteTitle(Object id) {
    return 'Quote $id';
  }

  @override
  String silWeeklyShort(Object amount) {
    return '\$$amount/wk';
  }

  @override
  String get silQuoteFABLabel => 'Quote';

  @override
  String get silNewQuote => 'New SIL quote';

  @override
  String get silFundingType => 'Funding type';

  @override
  String get silSupportItemNumber => 'Support item number';

  @override
  String get silHoursPerWeek => 'Hours per week';

  @override
  String get silUnitPrice => 'Unit price';

  @override
  String get silWeeklyPattern => 'Agreed weekly pattern';

  @override
  String silStart(Object time) {
    return 'Start $time';
  }

  @override
  String silEnd(Object time) {
    return 'End $time';
  }

  @override
  String get silQuoteAccepted => 'Quote accepted.';

  @override
  String get silQuoteNotAccepted => 'Quote could not be accepted.';

  @override
  String get silConvertedToRoC => 'Converted to roster of care.';

  @override
  String get silQuoteAcceptAction => 'Accept';

  @override
  String get silQuoteConvertAction => 'Convert to RoC';

  @override
  String get silNoRoCs =>
      'No rosters of care yet.\nAccept a quote and convert it.';

  @override
  String silRoCFallbackId(Object id) {
    return 'RoC $id';
  }

  @override
  String get silPropertyFallback => 'SIL property';

  @override
  String silRoCSubtitle(
    String id,
    String status,
    int supports,
    String cadence,
  ) {
    return 'RoC $id · $status · $supports supports · review $cadence';
  }

  @override
  String get silPlanWeekTooltip => 'Plan week & assign staff';

  @override
  String get silPlanNotBillable =>
      'Only an active roster of care can be planned';

  @override
  String get silPlanNoPattern =>
      'This roster of care has no agreed weekly pattern to plan';

  @override
  String get silActivateRoCTooltip => 'Activate roster of care';

  @override
  String get silRoCActivated => 'Roster of Care activated successfully.';

  @override
  String get silConsentRequiredTitle => 'Service Agreement Required';

  @override
  String get silConsentRequiredSubtitle =>
      'NDIS rules require an active signed Service Agreement before activating a SIL Roster of Care.';

  @override
  String get silEmergencyBypass => 'Emergency Consent Bypass';

  @override
  String get silBypassReasonHint =>
      'Enter clinical or crisis emergency justification';

  @override
  String get silBypassDone => 'Consent bypassed & Roster of Care activated.';

  @override
  String get silGenerateInvoiceTooltip => 'Generate invoice';

  @override
  String get silInvoiceNotBillable =>
      'Only an active roster of care can be invoiced';

  @override
  String get silInvoiceDialogTitle => 'Generate invoice';

  @override
  String silPlannedShiftsDone(Object created) {
    return 'Planned $created shift(s)';
  }

  @override
  String silSkippedShifts(int count) {
    return '$count already existed';
  }

  @override
  String get silRoCNoProperty =>
      'This roster of care has no SIL property attached, so its shifts cannot be rostered. Attach a property first.';

  @override
  String get silBillingPeriod => 'Billing period';

  @override
  String get silDueDateOptional => 'Due date (optional)';

  @override
  String get silDueDateDefault => 'Default: 30 days after the period';

  @override
  String get silRouteNdiaClaim => ' · NDIA claim (CSV)';

  @override
  String get silRoutePlanManagerPdf => ' · plan manager PDF';

  @override
  String get silRouteParticipantPdf => ' · participant PDF';

  @override
  String silInvoiceCreated(Object number) {
    return 'Invoice $number created';
  }

  @override
  String get silViewAction => 'View';

  @override
  String silInvoiceFailed(Object error) {
    return 'Failed to generate invoice: $error';
  }

  @override
  String get silPropertyRosterTooltip => 'Roster';

  @override
  String get silPropertyRooms => 'Rooms';

  @override
  String get silPropertyOccupy => 'Occupy';

  @override
  String get silPropertyVacate => 'Vacate';

  @override
  String get silPropertyOccupied => 'Occupied';

  @override
  String get silPropertyVacant => 'Vacant';

  @override
  String get silPropertyNoRooms => 'No rooms configured.';

  @override
  String get silPropertyNoClients => 'No clients available.';

  @override
  String get silPropertyNoVacantRooms => 'No vacant rooms.';

  @override
  String get silPropertyCreateOccupancy => 'Create occupancy';

  @override
  String get silPropertyRoomLabel => 'Room';

  @override
  String silRosterTitle(Object propertyName) {
    return 'Roster · $propertyName';
  }

  @override
  String get silRosterPublish => 'Publish';

  @override
  String silRosterWeek(Object weekIso) {
    return 'Week of $weekIso';
  }

  @override
  String get silRosterBuildFromShifts => 'Build from shifts';

  @override
  String get silRosterWarnings => 'Ratio warnings';

  @override
  String get silRosterEmpty =>
      'No roster for this week.\nTap the refresh icon to build from shifts.';

  @override
  String silRosterStaffCount(int assigned, int required) {
    return 'staff $assigned/$required';
  }

  @override
  String get silRosterAssign => 'Assign';

  @override
  String get silRosterAssignWorker => 'Assign support worker';

  @override
  String get silRosterNoEmployees => 'No employees available to assign.';

  @override
  String silRosterAssignedTo(Object name) {
    return 'Assigned $name.';
  }

  @override
  String get silRosterAssignFailed => 'Assignment failed.';

  @override
  String get clientDetailsUnavailable =>
      'Client details aren\'t available for this shift yet.';

  @override
  String get ndisClaiming => 'NDIS Claiming';

  @override
  String get ndisClaimingDesc =>
      'Generate bulk payment request CSVs and reconcile results.';

  @override
  String get noteTemplates => 'Note Templates';

  @override
  String get noteTemplatesDesc =>
      'Define the structured shift-note templates workers complete.';

  @override
  String ndisPlanTitle(Object clientName) {
    return 'NDIS Plan — $clientName';
  }

  @override
  String get ndisPlanDescription =>
      'The plan period and budget gate NDIA-managed invoices. Claims cannot exceed the remaining budget.';

  @override
  String get planStart => 'Plan start';

  @override
  String get planEnd => 'Plan end';

  @override
  String planStartDate(Object date) {
    return 'Start $date';
  }

  @override
  String planEndDate(Object date) {
    return 'End $date';
  }

  @override
  String get planBudget => 'Total plan budget (AUD)';

  @override
  String get planBudgetInvalid => 'Enter a valid non-negative amount';

  @override
  String get planDocumentName => 'Plan document name (optional)';

  @override
  String get planDocumentUrl => 'Plan document URL (optional)';

  @override
  String get planNotes => 'Notes (optional)';

  @override
  String get planAttachDocument => 'Attach plan document';

  @override
  String planSelectedFile(Object fileName) {
    return 'Selected: $fileName';
  }

  @override
  String planUploadFailed(Object error) {
    return 'Failed to upload the plan document: $error';
  }

  @override
  String get planUpdated => 'NDIS plan updated.';

  @override
  String get planSaveFailed => 'Failed to update the NDIS plan.';

  @override
  String get planCancel => 'Cancel';

  @override
  String get planSave => 'Save Plan';

  @override
  String get planCategoryBudgets => 'Category budgets (optional)';

  @override
  String get planCategoryNumber => 'Cat';

  @override
  String get planCategoryName => 'Category name';

  @override
  String get planCategoryAmount => 'Budget';

  @override
  String get planAddCategory => 'Add category';

  @override
  String get planRemoveCategory => 'Remove category';

  @override
  String get applyPrice => 'Apply Price';

  @override
  String get applyToEntireOrganization => 'Apply to entire organization';

  @override
  String get applyToThisClientOnly => 'Apply to this client only';

  @override
  String get chooseHowToShareInvoice =>
      'Choose how you want to share this invoice:';

  @override
  String get generatingInvoicesPleaseWait =>
      'Generating invoices... Please wait.';

  @override
  String get invoiceFrequencyAnnually => 'Annually';

  @override
  String get invoiceFrequencyFortnightly => 'Fortnightly';

  @override
  String get invoiceFrequencyMonthly => 'Monthly';

  @override
  String get invoiceFrequencyQuarterly => 'Quarterly';

  @override
  String get invoiceFrequencyWeekly => 'Weekly';

  @override
  String get ndisPriceCapInformation => 'NDIS Price Cap Information';

  @override
  String get organizationDataUnavailable => 'Organization data is unavailable';

  @override
  String get paymentSubmittedSuccessfully => 'Payment submitted successfully';

  @override
  String get saveAsCustomPricing => 'Save as custom pricing';

  @override
  String get saveThisPriceForFutureUse => 'Save this price for future use';

  @override
  String get shareLink => 'Share Link';

  @override
  String get sharePdf => 'Share PDF';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get ndisPriceCapExplanation =>
      'This is the maximum price allowed by NDIS for this support item. Prices above this cap may require additional justification or approval.';

  @override
  String get close => 'Close';

  @override
  String get export => 'Export';

  @override
  String get optimize => 'Optimize';

  @override
  String get organizationContextUnavailable =>
      'Organization context is unavailable';

  @override
  String get performanceTrends => 'Performance Trends';

  @override
  String get reportExportFailed => 'Report export failed';

  @override
  String get runAudit => 'Run Audit';

  @override
  String get runScenario => 'Run Scenario';

  @override
  String get scenarioAnalysisFailed => 'Scenario analysis failed';

  @override
  String get scenarioComparison => 'Scenario Comparison';

  @override
  String get viewReport => 'View Report';

  @override
  String get whatIf => 'What-If';

  @override
  String get bulkPaymentRequestCsv => 'Bulk Payment Request CSV';

  @override
  String get claimBatchGenerated => 'Claim batch generated.';

  @override
  String get csvCopiedToClipboard => 'CSV copied to clipboard.';

  @override
  String get generatedCsvReady => 'Generated CSV ready';

  @override
  String get importAction => 'Import';

  @override
  String get importResultsFile => 'Import results file';

  @override
  String get markClaimBatchSubmitted => 'Mark claim batch submitted';

  @override
  String get markSubmitted => 'Mark submitted';

  @override
  String get recordNdiaPayment => 'Record NDIA payment';

  @override
  String get recordPayment => 'Record payment';

  @override
  String get resubmitRejected => 'Resubmit rejected';

  @override
  String get savePayment => 'Save payment';

  @override
  String get add => 'Add';

  @override
  String get create => 'Create';

  @override
  String get createNewStakeholder => 'Create new stakeholder';

  @override
  String get fundingType => 'Funding type';

  @override
  String get link => 'Link';

  @override
  String get linkAStakeholderToSetFundingType =>
      'Link a stakeholder to set the funding type.';

  @override
  String get linkExistingStakeholder => 'Link existing stakeholder';

  @override
  String get linkStakeholder => 'Link stakeholder';

  @override
  String get newStakeholder => 'New stakeholder';

  @override
  String get primary => 'Primary';

  @override
  String get primaryContact => 'Primary contact';

  @override
  String get stakeholderCreatedLinkToClient =>
      'Stakeholder created. Link it to the client.';

  @override
  String get stakeholderLinked => 'Stakeholder linked.';

  @override
  String get approve => 'APPROVE';

  @override
  String get assign => 'ASSIGN';

  @override
  String get bulkActions => 'Bulk Actions';

  @override
  String get generateCaps => 'GENERATE';

  @override
  String get groupByClient => 'Group by client';

  @override
  String get preview => 'PREVIEW';

  @override
  String get push => 'Push';

  @override
  String get reject => 'REJECT';

  @override
  String get retryCaps => 'RETRY';

  @override
  String get runSuggestFirstToPickWorkers =>
      'Run SUGGEST first to pick workers';

  @override
  String get schedule => 'SCHEDULE';

  @override
  String get sendNow => 'SEND NOW';

  @override
  String get sms => 'SMS';

  @override
  String get suggest => 'SUGGEST';

  @override
  String get suggestionsLoaded => 'Suggestions loaded';

  @override
  String get actionSuccessful => 'Action successful!';

  @override
  String get addSection => 'Add section';

  @override
  String get calculatingMileage => 'Calculating mileage...';

  @override
  String get categorizingExpense => 'Categorizing expense...';

  @override
  String get checkingExpensePolicy => 'Checking expense policy...';

  @override
  String get checkingFileAvailability => 'Checking file availability...';

  @override
  String get chooseNoteTemplate => 'Choose a note template';

  @override
  String get couldNotOpenMaps => 'Could not open maps application';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get deactivateTemplateQuestion => 'Deactivate template?';

  @override
  String get downloadingFile => 'Downloading file...';

  @override
  String get failedToLoadOnboardingStatus => 'Failed to load onboarding status';

  @override
  String get finalizeApproveOnboarding => 'Finalize & Approve Onboarding';

  @override
  String get imageLoadError => 'Image Load Error';

  @override
  String get noDocumentsUploaded => 'No documents uploaded.';

  @override
  String get noPendingOnboardings => 'No pending onboardings';

  @override
  String get noRecordSelected => 'No record selected';

  @override
  String get noShiftsAvailable => 'No Shifts Available';

  @override
  String get noShiftsFoundForClient => 'No shifts found for this client.';

  @override
  String get onboardingFinalized => 'Onboarding Finalized';

  @override
  String get onboardingSubmitted => 'Onboarding Submitted!';

  @override
  String get openInBrowser => 'Open in Browser';

  @override
  String get openingCameraForReceiptScan =>
      'Opening camera for receipt scan...';

  @override
  String get payNowCaps => 'PAY NOW';

  @override
  String get pdfReadyChooseDownloads =>
      'PDF ready. Choose Files/Downloads to save a copy.';

  @override
  String get pendingOnboardings => 'Pending Onboardings';

  @override
  String get requiredLabel => 'Required';

  @override
  String get saveNote => 'Save note';

  @override
  String get selectShift => 'Select Shift';

  @override
  String get shareComingSoon => 'Share functionality coming soon';

  @override
  String get submitDisputeCaps => 'SUBMIT DISPUTE';

  @override
  String get swapOfferCreated => 'Swap offer created!';

  @override
  String get templateLabel => 'Template';

  @override
  String get templateNameRequired => 'Template name is required.';

  @override
  String get timerResumedSuccessfully => 'Timer resumed successfully';

  @override
  String get timerStartedSuccessfully => 'Timer started successfully';

  @override
  String get viewAllHistory => 'View all history';

  @override
  String get anErrorOccurredTryAgain => 'An error occurred. Please try again.';

  @override
  String get applyCaps => 'APPLY';

  @override
  String get assignmentUpdatedSuccessfully => 'Assignment updated successfully';

  @override
  String get assignWorkerBeforeBillingTravel =>
      'Assign a worker before billing travel.';

  @override
  String get autoBillTrips => 'Auto-bill trips';

  @override
  String get autoFillRequiresShiftData =>
      'Auto-fill feature requires shift data';

  @override
  String get autoFillShifts => 'AUTO-FILL SHIFTS';

  @override
  String get billCancellation => 'Bill cancellation';

  @override
  String get billTravel => 'Bill travel';

  @override
  String get bsbMustBeSixDigits =>
      'BSB must be exactly 6 digits (format: XXX-XXX).';

  @override
  String get cancelAndBill => 'Cancel & bill';

  @override
  String get cancelCaps => 'CANCEL';

  @override
  String get cannotDeleteBusinessMissingId =>
      'Cannot delete this business because ID is missing.';

  @override
  String get cannotDeleteClientMissingId =>
      'Cannot delete this client because ID is missing.';

  @override
  String get cannotEditBusinessMissingId =>
      'Cannot edit this business because ID is missing.';

  @override
  String get cannotRestoreClientMissingId =>
      'Cannot restore this client because ID is missing.';

  @override
  String get clientIdMissingUnableToOpenCareTeam =>
      'Client ID is missing. Unable to open Care Team.';

  @override
  String get clientIdMissingUnableToOpenFamilyAccess =>
      'Client ID is missing. Unable to open Family Access.';

  @override
  String get closeCaps => 'CLOSE';

  @override
  String get completeStripeSetup => 'COMPLETE STRIPE SETUP';

  @override
  String get confirmCaps => 'CONFIRM';

  @override
  String get disconnectCaps => 'DISCONNECT';

  @override
  String get disconnectStripeCaps => 'DISCONNECT STRIPE';

  @override
  String get disconnectStripeQuestion => 'Disconnect Stripe?';

  @override
  String get disconnectStripeBody =>
      'This will remove the linked Stripe account. Clients will no longer be able to pay invoices online until you reconnect a Stripe account.';

  @override
  String get employeeSignature => 'Employee Signature';

  @override
  String get fixedRate => 'Fixed Rate';

  @override
  String get generatingComplianceReport => 'Generating compliance report...';

  @override
  String get identifiedThreeTimesThisWeek => 'Identified 3 times this week.';

  @override
  String get leaveRequestSubmitted => 'Leave request submitted';

  @override
  String get loadingComplianceTrends => 'Loading compliance trends...';

  @override
  String get loadingExpiringDocuments => 'Loading expiring documents...';

  @override
  String get noComplianceDataAvailable => 'No compliance data available';

  @override
  String get noDemandForecastAvailable => 'No demand forecast available';

  @override
  String get noMatchingNdisItems => 'No matching NDIS items found.';

  @override
  String get noOvertimeData => 'No Overtime Data';

  @override
  String get noReliabilityData => 'No Reliability Data';

  @override
  String get noRevenueForecastAvailable => 'No revenue forecast available';

  @override
  String get nsccShortNotice => 'NSCC — short notice cancellation';

  @override
  String get nsdhDidNotShow => 'NSDH — did not show / no access';

  @override
  String get optimizeRoutes => 'OPTIMIZE ROUTES';

  @override
  String get pleaseEnterSixDigitCode => 'Please enter the 6-digit code.';

  @override
  String get pleaseEnterValidPrice => 'Please enter a valid price';

  @override
  String get pleaseFillAllFields => 'Please fill in all fields correctly.';

  @override
  String get pleaseSatisfyAllPasswordRequirements =>
      'Please satisfy all password requirements.';

  @override
  String get pleaseSelectDates => 'Please select dates';

  @override
  String get providerTravel => 'Provider travel';

  @override
  String get requestApproved => 'Request approved';

  @override
  String get requestDeclined => 'Request declined';

  @override
  String get resetSubscriptionDev => 'RESET SUBSCRIPTION (DEV)';

  @override
  String get runningComplianceScan => 'Running compliance scan...';

  @override
  String get selectPayrollPeriod => 'Select Payroll Period';

  @override
  String get selectShiftCaps => 'SELECT SHIFT';

  @override
  String get sessionDataMissing => 'Session data missing. Please log in again.';

  @override
  String get shiftClaimedWaitingApproval =>
      'Shift claimed! Waiting for approval.';

  @override
  String get tripApprovedSuccessfully => 'Trip approved successfully';

  @override
  String get tripRejectedSuccessfully => 'Trip rejected successfully';

  @override
  String get useYyyyMmFormat => 'Use YYYY-MM format (example: 2026-02).';

  @override
  String get userEmailNotFound => 'Error: User email not found.';

  @override
  String get backgroundLocation => 'Background Location';

  @override
  String get continueAction => 'Continue';

  @override
  String get copyCaps => 'COPY';

  @override
  String get couldNotLaunchFileUrl => 'Could not launch file URL';

  @override
  String get deleteCertification => 'Delete Certification';

  @override
  String get deleteThisChecklistQuestion => 'Delete this checklist?';

  @override
  String get deleteThisRequirementQuestion => 'Delete this requirement?';

  @override
  String get deleteThisTrainingModuleQuestion => 'Delete this training module?';

  @override
  String get enableLocation => 'Enable Location';

  @override
  String get exportGeneratedSuccessfully => 'Export generated successfully';

  @override
  String get grant => 'Grant';

  @override
  String get iUnderstand => 'I understand';

  @override
  String get locationAccessNeeded => 'Location Access Needed';

  @override
  String get noSupportItemRetrieved => 'No support item retrieved';

  @override
  String get notNow => 'Not Now';

  @override
  String get openInApp => 'Open in app';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get organizationDetailsUnavailable =>
      'Organization details are not available yet.';

  @override
  String get pdfSavedSuccessfully => 'PDF saved successfully';

  @override
  String get securityWarning => 'Security warning';

  @override
  String get select => 'Select';

  @override
  String get sessionExpiredSignInAgain =>
      'Session expired. Please sign in again.';

  @override
  String get skipLimitedFeatures => 'Skip (Limited Features)';

  @override
  String get storagePermissionRequired => 'Storage Permission Required';

  @override
  String get viewFile => 'View File';

  @override
  String get confirm => 'Confirm';

  @override
  String get retry => 'Retry';

  @override
  String get cancellationBillingFailed => 'Cancellation billing failed.';

  @override
  String get cancellationInvoiced => 'Cancellation invoiced.';

  @override
  String cancellationInvoicedAmount(Object amount) {
    return 'Cancellation invoiced · $amount';
  }

  @override
  String get shiftCancelledNoFee => 'Shift cancelled. No fee applied.';

  @override
  String get participantFallback => 'Participant';

  @override
  String get silInvoiceReadyTitle => 'SIL invoice ready';

  @override
  String get silReplayBadge => 'Replayed';

  @override
  String get silDispatchAction => 'Dispatch';

  @override
  String silDispatchConfirmTitle(Object number) {
    return 'Dispatch invoice $number?';
  }

  @override
  String get silDispatchConfirmBody =>
      'Email this invoice PDF to the recipient on file for this participant?';

  @override
  String get silDispatchSend => 'Send';

  @override
  String silDispatchSuccess(Object number) {
    return 'Invoice $number dispatched';
  }

  @override
  String silDispatchFailed(Object message) {
    return 'Dispatch failed: $message';
  }

  @override
  String get silDispatchError => 'Unknown error';

  @override
  String silDispatchEmailFailed(Object number, Object message) {
    return 'Invoice $number was recorded as sent, but the email could not be delivered: $message';
  }

  @override
  String get silAbsencesAction => 'Absences';

  @override
  String get silAbsencesTitle => 'SIL absences';

  @override
  String get silAbsenceRecorded => 'Absence recorded';

  @override
  String get silAbsenceEnded => 'Absence ended';

  @override
  String silAbsenceSaveFailed(Object message) {
    return 'Could not save absence: $message';
  }

  @override
  String silAbsenceLoadFailed(Object message) {
    return 'Could not load absences: $message';
  }

  @override
  String get silAbsenceEmpty => 'No absences recorded for this resident.';

  @override
  String get silAbsenceRecordAction => 'Record absence';

  @override
  String get silAbsenceEndAction => 'End absence';

  @override
  String get silAbsenceReason => 'Reason';

  @override
  String get silAbsenceReasonHospital => 'Hospital';

  @override
  String get silAbsenceReasonFamilyLeave => 'Family leave';

  @override
  String get silAbsenceReasonHoliday => 'Holiday';

  @override
  String get silAbsenceReasonTransition => 'Transition / moving house';

  @override
  String get silAbsenceStartDate => 'Start date';

  @override
  String get silAbsenceEndDate => 'End date (optional)';

  @override
  String get silAbsenceStillAway => 'Still away (no end date yet)';

  @override
  String get silAbsenceOngoing => 'Ongoing';

  @override
  String get silAbsenceMaxClaimableDays => 'Max claimable days';

  @override
  String get silAbsenceNotesHint => 'e.g. Admitted to hospital — cardiology';

  @override
  String silAbsenceClaimableRemaining(Object days) {
    return '$days claimable days left';
  }

  @override
  String get silAbsenceEndConfirmTitle => 'End this absence?';

  @override
  String get silAbsenceEndConfirmBody =>
      'Mark the absence as ending today. Remaining claimable days stop accruing against the 28-day leave allowance.';

  @override
  String silAbsenceClaimedDays(Object days, Object max) {
    return 'Claimed $days of $max days';
  }

  @override
  String get silSignIntro =>
      'Record digital e-signature and auto-link the NDIS Service Agreement:';

  @override
  String get silSignatoryNameHint => 'e.g. John Doe';

  @override
  String get silRoleParticipant => 'Participant';

  @override
  String get silRoleGuardian => 'Guardian / Nominee';

  @override
  String get silRolePlanManager => 'Plan Manager';

  @override
  String get silRoleProviderRep => 'Provider authorized rep';

  @override
  String get silBoardLodgingLabel => 'Board & lodging (\$/week, optional)';

  @override
  String get silBoardLodgingHint => '0.00';

  @override
  String get silDigitalConsentConfirm =>
      'I confirm digital acceptance and consent has been received.';

  @override
  String get silSignAndAccept => 'Sign & Accept';

  @override
  String get silQuoteAcceptedServiceAgreement =>
      'Quote accepted (Service Agreement active)';

  @override
  String get sleepoverCheckTitle => 'Sleepover shift check';

  @override
  String get sleepoverDisturbanceQuestion =>
      'Were you disturbed or required to perform active work during this sleepover shift?';

  @override
  String get sleepoverNoQuiet => 'No (quiet)';

  @override
  String get sleepoverYesDisturbed => 'Yes (disturbed)';

  @override
  String get sleepoverDisturbanceMinutes => 'Total disturbance (minutes)';

  @override
  String get sleepoverMinutesHint => 'e.g. 45 or 90';

  @override
  String get sleepoverDisturbanceReason => 'Reason for disturbance';

  @override
  String get sleepoverDisturbanceReasonHint =>
      'e.g. Participant assistance, medication';

  @override
  String get sleepoverConversionWarning =>
      'Disturbance exceeds 60 minutes. Under SCHADS Clause 25.7, this converts to Active Night.';

  @override
  String get irregularSilToggle => 'Irregular SIL / Crisis Support';

  @override
  String get irregularSilToggleSubtitle =>
      'Flag as unplanned crisis/irregular SIL shift requiring NDIA PACE justification';

  @override
  String get irregularSilReasonLabel => 'Irregular SIL reason';

  @override
  String get irregularSilCrisisEvent => 'Crisis event';

  @override
  String get irregularSilHospitalDischarge => 'Hospital discharge';

  @override
  String get irregularSilPrnBehavioral => 'PRN behavioural support';

  @override
  String get irregularSilUnplannedAbsenceCover => 'Unplanned absence cover';

  @override
  String get paceCrisisJustificationLabel => 'PACE crisis justification *';

  @override
  String get paceCrisisJustificationHint =>
      'Enter clinical / crisis justification notes for NDIA audit';

  @override
  String get paceCrisisJustificationRequired =>
      'Crisis justification notes are required for irregular SIL';

  @override
  String get incidentReportRefLabel => 'Incident report reference (optional)';

  @override
  String get incidentReportRefHint => 'e.g. INC-2026-03-441';

  @override
  String get cancellationReason => 'Cancellation reason';

  @override
  String get noticeHours => 'Notice (hours)';

  @override
  String get subscriptionConfirmTitle => 'Confirm your subscription';

  @override
  String get subscriptionConfirmBody =>
      'You\'re about to start a paid subscription. Your payment method will be charged. Do you want to continue?';

  @override
  String get subscriptionRestoreEmpty =>
      'No previous purchases found to restore.';

  @override
  String get subscriptionActiveBanner => 'Your subscription is active.';

  @override
  String get subscriptionPendingTitle => 'Payment pending';

  @override
  String get subscriptionPendingMessage =>
      'Your payment is still processing. We\'ll activate your subscription as soon as it completes — no need to purchase again.';

  @override
  String get subscriptionDevTools => 'Developer tools';

  @override
  String get subscriptionPriceUnavailable => 'Price unavailable';

  @override
  String subscriptionConfirmStore(String store) {
    return 'This purchase is completed through $store.';
  }

  @override
  String get subscriptionConfirmPlayNotice =>
      'If your Google account is set up as a Play license tester you will NOT be charged. Otherwise Google Play will charge your saved payment method and the subscription renews until you cancel it.';

  @override
  String get subscriptionConfirmGenericNotice =>
      'Your saved payment method will be charged and the subscription renews until you cancel it.';

  @override
  String get subscriptionUnavailable =>
      'Subscriptions are unavailable right now.';

  @override
  String get subscriptionPurchaseStoreFailed =>
      'The store could not complete the purchase. Please try again.';

  @override
  String get subscriptionPurchaseStartFailed =>
      'We could not start the purchase. Please try again.';

  @override
  String get subscriptionRestoreFailed =>
      'We could not restore your purchases. Please try again.';

  @override
  String get subscriptionOrgUnavailable =>
      'We could not load your organisation. Please reopen the screen.';

  @override
  String get subscriptionDevResetSuccess =>
      'Subscription reset (dev build). You can subscribe again.';

  @override
  String get subscriptionDevResetFailed =>
      'Could not reset the subscription. Please try again.';

  @override
  String get subscriptionActivated =>
      'Your subscription is active. All features are unlocked.';

  @override
  String notificationsUnreadCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread notifications',
      one: '$count unread notification',
    );
    return '$_temp0';
  }

  @override
  String get notificationsLoading => 'Loading notifications…';

  @override
  String get notificationsLoadError => 'Couldn\'t load notifications';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptyMessage =>
      'You\'re all caught up! New notifications will appear here.';

  @override
  String get notificationsMarkAsRead => 'Mark as read';

  @override
  String get notificationsDelete => 'Delete';

  @override
  String verifyOtpSubtitle(String email) {
    return 'We sent a 6-digit code to $email. Enter it below to continue.';
  }

  @override
  String verifyOtpResendSent(String email) {
    return 'A new code was sent to $email.';
  }

  @override
  String get changePasswordCurrentField => 'Current password';

  @override
  String get changePasswordNewField => 'New password';

  @override
  String get changePasswordConfirmField => 'Confirm new password';

  @override
  String get passwordRuleMinLength => 'At least 8 characters';

  @override
  String get passwordRuleUppercase => 'At least one uppercase letter';

  @override
  String get passwordRuleDigit => 'At least one number';

  @override
  String get passwordRuleSpecial => 'At least one special character';

  @override
  String get passwordDetailsSection => 'Password details';

  @override
  String get securePasswordUpdate => 'Secure password update';

  @override
  String get passwordRulesSection => 'Password rules';

  @override
  String get reenterNewPassword => 'Re-enter new password';

  @override
  String get forgotPasswordCheckEmailTitle => 'Check your email';

  @override
  String forgotPasswordEnterCode(String email) {
    return 'Enter the 6-digit code sent to $email';
  }

  @override
  String get forgotPasswordAntiEnumeration =>
      'If an account exists for this email address, a reset code has been sent.';

  @override
  String get aiGeneratedContentNotice =>
      'This content was drafted with AI assistance. Please review it carefully before sending — AI can make mistakes.';

  @override
  String get aiAssistedBadge => 'AI-assisted';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String channelsEnabled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels enabled',
      one: '1 channel enabled',
    );
    return '$_temp0';
  }

  @override
  String get notificationsRead => 'Read';

  @override
  String get timeRangeLast7Days => 'Last 7 days';

  @override
  String get timeRangeLast90Days => 'Last 90 days';

  @override
  String get checklistProgressSaved => 'Checklist progress saved';

  @override
  String get checklistProgressSaveFailed =>
      'Could not save checklist progress. Please try again.';

  @override
  String get payrollAdjustmentsTitle => 'Payroll Adjustments';

  @override
  String get payrollTabAudit => 'Audit Trail';

  @override
  String get payrollTabNew => 'New Adjustment';

  @override
  String get payrollTabBenchmarks => 'Benchmarks';

  @override
  String get payrollRetry => 'Retry';

  @override
  String get payrollNoAdjustments =>
      'No payroll adjustments yet. Create one from the New Adjustment tab.';

  @override
  String get payrollReverted =>
      'Adjustment reverted — exact pay rates restored';

  @override
  String get payrollConfirmRevertTitle => 'Revert adjustment?';

  @override
  String get payrollConfirmRevertBody =>
      'This restores every affected employee\'s exact pay state from before the adjustment. A documented reason is required and recorded in the audit trail.';

  @override
  String get payrollRevertReasonLabel => 'Reason for reverting';

  @override
  String get payrollRevertReasonHint =>
      'e.g. Rate applied in error; superseded by correction';

  @override
  String get payrollRevertButton => 'Revert';

  @override
  String get payrollStatusDraft => 'DRAFT';

  @override
  String get payrollStatusApplied => 'APPLIED';

  @override
  String get payrollStatusReverted => 'REVERTED';

  @override
  String get payrollAffectedEmployees => 'affected employees';

  @override
  String get payrollEffectiveDate => 'Effective date';

  @override
  String get payrollReason => 'Reason';

  @override
  String get payrollAuditTrail => 'Audit trail';

  @override
  String get payrollCreatedByLabel => 'Created by';

  @override
  String get payrollAppliedByLabel => 'Applied by';

  @override
  String get payrollRevertedByLabel => 'Reverted by';

  @override
  String get payrollSkipped => 'Skipped';

  @override
  String get payrollNewIntro =>
      'Raise pay for your workforce by a percentage. Every adjustment is documented (who, when, why) and fully auditable — and can be reverted exactly.';

  @override
  String get payrollAdjustmentName => 'Adjustment name';

  @override
  String get payrollAdjustmentNameHint => 'e.g. Dec 2026 SCHADS home-care rise';

  @override
  String get payrollPercentRaise => 'Percentage raise (%)';

  @override
  String get payrollPercentHint => 'e.g. 15';

  @override
  String get payrollScope => 'Who it affects';

  @override
  String get payrollScopeAll => 'Everyone';

  @override
  String get payrollScopeLevels => 'By pay point';

  @override
  String get payrollLevelsHint =>
      'Pay points, comma-separated (e.g. 2.3, 2.4, 3.1)';

  @override
  String get payrollPickDate => 'Pick effective date';

  @override
  String get payrollReasonHint =>
      'Why is this raise happening? (min 10 characters — recorded permanently)';

  @override
  String get payrollPreviewButton => 'Preview impact';

  @override
  String get payrollAffectedPreview => 'Affected employees (preview)';

  @override
  String get payrollCreateDraft => 'Save draft';

  @override
  String get payrollCreateAndApply => 'Create & apply';

  @override
  String get payrollValidationName =>
      'Give the adjustment a name (min 3 characters)';

  @override
  String get payrollValidationPercent =>
      'Enter a raise percentage between 0.01% and 100%';

  @override
  String get payrollValidationDate => 'Pick an effective date';

  @override
  String get payrollValidationLevels => 'Enter at least one pay point';

  @override
  String get payrollValidationReason =>
      'A reason of at least 10 characters is required';

  @override
  String get payrollCreateFailed => 'Could not create the adjustment';

  @override
  String get payrollDraftCreated =>
      'Draft saved — apply it from the Audit Trail tab';

  @override
  String get payrollConfirmApplyTitle => 'Apply this raise?';

  @override
  String get payrollConfirmApplyBody =>
      'This updates employee pay records immediately for shifts on/after the effective date. Historical payslips keep their original rates. This action is auditable and can be reverted.';

  @override
  String get payrollApplyButton => 'Apply';

  @override
  String get payrollApplied => 'Adjustment applied';

  @override
  String get payrollBenchmarkTitle => 'Pay vs NDIA cost model';

  @override
  String get payrollBenchmarkModel => 'Model';

  @override
  String get payrollBenchmarkWorkforce => 'Workforce';

  @override
  String get payrollBenchmarkedLabel => 'Benchmarked';

  @override
  String get payrollBenchmarkUnmappedLabel => 'Unmapped';

  @override
  String get payrollBelowCostLabel => 'Below cost';

  @override
  String get payrollBenchmarkReference => 'Reference cap';

  @override
  String get payrollBenchmarkReferenceFallback =>
      'Reference cap: not configured';

  @override
  String get payrollAverageHeadroom => 'Average headroom under cap';

  @override
  String get payrollBenchmarkByLevel => 'By DSW level';

  @override
  String payrollBelowCostAlert(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count employees are',
      one: '1 employee is',
    );
    return '$_temp0 paid below the NDIA modelled cost of delivery. Review them for a raise.';
  }

  @override
  String get payrollBenchmarkEmployees => 'Employees';

  @override
  String get payrollCurrentRate => 'Current';

  @override
  String get payrollBelowCostShort => 'BELOW COST';

  @override
  String get payrollAboveCostShort => 'OK';

  @override
  String get payrollHeadroom => 'Headroom';

  @override
  String get payrollModelCost => 'Model cost';

  @override
  String get payrollEmployeeFallback => 'Employee';

  @override
  String get payrollUnknownUser => 'Unknown user';

  @override
  String get payrollUnmappedChip => 'Not in model';

  @override
  String get priceConsentsTitle => 'Price Change Consents';

  @override
  String get priceConsentsRetry => 'Retry';

  @override
  String get priceConsentsNew => 'New campaign';

  @override
  String get priceConsentsNone =>
      'No price-change campaigns yet. Create one to start collecting participant agreements.';

  @override
  String get priceConsentsEffective => 'Effective';

  @override
  String get priceConsentsParticipants => 'participants';

  @override
  String get priceConsentsAgreed => 'Agreed';

  @override
  String get priceConsentsDeclined => 'Declined';

  @override
  String get priceConsentsPending => 'Pending';

  @override
  String get priceConsentsNoResponse => 'No response';

  @override
  String get priceConsentsStatusDraft => 'DRAFT';

  @override
  String get priceConsentsStatusSent => 'SENT';

  @override
  String get priceConsentsStatusClosed => 'CLOSED';

  @override
  String get priceConsentsNewTitle => 'Campaign title';

  @override
  String get priceConsentsNewTitleHint =>
      'e.g. NDIS price update — December 2026';

  @override
  String get priceConsentsNewDescription => 'Description (why)';

  @override
  String get priceConsentsNewDescriptionHint =>
      'What changes, when, and why — recorded permanently (min 10 chars)';

  @override
  String get priceConsentsNewItems => 'Support items (optional)';

  @override
  String get priceConsentsNewItemsHint =>
      'Comma-separated NDIS item numbers affected';

  @override
  String get priceConsentsPickDate => 'Pick effective date';

  @override
  String get priceConsentsCreateDraft => 'Create draft';

  @override
  String get priceConsentsCreated =>
      'Campaign draft created — review and send it';

  @override
  String get priceConsentsCreateFailed => 'Could not create the campaign';

  @override
  String get priceConsentsValidationTitle =>
      'Campaign title must be at least 3 characters';

  @override
  String get priceConsentsValidationDescription =>
      'A description of at least 10 characters is required';

  @override
  String get priceConsentsValidationDate => 'Pick an effective date';

  @override
  String get priceConsentsSend => 'Send to participants';

  @override
  String get priceConsentsSent => 'Campaign sent to participants';

  @override
  String get priceConsentsRemind => 'Send reminders';

  @override
  String get priceConsentsReminded => 'Reminders sent';

  @override
  String get priceConsentsClose => 'Close campaign';

  @override
  String get priceConsentsCloseReason => 'Reason for closing';

  @override
  String get priceConsentsCloseReasonHint =>
      'e.g. Price update superseded by corrected schedule';

  @override
  String get priceConsentsClosed => 'Campaign closed';

  @override
  String get priceConsentsItems => 'Items';

  @override
  String get priceConsentsDetail => 'Participant consents';

  @override
  String get priceConsentsUnknownParticipant => 'Participant';

  @override
  String get priceConsentsRecord => 'Record';

  @override
  String get priceConsentsRecordTitle => 'Record consent';

  @override
  String get priceConsentsMethodAdmin => 'Admin recorded';

  @override
  String get priceConsentsMethodPaper => 'Paper form';

  @override
  String get priceConsentsMethodEmail => 'Email';

  @override
  String get priceConsentsMethodPhone => 'Phone';

  @override
  String get priceConsentsEvidence => 'Evidence / where recorded';

  @override
  String get priceConsentsEvidenceHint =>
      'e.g. Signed paper form filed with client';

  @override
  String get priceConsentsValidationEvidence =>
      'An evidence note of at least 10 characters is required';

  @override
  String get priceConsentsSave => 'Save';

  @override
  String get priceConsentsSectionTitle => 'Price changes';

  @override
  String priceConsentsSectionPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count price changes need your response',
      one: '1 price change needs your response',
    );
    return '$_temp0';
  }

  @override
  String get priceConsentsSectionAllDone =>
      'All price changes acknowledged. Thank you.';

  @override
  String get priceConsentsAgree => 'Agree';

  @override
  String get priceConsentsDecline => 'Decline';

  @override
  String get priceConsentsConfirmAgree =>
      'Agree to the new prices from the effective date shown?';

  @override
  String get priceConsentsConfirmDecline =>
      'Decline the new prices? Your provider may need to discuss alternatives with you.';

  @override
  String get priceConsentsResponded => 'Response recorded';

  @override
  String invoiceRegClampedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count line items were adjusted to the unregistered-provider maximum rate',
      one: '1 line item was adjusted to the unregistered-provider maximum rate',
    );
    return '$_temp0';
  }

  @override
  String invoiceRegBlockedExcluded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items were excluded: unregistered providers cannot invoice them',
      one: '1 item was excluded: unregistered providers cannot invoice it',
    );
    return '$_temp0';
  }

  @override
  String get invoiceRegBlockedTitle => 'Items requiring confirmation';

  @override
  String get invoiceRegBlockedBody =>
      'Unregistered providers cannot invoice the following items. Include them anyway?';

  @override
  String get invoiceRegReasonLabel => 'Reason for including';

  @override
  String get invoiceRegReasonHint =>
      'e.g. care-plan requirement confirmed with participant';

  @override
  String get invoiceRegInclude => 'Include anyway';

  @override
  String get addBusinessIntro =>
      'A business is a company you work with - typically the plan management business your client uses. It is registered under your organisation and linked to clients; it is not your provider organisation, which is set up in Organisation Details.';

  @override
  String get clientBusinessLinkSection => 'Plan Management Business';

  @override
  String get clientBusinessLinkLabel => 'Link a business';

  @override
  String get clientBusinessLinkHint =>
      'Select the business this client uses for plan management (added via Add Business). Leave empty if the client self-manages.';

  @override
  String get businessesSubtitle =>
      'Businesses registered under your organisation, e.g. clients\' plan management businesses.';

  @override
  String get organisationDetailsHelper =>
      'Your provider organisation. Businesses you register for clients (e.g. plan management) are added under Get Started - Add Business.';

  @override
  String get silTabAgreements => 'Agreements';

  @override
  String get silAgreementsTitle => 'Service agreements';

  @override
  String get silAgreementsDesc =>
      'Custom and auto-generated agreements with holiday-rated totals';

  @override
  String get silAgreementNew => 'New agreement';

  @override
  String get silAgreementEmpty =>
      'No service agreements yet. Create one for a participant.';

  @override
  String get silAgreementWizardTitle => 'New service agreement';

  @override
  String get silAgreementStepParties => 'Parties';

  @override
  String get silAgreementStepSupports => 'Supports & pricing';

  @override
  String get silAgreementStepPeriod => 'Period & holidays';

  @override
  String get silAgreementStepClauses => 'Clauses';

  @override
  String get silAgreementStepReview => 'Review';

  @override
  String get silAgreementNext => 'Next';

  @override
  String get silAgreementBack => 'Back';

  @override
  String get silAgreementSaveDraft => 'Save draft';

  @override
  String get silAgreementParticipant => 'Participant';

  @override
  String get silAgreementOneParticipantHint =>
      'One participant per agreement; add a guardian or nominee where appointed.';

  @override
  String get silAgreementEffectiveFrom => 'Effective from';

  @override
  String get silAgreementEffectiveTo => 'Effective to';

  @override
  String get silAgreementState => 'State / territory';

  @override
  String get silAgreementBoardWeekly => 'Board & lodging (weekly)';

  @override
  String get silAgreementPaymentFrequency => 'Payment frequency';

  @override
  String get silAgreementSupportItem => 'Support item number';

  @override
  String get silAgreementHoursWeek => 'Hours / week';

  @override
  String get silAgreementUnitPrice => 'Unit price';

  @override
  String get silAgreementPattern => 'Weekly pattern';

  @override
  String get silAgreementShiftType => 'Shift type';

  @override
  String get silAgreementAddLine => 'Add support line';

  @override
  String get silAgreementRemoveLine => 'Remove support line';

  @override
  String get silAgreementPeriodHint => 'Leave blank for the 52-week baseline';

  @override
  String get silAgreementStartDate => 'Start date';

  @override
  String get silAgreementEndDate => 'End date';

  @override
  String get silAgreementStarterClauses => 'Starter clauses';

  @override
  String get silAgreementClauseLibraryHint =>
      'Editable starter set for the state; edit any clause.';

  @override
  String get silAgreementPreview => 'Preview calculation';

  @override
  String get silAgreementPreviewFailed => 'Could not calculate the preview.';

  @override
  String get silAgreementWeeklyTotal => 'Weekly total';

  @override
  String get silAgreementPeriodTotal => 'Period total';

  @override
  String get silAgreementAnnualised => 'Annualised (52 weeks)';

  @override
  String get silAgreementBaselineAnnual => '52-week baseline';

  @override
  String get silAgreementWeeks => 'Weeks';

  @override
  String get silAgreementYears => 'Years';

  @override
  String get silAgreementHolidayRated => 'Holiday-rated dates';

  @override
  String get silAgreementGstFree => 'GST-free (P2)';

  @override
  String get silAgreementSaved => 'Service agreement saved.';

  @override
  String get silAgreementSaveFailed => 'Could not save the agreement.';

  @override
  String get silAgreementSignExternally => 'Mark externally signed';

  @override
  String get silAgreementSignExternallyTitle => 'Mark externally signed';

  @override
  String get silAgreementSignExternallyHint =>
      'Attach the signed PDF, confirm the signatory, and activate the agreement.';

  @override
  String get silAgreementAttachPdf => 'Attach signed PDF';

  @override
  String get silAgreementPdfAttached => 'Signed PDF attached';

  @override
  String get silAgreementPdfRequired => 'Attach the signed PDF first.';

  @override
  String get silAgreementAlreadySigned => 'Agreement marked as signed.';

  @override
  String get silAgreementSignatoryName => 'Signatory name';

  @override
  String get silAgreementExternal => 'Externally signed';

  @override
  String get silAgreementBuilt => 'Built in app';

  @override
  String get silAgreementNoPeriod => '52-week baseline';

  @override
  String get silAgreementBoardContribution =>
      'Board & lodging (participant contribution)';

  @override
  String get silAgreementHistory => 'History';

  @override
  String get silAgreementNoLines => 'Add at least one support line.';

  @override
  String get silAgreementRecalc => 'Recalculate';

  @override
  String get silAgreementReviewHint =>
      'Check the calculation and clauses before saving.';

  @override
  String get silAgreementClauseState => 'State starter set';

  @override
  String get silAgreementClauseTitle => 'Title';

  @override
  String get silAgreementClauseBody => 'Clause text';

  @override
  String get silAgreementView => 'View agreement';

  @override
  String get silAgreementClose => 'Close';

  @override
  String get silAgreementSignedPdf => 'Signed agreement PDF';

  @override
  String get silAgreementSourceLabel => 'Source';

  @override
  String get silAgreementLineLabel => 'Support line';

  @override
  String get silAgreementPeriod => 'Agreement period';

  @override
  String get silAgreementPublicHolidayNote =>
      'Scheduled supports that fall on a public holiday are billed at the NDIS Public Holiday item price (never removed or replaced).';

  @override
  String get silAgreementPhFallback => 'base rate fallback';

  @override
  String get silAgreementsSectionTitle => 'Your service agreements';

  @override
  String get silAgreementSignTitle => 'Sign your service agreement';

  @override
  String get silAgreementSignDone => 'Agreement signed. It is now active.';

  @override
  String get silAgreementSignFailed =>
      'Could not sign the agreement. Try again.';

  @override
  String get silAgreementSendForSignature => 'Send for signature';

  @override
  String get silAgreementSentForSignature => 'Agreement sent for signature.';

  @override
  String get silAgreementSendFailed =>
      'Could not send the agreement for signature.';

  @override
  String get silAgreementSharePdf => 'Share PDF';

  @override
  String get silAgreementPdfShareFailed =>
      'Could not create the agreement PDF.';

  @override
  String get silAgreementPendingSignature => 'Awaiting your signature';

  @override
  String get silAgreementPhNote => 'Holiday-rated dates';

  @override
  String get silAgreementTerm => 'Term';

  @override
  String get silClauseLibraryTitle => 'Clause library';

  @override
  String get silClauseLibraryDesc =>
      'Reusable clauses your organisation owns. Inserting one copies it into the agreement, so signed agreements stay frozen.';

  @override
  String get silClauseLibraryNew => 'New clause';

  @override
  String get silClauseLibraryEdit => 'Edit clause';

  @override
  String get silClauseLibraryEmpty =>
      'No clauses yet. Add one, or import the state starter set.';

  @override
  String get silClauseLibraryImportStarter => 'Import starter set';

  @override
  String get silClauseLibraryImportHint =>
      'Import the built-in starter clauses for a state. Existing clauses are skipped.';

  @override
  String silClauseLibraryImportDone(Object created, Object skipped) {
    return 'Imported $created clauses ($skipped already existed).';
  }

  @override
  String get silClauseLibraryTitleLabel => 'Clause title';

  @override
  String get silClauseLibraryBodyLabel => 'Clause text';

  @override
  String get silClauseLibraryStateLabel => 'State / territory';

  @override
  String get silClauseLibraryAllStates => 'All states';

  @override
  String get silClauseLibraryShowInactive => 'Show inactive';

  @override
  String get silClauseLibraryInsert => 'Insert from library';

  @override
  String get silClauseLibraryInsertTitle => 'Insert a clause';

  @override
  String get silClauseLibraryInserted => 'Clause inserted.';

  @override
  String get silClauseLibraryDelete => 'Deactivate clause';

  @override
  String get silClauseLibraryDeactivated => 'Clause deactivated.';

  @override
  String get silClauseLibrarySaved => 'Clause saved.';

  @override
  String get silClauseLibrarySaveFailed => 'Could not save the clause.';

  @override
  String get silClauseLibraryNoActive =>
      'No active clauses in the library yet.';

  @override
  String get silClauseLibraryManage => 'Clause library';

  @override
  String get silAgreementNomineeName => 'Guardian / nominee (optional)';

  @override
  String get silAgreementNomineeHint => 'Guardian or nominee name';
}
