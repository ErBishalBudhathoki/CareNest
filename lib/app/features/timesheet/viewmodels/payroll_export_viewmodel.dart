import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../utils/payroll_export_period.dart';

/// Totals returned alongside the CSV so the UI can preview the payroll run.
class PayrollExportSummary {
  final int employees;
  final double totalHours;
  final double totalGrossPay;
  final double totalTax;
  final double totalSuper;
  final double totalNetPay;
  final double totalAllowances;
  final int anomalies;
  final String periodStart;
  final String periodEnd;
  final String payDate;
  final String payFrequency;
  final String format;

  const PayrollExportSummary({
    required this.employees,
    required this.totalHours,
    required this.totalGrossPay,
    required this.totalTax,
    required this.totalSuper,
    required this.totalNetPay,
    required this.totalAllowances,
    required this.anomalies,
    required this.periodStart,
    required this.periodEnd,
    required this.payDate,
    required this.payFrequency,
    this.format = 'standard',
  });

  factory PayrollExportSummary.fromJson(Map<String, dynamic> json) {
    double num_(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return PayrollExportSummary(
      employees: (json['employees'] as num?)?.toInt() ?? 0,
      totalHours: num_('totalHours'),
      totalGrossPay: num_('totalGrossPay'),
      totalTax: num_('totalTax'),
      totalSuper: num_('totalSuper'),
      totalNetPay: num_('totalNetPay'),
      totalAllowances: num_('totalAllowances'),
      anomalies: (json['anomalies'] as num?)?.toInt() ?? 0,
      periodStart: json['periodStart']?.toString() ?? '',
      periodEnd: json['periodEnd']?.toString() ?? '',
      payDate: json['payDate']?.toString() ?? '',
      payFrequency: json['payFrequency']?.toString() ?? '',
      format: json['format']?.toString() ?? 'standard',
    );
  }
}

/// A generated payroll export file listed in the Generated Payroll view.
class PayrollExportRecord {
  final String id;
  final String filename;
  final String format;
  final String periodStart;
  final String periodEnd;
  final String payFrequency;
  final String payDate;
  final PayrollExportSummary summary;
  final DateTime? createdAt;

  const PayrollExportRecord({
    required this.id,
    required this.filename,
    required this.format,
    required this.periodStart,
    required this.periodEnd,
    required this.payFrequency,
    required this.payDate,
    required this.summary,
    this.createdAt,
  });

  factory PayrollExportRecord.fromJson(Map<String, dynamic> json) {
    return PayrollExportRecord(
      id: json['id']?.toString() ?? '',
      filename: json['filename']?.toString() ?? 'payroll_export.csv',
      format: json['format']?.toString() ?? 'standard',
      periodStart: json['periodStart']?.toString() ?? '',
      periodEnd: json['periodEnd']?.toString() ?? '',
      payFrequency: json['payFrequency']?.toString() ?? '',
      payDate: json['payDate']?.toString() ?? '',
      summary: PayrollExportSummary.fromJson(
        (json['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class PayrollExportsState {
  final List<PayrollExportRecord> exports;
  final bool isGenerating;
  final String? error;

  const PayrollExportsState({
    this.exports = const [],
    this.isGenerating = false,
    this.error,
  });

  PayrollExportsState copyWith({
    List<PayrollExportRecord>? exports,
    bool? isGenerating,
    String? error,
  }) {
    return PayrollExportsState(
      exports: exports ?? this.exports,
      isGenerating: isGenerating ?? this.isGenerating,
      error: error,
    );
  }
}

final payrollExportViewModelProvider =
    AsyncNotifierProvider<PayrollExportViewModel, PayrollExportsState>(() {
      return PayrollExportViewModel();
    });

class PayrollExportViewModel extends AsyncNotifier<PayrollExportsState> {
  late ApiMethod _apiMethod;

  @override
  Future<PayrollExportsState> build() async {
    _apiMethod = ref.watch(app_providers.apiMethodProvider);
    return _fetchExports();
  }

  Future<PayrollExportsState> _fetchExports() async {
    final response = await _apiMethod.listPayrollExports();
    if (response['success'] == true) {
      final data = (response['data'] as List?) ?? const [];
      final records = data
          .whereType<Map>()
          .map((m) => PayrollExportRecord.fromJson(m.cast<String, dynamic>()))
          .toList();
      return PayrollExportsState(exports: records);
    }
    return PayrollExportsState(
      error: response['message']?.toString() ?? 'Failed to load payroll exports',
    );
  }

  Future<void> reload() async {
    state = AsyncValue.data(await _fetchExports());
  }

  /// Generates and stores a payroll export. Returns true on success; the new
  /// file appears at the top of the Generated Payroll list (no auto-share).
  Future<bool> generateExport({
    required DateTime startDate,
    required DateTime endDate,
    required String organizationId,
    String payFrequency = 'fortnightly',
    DateTime? payDate,
    String format = 'standard',
  }) async {
    final current = state.value ?? const PayrollExportsState();
    state = AsyncValue.data(
      current.copyWith(isGenerating: true, error: null),
    );
    try {
      final response = await _apiMethod.exportPayrollReport(
        organizationId: organizationId,
        startDate: formatDateKey(startDate),
        endDate: formatDateKey(endDate),
        payFrequency: payFrequency,
        payDate: payDate == null ? null : formatDateKey(payDate),
        format: format,
      );
      if (response['success'] == true) {
        state = AsyncValue.data(await _fetchExports());
        return true;
      }
      state = AsyncValue.data(
        current.copyWith(
          isGenerating: false,
          error: response['message']?.toString() ?? 'Export failed',
        ),
      );
      return false;
    } catch (e) {
      state = AsyncValue.data(
        current.copyWith(isGenerating: false, error: e.toString()),
      );
      return false;
    }
  }

  bool _pickerOpen = false;

  /// True when a platform error means the user backed out of the save picker
  /// (or tried to open a second picker while one is already active) rather
  /// than a real failure.
  static bool isPickerCancel(Object error) {
    if (error is! PlatformException) return false;
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code == 'cancel' ||
        code == 'cancelled' ||
        code == 'canceled' ||
        code == 'already_active' ||
        message.contains('cancel');
  }

  /// Fetches the CSV for [record] and opens the system "Save to" picker so
  /// the user chooses where to save it (Storage Access Framework on Android,
  /// document picker on iOS). Returns the saved location, or null when the
  /// user cancelled the picker. A cancel is never an error.
  Future<String?> downloadExport(PayrollExportRecord record) async {
    if (_pickerOpen) return null;
    _pickerOpen = true;
    try {
      final content = await _fetchContent(record.id);
      try {
        return await FilePicker.saveFile(
          dialogTitle: 'Save payroll export',
          fileName: content.filename,
          type: FileType.custom,
          allowedExtensions: const ['csv'],
          bytes: Uint8List.fromList(utf8.encode(content.csv)),
        );
      } on PlatformException catch (e) {
        if (isPickerCancel(e)) return null;
        rethrow;
      }
    } finally {
      _pickerOpen = false;
    }
  }

  /// Fetches the stored CSV content for [record] (used for emailing).
  Future<({String csv, String filename, String format})> fetchExportContent(
    PayrollExportRecord record,
  ) => _fetchContent(record.id);

  /// Fetches the CSV for [record] and opens the system share sheet with it.
  Future<void> shareExport(PayrollExportRecord record) async {
    final content = await _fetchContent(record.id);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${content.filename}');
    await file.writeAsString(content.csv);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(file.path, mimeType: 'text/csv'),
        ],
        subject: 'Payroll Export',
      ),
    );
  }

  Future<bool> deleteExport(PayrollExportRecord record) async {
    final response = await _apiMethod.deletePayrollExport(record.id);
    if (response['success'] == true) {
      await reload();
      return true;
    }
    state = AsyncValue.data(
      (state.value ?? const PayrollExportsState()).copyWith(
        error: response['message']?.toString() ?? 'Delete failed',
      ),
    );
    return false;
  }

  Future<({String csv, String filename, String format})> _fetchContent(
    String id,
  ) async {
    final response = await _apiMethod.downloadPayrollExport(id);
    if (response['success'] != true) {
      throw Exception(
        response['message']?.toString() ?? 'Failed to download payroll export',
      );
    }
    final data = (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final csv = data['csv'] as String?;
    if (csv == null || csv.isEmpty) {
      throw Exception('Payroll export file is empty');
    }
    return (
      csv: csv,
      filename: data['filename']?.toString() ?? 'payroll_export.csv',
      format: data['format']?.toString() ?? 'standard',
    );
  }

}
