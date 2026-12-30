/// Models for the Client Invoice Run screen (`POST /api/invoice/period-generate`).
class ClientInvoiceRunWarning {
  final String code;
  final String message;
  final String clientEmail;
  final String? supportItemNumber;
  final String? serviceDate;

  const ClientInvoiceRunWarning({
    required this.code,
    required this.message,
    this.clientEmail = '',
    this.supportItemNumber,
    this.serviceDate,
  });

  factory ClientInvoiceRunWarning.fromJson(Map<String, dynamic> json) {
    return ClientInvoiceRunWarning(
      code: json['code']?.toString() ?? 'warning',
      message: json['message']?.toString() ?? '',
      clientEmail: json['clientEmail']?.toString() ?? '',
      supportItemNumber: json['supportItemNumber']?.toString(),
      serviceDate: json['serviceDate']?.toString(),
    );
  }

  bool get isBlocking =>
      code == 'blocked_category' ||
      code == 'missing_price' ||
      code == 'invoice_failed' ||
      code == 'sil_blocked_unregistered' ||
      code == 'sil_failed' ||
      code == 'sil_skipped' ||
      code == 'client_not_found';
}

class ClientInvoiceRunLine {
  final String supportItemNumber;
  final String supportItemName;
  final double quantity;
  final double unitPrice;
  final double totalPrice;
  final String timeBand;
  final String date;

  const ClientInvoiceRunLine({
    required this.supportItemNumber,
    required this.supportItemName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.timeBand,
    required this.date,
  });

  factory ClientInvoiceRunLine.fromJson(Map<String, dynamic> json) {
    double num_(dynamic value) => (value as num?)?.toDouble() ?? 0;
    final meta =
        (json['pricingMetadata'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ClientInvoiceRunLine(
      supportItemNumber:
          (json['supportItemNumber'] ?? json['ndisItemNumber'])?.toString() ??
          '',
      supportItemName:
          (json['supportItemName'] ?? json['ndisItemName'])?.toString() ?? '',
      quantity: num_(json['quantity']),
      unitPrice: num_(json['unitPrice'] ?? json['price']),
      totalPrice: num_(json['totalPrice']),
      timeBand: meta['timeBand']?.toString() ?? '',
      date: _dateKey(json['date']),
    );
  }

  static String _dateKey(dynamic value) {
    if (value == null) return '';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}

class ClientInvoiceRunInvoice {
  final String kind; // 'ndis' | 'sil'
  final String status; // generated | preview | existing | failed
  final String clientId;
  final String clientEmail;
  final String clientName;
  final String? invoiceId;
  final String? invoiceNumber;
  final String? rosterOfCareId;
  final List<ClientInvoiceRunLine> lineItems;
  final double subtotal;
  final double totalAmount;
  final String? error;
  final String? errorCode;

  const ClientInvoiceRunInvoice({
    required this.kind,
    required this.status,
    required this.clientId,
    required this.clientEmail,
    required this.clientName,
    this.invoiceId,
    this.invoiceNumber,
    this.rosterOfCareId,
    this.lineItems = const [],
    this.subtotal = 0,
    this.totalAmount = 0,
    this.error,
    this.errorCode,
  });

  factory ClientInvoiceRunInvoice.fromJson(Map<String, dynamic> json) {
    double num_(dynamic value) => (value as num?)?.toDouble() ?? 0;
    return ClientInvoiceRunInvoice(
      kind: json['kind']?.toString() ?? 'ndis',
      status: json['status']?.toString() ?? 'preview',
      clientId: json['clientId']?.toString() ?? '',
      clientEmail: json['clientEmail']?.toString() ?? '',
      clientName: json['clientName']?.toString() ?? '',
      invoiceId: json['invoiceId']?.toString(),
      invoiceNumber: json['invoiceNumber']?.toString(),
      rosterOfCareId: json['rosterOfCareId']?.toString(),
      lineItems:
          (json['lineItems'] as List?)
              ?.whereType<Map>()
              .map(
                (m) => ClientInvoiceRunLine.fromJson(m.cast<String, dynamic>()),
              )
              .toList() ??
          const [],
      subtotal: num_(json['subtotal']),
      totalAmount: num_(json['totalAmount']),
      error: json['error']?.toString(),
      errorCode: json['errorCode']?.toString(),
    );
  }

  String get displayName => clientName.isNotEmpty
      ? clientName
      : (clientEmail.isNotEmpty ? clientEmail : 'Client');
}

class ClientInvoiceRunSummary {
  final int clientsConsidered;
  final int clientsWithInvoices;
  final int invoicesGenerated;
  final int invoicesExisting;
  final int invoicesFailed;
  final int invoicesPreview;
  final int silInvoices;
  final int lineItems;
  final double subtotal;
  final double totalAmount;
  final int warnings;

  const ClientInvoiceRunSummary({
    required this.clientsConsidered,
    required this.clientsWithInvoices,
    required this.invoicesGenerated,
    required this.invoicesExisting,
    required this.invoicesFailed,
    required this.invoicesPreview,
    required this.silInvoices,
    required this.lineItems,
    required this.subtotal,
    required this.totalAmount,
    required this.warnings,
  });

  factory ClientInvoiceRunSummary.fromJson(Map<String, dynamic> json) {
    int int_(String key) => (json[key] as num?)?.toInt() ?? 0;
    double num_(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return ClientInvoiceRunSummary(
      clientsConsidered: int_('clientsConsidered'),
      clientsWithInvoices: int_('clientsWithInvoices'),
      invoicesGenerated: int_('invoicesGenerated'),
      invoicesExisting: int_('invoicesExisting'),
      invoicesFailed: int_('invoicesFailed'),
      invoicesPreview: int_('invoicesPreview'),
      silInvoices: int_('silInvoices'),
      lineItems: int_('lineItems'),
      subtotal: num_('subtotal'),
      totalAmount: num_('totalAmount'),
      warnings: int_('warnings'),
    );
  }
}

class ClientInvoiceRunResult {
  final bool success;
  final bool preview;
  final String from;
  final String to;
  final bool isRegistered;
  final String registrationStatus;
  final List<ClientInvoiceRunInvoice> invoices;
  final ClientInvoiceRunSummary summary;
  final List<ClientInvoiceRunWarning> warnings;
  final String? errorCode;
  final String? error;

  const ClientInvoiceRunResult({
    required this.success,
    required this.preview,
    required this.from,
    required this.to,
    required this.isRegistered,
    required this.registrationStatus,
    required this.invoices,
    required this.summary,
    required this.warnings,
    this.errorCode,
    this.error,
  });

  factory ClientInvoiceRunResult.fromJson(Map<String, dynamic> json) {
    final period =
        (json['period'] as Map?)?.cast<String, dynamic>() ?? const {};
    final registration =
        (json['registration'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ClientInvoiceRunResult(
      success: json['success'] == true,
      preview: json['preview'] == true,
      from: period['from']?.toString() ?? '',
      to: period['to']?.toString() ?? '',
      isRegistered: registration['isRegistered'] != false,
      registrationStatus: registration['status']?.toString() ?? '',
      invoices:
          (json['invoices'] as List?)
              ?.whereType<Map>()
              .map(
                (m) =>
                    ClientInvoiceRunInvoice.fromJson(m.cast<String, dynamic>()),
              )
              .toList() ??
          const [],
      summary: ClientInvoiceRunSummary.fromJson(
        (json['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      warnings:
          (json['warnings'] as List?)
              ?.whereType<Map>()
              .map(
                (m) =>
                    ClientInvoiceRunWarning.fromJson(m.cast<String, dynamic>()),
              )
              .toList() ??
          const [],
      errorCode: json['errorCode']?.toString(),
      error: (json['error'] ?? json['message'])?.toString(),
    );
  }
}
