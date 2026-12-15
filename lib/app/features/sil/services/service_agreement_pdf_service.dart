import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:carenest/app/features/sil/models/sil_models.dart';

/// Builds a shareable PDF artefact of a custom SIL service agreement: parties,
/// supports (with public-holiday-resolved unit prices), the period/weeks/years
/// calculation snapshot, clause sections, and the signature/history record.
class ServiceAgreementPdfService {
  Future<File> generateAgreementPdf({
    required SILServiceAgreement agreement,
    required String clientName,
    String providerName = '',
  }) async {
    final pdf = pw.Document();
    final calc = agreement.calculation;
    final totals = calc?.totals;
    final sections = agreement.sections;
    final calcPeriod = calc?.period;
    final periodLabel = calcPeriod == null
        ? '52-week baseline'
        : '${calcPeriod.from} to ${calcPeriod.to}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Service Agreement',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${agreement.agreementNumber} · ${agreement.status}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Parties', style: _heading),
          pw.SizedBox(height: 4),
          pw.Text(
            'Provider: ${providerName.isEmpty ? 'Your provider' : providerName}',
          ),
          pw.Text('Participant: $clientName'),
          pw.Text(
            'Effective: ${agreement.effectiveFrom.split('T').first}'
            '${agreement.effectiveTo == null ? ' (ongoing)' : ' to ${agreement.effectiveTo!.split('T').first}'}',
          ),
          if (calc?.state != null && calc!.state.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text('State / territory: ${calc.state}'),
          ],
          pw.SizedBox(height: 14),
          if (calc != null && calc.lines.isNotEmpty) ...[
            pw.Text('Supports and public-holiday pricing', style: _heading),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Item',
                'Type',
                'Hrs/wk',
                'Base',
                'Public holiday',
                'PH dates',
                'Period',
              ],
              data: [
                for (final line in calc.lines)
                  [
                    line.supportNumber,
                    line.shiftType,
                    line.hoursPerWeek.toStringAsFixed(1),
                    '\$${line.unitPrice.toStringAsFixed(2)}',
                    line.phUnitPrice == null
                        ? '-'
                        : '\$${line.phUnitPrice!.toStringAsFixed(2)}'
                              '${line.phSupportNumber.isEmpty ? '' : '\n${line.phSupportNumber}'}',
                    '${line.phOccurrences}',
                    '\$${line.periodAmount.toStringAsFixed(2)}',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
            ),
            pw.SizedBox(height: 10),
            if (calc.phOccurrences.isNotEmpty) ...[
              pw.Text(
                'Holiday-rated dates (billed at the NDIS Public Holiday item price)',
                style: _subHeading,
              ),
              pw.SizedBox(height: 4),
              pw.TableHelper.fromTextArray(
                headers: const [
                  'Date',
                  'Scheduled item',
                  'PH item',
                  'PH price',
                ],
                data: [
                  for (final o in calc.phOccurrences)
                    [
                      o.date,
                      o.supportNumber,
                      o.phSupportNumber.isEmpty ? '-' : o.phSupportNumber,
                      '\$${o.phUnitPrice.toStringAsFixed(2)}',
                    ],
                ],
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
              ),
              pw.SizedBox(height: 10),
            ],
          ],
          if (totals != null) ...[
            pw.Text('Calculation summary', style: _heading),
            pw.SizedBox(height: 4),
            pw.TableHelper.fromTextArray(
              headers: const ['Measure', 'Value'],
              data: [
                ['Weekly hours', totals.weeklyHours.toStringAsFixed(1)],
                ['Weekly total', '\$${totals.weeklyAmount.toStringAsFixed(2)}'],
                ['Period', '$periodLabel (${totals.periodDays} days)'],
                [
                  'Actual weeks in period',
                  totals.periodWeeks.toStringAsFixed(2),
                ],
                ['Years in period', totals.years.toStringAsFixed(2)],
                ['Period total', '\$${totals.periodAmount.toStringAsFixed(2)}'],
                [
                  'Annualised (from period)',
                  '\$${totals.annualisedAmount.toStringAsFixed(2)}',
                ],
                [
                  '52-week baseline',
                  '\$${totals.baselineAnnualisedAmount.toStringAsFixed(2)}',
                ],
                [
                  'GST',
                  totals.gstFree
                      ? '\$0.00 (GST-free, P2)'
                      : '\$${totals.gstAmount.toStringAsFixed(2)}',
                ],
                if (totals.boardAndLodgingWeekly > 0)
                  [
                    'Board & lodging (participant contribution)',
                    '\$${totals.boardAndLodgingPeriod.toStringAsFixed(2)} for the period '
                        '(weekly \$${totals.boardAndLodgingWeekly.toStringAsFixed(2)})',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 14),
          ],
          if (sections.isNotEmpty) ...[
            pw.Text('Terms and clauses', style: _heading),
            pw.SizedBox(height: 4),
            for (final section in sections) ...[
              pw.Text(
                section.title.isEmpty ? section.key : section.title,
                style: _subHeading,
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                section.body,
                style: const pw.TextStyle(fontSize: 9.5, height: 1.35),
              ),
              pw.SizedBox(height: 10),
            ],
            pw.SizedBox(height: 6),
          ],
          pw.Divider(),
          pw.SizedBox(height: 6),
          pw.Text('Signatures', style: _heading),
          pw.SizedBox(height: 4),
          if (agreement.signedByName.isNotEmpty)
            pw.Text(
              '${agreement.signedByName} '
              '(${agreement.signedByRole})'
              '${agreement.signedAt == null ? '' : ' · signed ${agreement.signedAt!.split('T').first}'}',
            )
          else
            pw.Text('Not yet signed.'),
          if (agreement.history.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text('History', style: _subHeading),
            for (final entry in agreement.history)
              pw.Text(
                '${entry.at?.split('T').first ?? ''} · ${entry.action}'
                '${entry.by.isEmpty ? '' : ' · ${entry.by}'}',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
          ],
        ],
      ),
    );

    final outputDir = await getApplicationDocumentsDirectory();
    final safeNumber = agreement.agreementNumber.replaceAll(
      RegExp(r'[^A-Za-z0-9_-]'),
      '_',
    );
    final file = File('${outputDir.path}/ServiceAgreement_$safeNumber.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}

final _heading = pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold);
final _subHeading = pw.TextStyle(
  fontSize: 10.5,
  fontWeight: pw.FontWeight.bold,
);
