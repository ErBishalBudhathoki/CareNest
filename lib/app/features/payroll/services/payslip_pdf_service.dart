import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/payslip_models.dart';

class PayslipPdf {
  final Uint8List bytes;
  final String filename;

  const PayslipPdf({required this.bytes, required this.filename});
}

/// Renders a persisted [Payslip] as an A4 PDF.
class PayslipPdfService {
  static final _currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');

  Future<PayslipPdf> generate(Payslip payslip) async {
    final doc = pw.Document();
    final generatedAt = payslip.generatedAt?.toLocal();
    final generatedLabel = generatedAt == null
        ? ''
        : DateFormat('dd/MM/yyyy HH:mm').format(generatedAt);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _header(payslip),
          pw.SizedBox(height: 16),
          _employeeBlock(payslip),
          pw.SizedBox(height: 16),
          _sectionTitle('EARNINGS'),
          _lineTable(
            [
              for (final line in payslip.earningLines)
                (
                  label: line.label,
                  detail: line.hours > 0
                      ? '${line.hours.toStringAsFixed(2)} hrs'
                      : '',
                  amount: line.amount,
                ),
            ],
            totalLabel: 'Gross pay',
            totalAmount: payslip.grossPay,
          ),
          if (payslip.allowanceLines.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _sectionTitle('ALLOWANCES'),
            _lineTable(
              [
                for (final line in payslip.allowanceLines)
                  (label: line.label, detail: '', amount: line.amount),
              ],
              totalLabel: 'Total allowances',
              totalAmount: payslip.allowances['total'] as double? ?? 0,
            ),
          ],
          pw.SizedBox(height: 12),
          _sectionTitle('DEDUCTIONS & SUPERANNUATION'),
          _lineTable(
            [
              (label: 'PAYG withholding', detail: '', amount: payslip.paygTax),
              (
                label: 'Superannuation guarantee (SG)',
                detail: payslip.superFund.isNotEmpty
                    ? '${payslip.superFund}${payslip.superMemberNumber.isNotEmpty ? ' · Member ${payslip.superMemberNumber}' : ''}'
                    : (payslip.superMemberNumber.isNotEmpty
                          ? 'Member ${payslip.superMemberNumber}'
                          : ''),
                amount: payslip.superannuation,
              ),
            ],
            totalLabel: 'Net pay',
            totalAmount: payslip.netPay,
          ),
          pw.SizedBox(height: 12),
          _sectionTitle('YEAR TO DATE'),
          _lineTable(
            [
              (label: 'Gross earnings', detail: '', amount: payslip.ytdGross),
              (label: 'PAYG tax', detail: '', amount: payslip.ytdTax),
              (label: 'Superannuation', detail: '', amount: payslip.ytdSuper),
            ],
            totalLabel: null,
            totalAmount: null,
          ),
          pw.SizedBox(height: 12),
          _sectionTitle('LEAVE'),
          _leaveTable(payslip),
          pw.SizedBox(height: 4),
          pw.Text(
            'Hours. Taken = approved leave in this pay period. '
            'Accrued = this pay period accrual. Balance = available leave balance.',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
          ),
          if (payslip.anomalies.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _sectionTitle('SHIFT NOTES'),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final note in payslip.anomalies)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3),
                    child: pw.Text(
                      '- $note',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
              ],
            ),
          ],
          pw.SizedBox(height: 24),
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Status: ${payslip.status.toUpperCase()}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text(
                generatedLabel.isEmpty ? '' : 'Generated $generatedLabel',
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final safeName = payslip.employeeName.isEmpty
        ? 'payslip'
        : payslip.employeeName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    final filename =
        'Payslip_${safeName}_${payslip.periodStart}_${payslip.periodEnd}.pdf';
    return PayslipPdf(bytes: bytes, filename: filename);
  }

  pw.Widget _header(Payslip payslip) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              payslip.employerName.isEmpty ? 'Employer' : payslip.employerName,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            if (payslip.employerAbn.isNotEmpty)
              pw.Text(
                'ABN ${payslip.employerAbn}',
                style: const pw.TextStyle(fontSize: 9),
              ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'PAYSLIP',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              '${payslip.periodStart} to ${payslip.periodEnd}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _employeeBlock(Payslip payslip) {
    final rows = <(String, String)>[
      ('Employee', payslip.employeeName),
      ('Email', payslip.employeeEmail),
      ('Employment type', payslip.employmentType),
      ('Base rate', '${_currency.format(payslip.baseRate)} / hour'),
      ('Pay frequency', payslip.payFrequency),
      ('Pay date', payslip.payDate),
    ];
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 1)),
      child: pw.Column(
        children: [
          for (final (label, value) in rows)
            pw.Row(
              children: [
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
                ),
                pw.Expanded(
                  child: pw.Text(
                    value.isEmpty ? '-' : value,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _lineTable(
    List<({String label, String detail, double amount})> rows, {
    required String? totalLabel,
    required double? totalAmount,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(width: 0.5),
      columnWidths: const {
        0: pw.FlexColumnWidth(4),
        1: pw.FlexColumnWidth(2),
        2: pw.FlexColumnWidth(2),
      },
      children: [
        for (final row in rows)
          pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  row.label,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  row.detail,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  _currency.format(row.amount),
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        if (totalLabel != null && totalAmount != null)
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  totalLabel,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(''),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  _currency.format(totalAmount),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  pw.Widget _leaveTable(Payslip payslip) {
    String fmt(double value) => value.toStringAsFixed(2);
    return pw.Table(
      border: pw.TableBorder.all(width: 0.5),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            for (final heading in [
              'Type',
              'Taken',
              'Accrued (period)',
              'Balance (available)',
            ])
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(
                  heading,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        pw.TableRow(
          children: [
            for (final value in [
              'Annual leave (hrs)',
              fmt(payslip.annualLeaveTaken),
              fmt(payslip.annualLeaveAccrued),
              fmt(payslip.annualLeaveBalance),
            ])
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
              ),
          ],
        ),
        pw.TableRow(
          children: [
            for (final value in [
              'Personal leave (hrs)',
              fmt(payslip.personalLeaveTaken),
              fmt(payslip.personalLeaveAccrued),
              fmt(payslip.personalLeaveBalance),
            ])
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
              ),
          ],
        ),
      ],
    );
  }
}
