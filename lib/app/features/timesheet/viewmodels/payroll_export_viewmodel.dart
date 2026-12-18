import 'dart:async';
import 'dart:io';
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
    );
  }
}

class PayrollExportResult {
  final String filename;
  final PayrollExportSummary summary;

  const PayrollExportResult({required this.filename, required this.summary});
}

final payrollExportViewModelProvider =
    AsyncNotifierProvider<PayrollExportViewModel, PayrollExportResult?>(() {
      return PayrollExportViewModel();
    });

class PayrollExportViewModel extends AsyncNotifier<PayrollExportResult?> {
  late ApiMethod _apiMethod;

  @override
  FutureOr<PayrollExportResult?> build() {
    _apiMethod = ref.watch(app_providers.apiMethodProvider);
    return null;
  }

  Future<void> exportPayroll({
    required DateTime startDate,
    required DateTime endDate,
    required String organizationId,
    String payFrequency = 'fortnightly',
    DateTime? payDate,
  }) async {
    state = const AsyncValue.loading();
    try {
      final response = await _apiMethod.exportPayrollReport(
        organizationId: organizationId,
        startDate: formatDateKey(startDate),
        endDate: formatDateKey(endDate),
        payFrequency: payFrequency,
        payDate: payDate == null ? null : formatDateKey(payDate),
      );

      if (response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>? ?? const {};
        final csvContent = data['csv'] as String?;
        final filename = data['filename']?.toString() ?? 'payroll_export.csv';
        final summary = PayrollExportSummary.fromJson(
          (data['summary'] as Map?)?.cast<String, dynamic>() ?? const {},
        );

        if (csvContent != null && csvContent.isNotEmpty) {
          await _saveAndShareFile(csvContent, filename);
          state = AsyncValue.data(
            PayrollExportResult(filename: filename, summary: summary),
          );
        } else {
          state = AsyncValue.error(
            'No CSV content received',
            StackTrace.current,
          );
        }
      } else {
        state = AsyncValue.error(
          response['message'] ?? 'Export failed',
          StackTrace.current,
        );
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> _saveAndShareFile(String content, String filename) async {
    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$filename');
      await file.writeAsString(content);

      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: 'Payroll Export'),
      );
    } catch (e) {
      throw Exception('Failed to save file: $e');
    }
  }
}
