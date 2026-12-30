import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import '../models/payslip_models.dart';
import '../services/payslip_pdf_service.dart';

class PayslipsState {
  final List<Payslip> payslips;
  final bool isGenerating;
  final String? error;

  const PayslipsState({
    this.payslips = const [],
    this.isGenerating = false,
    this.error,
  });

  PayslipsState copyWith({
    List<Payslip>? payslips,
    bool? isGenerating,
    String? error,
  }) {
    return PayslipsState(
      payslips: payslips ?? this.payslips,
      isGenerating: isGenerating ?? this.isGenerating,
      error: error,
    );
  }
}

final payslipsViewModelProvider =
    AsyncNotifierProvider<PayslipsViewModel, PayslipsState>(
      PayslipsViewModel.new,
    );

class PayslipsViewModel extends AsyncNotifier<PayslipsState> {
  late ApiMethod _apiMethod;
  final PayslipPdfService _pdfService = PayslipPdfService();
  bool _pickerOpen = false;

  @override
  Future<PayslipsState> build() async {
    _apiMethod = ref.watch(app_providers.apiMethodProvider);
    return _fetchPayslips();
  }

  Future<PayslipsState> _fetchPayslips() async {
    final response = await _apiMethod.listPayslipRecords();
    if (response['success'] == true) {
      final data =
          (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
      final list = (data['payslips'] as List?) ?? const [];
      return PayslipsState(
        payslips: list
            .whereType<Map>()
            .map((m) => Payslip.fromJson(m.cast<String, dynamic>()))
            .toList(),
      );
    }
    return PayslipsState(
      error: response['message']?.toString() ?? 'Failed to load payslips',
    );
  }

  Future<void> reload() async {
    state = AsyncValue.data(await _fetchPayslips());
  }

  Future<bool> generate({
    required String organizationId,
    required DateTime startDate,
    required DateTime endDate,
    String payFrequency = 'fortnightly',
    DateTime? payDate,
  }) async {
    final current = state.value ?? const PayslipsState();
    state = AsyncValue.data(current.copyWith(isGenerating: true));
    try {
      final response = await _apiMethod.generatePayslipRecords(
        organizationId: organizationId,
        startDate: formatDateKey(startDate),
        endDate: formatDateKey(endDate),
        payFrequency: payFrequency,
        payDate: payDate == null ? null : formatDateKey(payDate),
      );
      if (response['success'] == true) {
        state = AsyncValue.data(await _fetchPayslips());
        return true;
      }
      state = AsyncValue.data(
        current.copyWith(
          isGenerating: false,
          error:
              response['message']?.toString() ?? 'Failed to generate payslips',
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

  /// Renders the payslip PDF (used for saving, sharing and emailing).
  Future<PayslipPdf> renderPdf(Payslip payslip) =>
      _pdfService.generate(payslip);

  /// Renders the payslip PDF and opens the system "Save to" picker. Returns
  /// the saved location, or null when the user cancelled (never an error).
  Future<String?> downloadPdf(Payslip payslip) async {
    if (_pickerOpen) return null;
    _pickerOpen = true;
    try {
      final pdf = await _pdfService.generate(payslip);
      try {
        return await FilePicker.saveFile(
          dialogTitle: 'Save payslip',
          fileName: pdf.filename,
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
          bytes: Uint8List.fromList(pdf.bytes),
        );
      } on PlatformException catch (e) {
        if (isPickerCancel(e)) return null;
        rethrow;
      }
    } finally {
      _pickerOpen = false;
    }
  }

  /// Renders the payslip PDF and opens the system share sheet.
  Future<void> sharePdf(Payslip payslip) async {
    final pdf = await _pdfService.generate(payslip);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${pdf.filename}');
    await file.writeAsBytes(pdf.bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Payslip ${payslip.periodLabel}',
      ),
    );
  }
}
