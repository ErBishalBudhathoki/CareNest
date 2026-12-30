/// Curated 3D icon assets for Command Desk items.
///
/// Sources and licences are recorded in `assets/icons/command_desk_3d/NOTICE.txt`
/// (Microsoft Fluent Emoji 3D — MIT; 3dicons — CC0). Items without an entry
/// fall back to their Material icon.
const Map<String, String> commandDesk3dIcons = {
  // Invoicing & Claims
  'generate-invoices': 'assets/icons/command_desk_3d/receipt.png',
  'employee-invoice': 'assets/icons/command_desk_3d/file-text.png',
  'auto-invoices': 'assets/icons/command_desk_3d/sparkle.png',
  'enhanced-invoice': 'assets/icons/command_desk_3d/gem.png',
  'invoice-list': 'assets/icons/command_desk_3d/clipboard.png',
  'client-invoice-run': 'assets/icons/command_desk_3d/flash.png',
  'smart-invoicing': 'assets/icons/command_desk_3d/brain.png',
  'ndis-claiming': 'assets/icons/command_desk_3d/handshake.png',
  'price-change-consents': 'assets/icons/command_desk_3d/balance-scale.png',
  // Care & Clients
  'client-list': 'assets/icons/command_desk_3d/busts.png',
  'add-client': 'assets/icons/command_desk_3d/bust.png',
  'sil-management': 'assets/icons/command_desk_3d/house.png',
  'client-feedback': 'assets/icons/command_desk_3d/speech-balloon.png',
  'realtime-portal': 'assets/icons/command_desk_3d/satellite-antenna.png',
  'client-pricing-review': 'assets/icons/command_desk_3d/label.png',
  // Rostering & Shifts
  'schedule': 'assets/icons/command_desk_3d/calendar.png',
  'smart-scheduling': 'assets/icons/command_desk_3d/alarm-clock.png',
  'view-assignments': 'assets/icons/command_desk_3d/memo.png',
  'assign-clients': 'assets/icons/command_desk_3d/pushpin.png',
  'holidays': 'assets/icons/command_desk_3d/party-popper.png',
  'employee-tracking': 'assets/icons/command_desk_3d/map-pin.png',
  // People & Payroll
  'staff-onboarding': 'assets/icons/command_desk_3d/id-card.png',
  'certification-audit': 'assets/icons/command_desk_3d/shield.png',
  'certification-requirements': 'assets/icons/command_desk_3d/scroll.png',
  'training-management': 'assets/icons/command_desk_3d/graduation-cap.png',
  'compliance-management': 'assets/icons/command_desk_3d/check-button.png',
  'compliance-automation': 'assets/icons/command_desk_3d/robot.png',
  'requests-dashboard': 'assets/icons/command_desk_3d/inbox-tray.png',
  'leave-tracker': 'assets/icons/command_desk_3d/calendar.png',
  'shift-exchange': 'assets/icons/command_desk_3d/handshake.png',
  'advanced-payroll': 'assets/icons/command_desk_3d/money-bag.png',
  'payroll-adjustments': 'assets/icons/command_desk_3d/chart-increasing.png',
  'payroll-export': 'assets/icons/command_desk_3d/outbox-tray.png',
  'payslips': 'assets/icons/command_desk_3d/file-text.png',
  'superannuation-admin': 'assets/icons/command_desk_3d/bank.png',
  'employee-availability': 'assets/icons/command_desk_3d/calendar.png',
  'service-expectations': 'assets/icons/command_desk_3d/clipboard.png',
  'employee-pay-rates': 'assets/icons/command_desk_3d/coin.png',
  'earnings': 'assets/icons/command_desk_3d/money.png',
  'mileage': 'assets/icons/command_desk_3d/automobile.png',
  'team-dashboard': 'assets/icons/command_desk_3d/people-hugging.png',
  // Expenses
  'expense-management': 'assets/icons/command_desk_3d/credit-card.png',
  'smart-expenses': 'assets/icons/command_desk_3d/shopping-cart.png',
  'scan-invoice': 'assets/icons/command_desk_3d/camera.png',
  // Intelligence & Analytics
  'predictive-analytics': 'assets/icons/command_desk_3d/crystal-ball.png',
  'workforce-analytics': 'assets/icons/command_desk_3d/bar-chart.png',
  'workforce-optimization': 'assets/icons/command_desk_3d/rocket.png',
  'care-intelligence': 'assets/icons/command_desk_3d/stethoscope.png',
  'financial-intelligence': 'assets/icons/command_desk_3d/dollar-banknote.png',
  'bulk-actions': 'assets/icons/command_desk_3d/tools.png',
  'communication-hub': 'assets/icons/command_desk_3d/megaphone.png',
  'voice-assistant': 'assets/icons/command_desk_3d/mic.png',
  // Organisation & Setup
  'organisation-details': 'assets/icons/command_desk_3d/business.png',
  'bank-details': 'assets/icons/command_desk_3d/bank.png',
  'email-settings': 'assets/icons/command_desk_3d/mail.png',
  'payment-settings': 'assets/icons/command_desk_3d/credit-card.png',
  'pricing-management': 'assets/icons/command_desk_3d/label.png',
  'businesses': 'assets/icons/command_desk_3d/office-building.png',
  'add-business': 'assets/icons/command_desk_3d/houses.png',
  'note-templates': 'assets/icons/command_desk_3d/file.png',
  'offline-sync': 'assets/icons/command_desk_3d/cloud.png',
  'notification-settings': 'assets/icons/command_desk_3d/setting.png',
  'api-usage': 'assets/icons/command_desk_3d/antenna-bars.png',
};

String? commandDesk3dIconFor(String itemId) => commandDesk3dIcons[itemId];
