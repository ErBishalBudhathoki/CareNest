import 'dart:convert';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;

class ReportBuilderView extends ConsumerStatefulWidget {
  const ReportBuilderView({super.key});

  @override
  ConsumerState<ReportBuilderView> createState() => _ReportBuilderViewState();
}

class _ReportBuilderViewState extends ConsumerState<ReportBuilderView> {
  final List<String> _selectedMetrics = [];
  int _selectedTabIndex = 0;
  String _selectedFormat = 'PDF';
  String _selectedPeriod = 'Last 30 Days';
  String? _selectedTemplate;
  DateTime _customFrom = DateTime.now().subtract(const Duration(days: 30));
  DateTime _customTo = DateTime.now();

  static const Map<String, List<String>> _templateMetrics = {
    'Executive Summary': [
      'Business Intelligence',
      'Revenue Forecast',
      'Performance Analytics',
    ],
    'Operational Report': [
      'Workforce Planning',
      'Resource Allocation',
      'Performance Analytics',
    ],
    'Financial Analysis': ['Revenue Forecast', 'Business Intelligence'],
    'Quality Report': ['Quality Assurance', 'Performance Analytics'],
  };

  static const List<_MetricOption> _metrics = [
    _MetricOption(
      name: 'Workforce Planning',
      subtitle: 'DEMAND & HEADCOUNT FORECAST',
      typeTag: 'OPS',
      icon: Icons.people_outline,
    ),
    _MetricOption(
      name: 'Resource Allocation',
      subtitle: 'UTILISATION & SHIFT BALANCE',
      typeTag: 'OPS',
      icon: Icons.assignment_outlined,
    ),
    _MetricOption(
      name: 'Performance Analytics',
      subtitle: 'PUNCTUALITY & COMPLETION',
      typeTag: 'PERF',
      icon: Icons.trending_up,
    ),
    _MetricOption(
      name: 'Quality Assurance',
      subtitle: 'NDIS AUDIT & COMPLIANCE',
      typeTag: 'QA',
      icon: Icons.verified_outlined,
    ),
    _MetricOption(
      name: 'Business Intelligence',
      subtitle: 'EXECUTIVE KPI TELEMETRY',
      typeTag: 'BI',
      icon: Icons.business_center_outlined,
    ),
    _MetricOption(
      name: 'Revenue Forecast',
      subtitle: 'PROJECTED BILLING BANDS',
      typeTag: 'FIN',
      icon: Icons.attach_money,
    ),
  ];

  // Excel omitted: no spreadsheet package in scope; CSV opens in Excel.
  static const List<String> _formats = ['PDF', 'CSV', 'JSON'];

  static const List<_PeriodOption> _periods = [
    _PeriodOption(shortLabel: '7D', value: 'Last 7 Days'),
    _PeriodOption(shortLabel: '30D', value: 'Last 30 Days'),
    _PeriodOption(shortLabel: '90D', value: 'Last 90 Days'),
    _PeriodOption(shortLabel: '12M', value: 'Last 12 Months'),
    _PeriodOption(shortLabel: 'CUSTOM', value: 'Custom Range'),
  ];

  String get _resolvedPeriodLabel {
    if (_selectedPeriod == 'Custom Range') {
      final fmt = DateFormat('dd/MM/yyyy');
      return '${fmt.format(_customFrom)} – ${fmt.format(_customTo)}';
    }
    return _selectedPeriod;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Report Builder',
          subtitle: 'Custom Export Engine',
          centerTitle: false,
          actions: [_buildHeaderTag(t, 'NDIS // V4.2')],
        ),
        body: Column(
          children: [
            Container(
              color: t.panel,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: TerminalFilterBar(
                labels: const ['01 BUILD', '02 TEMPLATES', '03 PREVIEW'],
                selectedIndex: _selectedTabIndex,
                onSelected: (index) =>
                    setState(() => _selectedTabIndex = index),
              ),
            ),
            Divider(color: t.line, height: 1, thickness: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  if (_selectedTabIndex == 0) ...[
                    _buildSectionLabel(
                      t,
                      '01 // QUICK TEMPLATES',
                      _selectedTemplate != null
                          ? 'ACTIVE: ${_selectedTemplate!.toUpperCase()}'
                          : 'OPTIONAL PRESET',
                    ),
                    const SizedBox(height: 10),
                    _buildTemplateGrid(t),
                    const SizedBox(height: 18),
                    _buildSectionLabel(
                      t,
                      '02 // FIELD SCHEMA',
                      '${_selectedMetrics.length} / ${_metrics.length} SELECTED',
                    ),
                    const SizedBox(height: 10),
                    _buildMetricSelection(t),
                    const SizedBox(height: 18),
                    _buildSectionLabel(t, '03 // DATE RANGE', 'LOCAL TZ'),
                    const SizedBox(height: 10),
                    _buildPeriodSelection(t),
                    const SizedBox(height: 18),
                    _buildSectionLabel(
                      t,
                      '04 // EXPORT FORMAT',
                      'READY: $_selectedFormat',
                    ),
                    const SizedBox(height: 10),
                    _buildFormatSelection(t),
                  ] else if (_selectedTabIndex == 1) ...[
                    _buildSectionLabel(
                      t,
                      'PRESET PACKS',
                      '${_templateMetrics.length.toString().padLeft(2, '0')} AVAILABLE',
                    ),
                    const SizedBox(height: 10),
                    _buildTemplateGrid(t),
                    const SizedBox(height: 16),
                    TerminalNoticeBanner(
                      isError: false,
                      label: 'INFO',
                      message:
                          'Selecting a template automatically populates matching schema fields for export.',
                    ),
                  ] else ...[
                    _buildPreviewPanel(t),
                  ],
                ],
              ),
            ),
            TerminalBottomActionBar(
              child: TerminalActionButton(
                label: l10n.generateReport,
                icon: Icons.arrow_forward,
                uppercase: false,
                onPressed: _selectedMetrics.isEmpty ? null : _generateReport,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderTag(TerminalThemeContext t, String label) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: t.onPrimary, width: 1.2),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 9,
            weight: FontWeight.w800,
            color: t.onPrimary,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(TerminalThemeContext t, String left, String right) {
    return Row(
      children: [
        Expanded(
          child: Text(
            left,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w800,
            color: t.lime,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateGrid(TerminalThemeContext t) {
    final templates = [
      _TemplateOption(
        name: 'Executive Summary',
        description: 'High-level KPIs and insights',
        icon: Icons.business_center_outlined,
        accent: t.lime,
      ),
      _TemplateOption(
        name: 'Operational Report',
        description: 'Detailed workforce metrics',
        icon: Icons.assessment_outlined,
        accent: t.cobalt,
      ),
      _TemplateOption(
        name: 'Financial Analysis',
        description: 'Revenue and forecast bands',
        icon: Icons.attach_money,
        accent: t.orange,
      ),
      _TemplateOption(
        name: 'Quality Report',
        description: 'Compliance and risk metrics',
        icon: Icons.verified_outlined,
        accent: t.lime,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: templates.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (context, index) => _buildTemplateTile(t, templates[index]),
    );
  }

  Widget _buildTemplateTile(TerminalThemeContext t, _TemplateOption template) {
    final selected = _selectedTemplate == template.name;
    final bg = selected ? t.lime : t.card;
    final fg = selected ? terminalInkOn(t.lime) : t.text;
    final subFg = selected
        ? terminalInkOn(t.lime).withValues(alpha: 0.78)
        : t.muted;
    final border = selected ? t.lime : t.line;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedTemplate = template.name;
            _selectedMetrics
              ..clear()
              ..addAll(_templateMetrics[template.name] ?? const []);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${template.name} template applied')),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: selected ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    template.icon,
                    size: 17,
                    color: selected ? fg : template.accent,
                  ),
                  Container(
                    width: 14,
                    height: 14,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? fg : t.muted,
                        width: 1.2,
                      ),
                    ),
                    child: selected
                        ? Icon(Icons.check, size: 10, color: fg)
                        : null,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    template.name.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    template.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 8.5,
                      weight: FontWeight.w500,
                      color: subFg,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricSelection(TerminalThemeContext t) {
    return TerminalPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < _metrics.length; i++) ...[
            _buildMetricRow(t, _metrics[i]),
            if (i != _metrics.length - 1)
              Divider(color: t.line, height: 1, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricRow(TerminalThemeContext t, _MetricOption metric) {
    final isSelected = _selectedMetrics.contains(metric.name);
    final checkFg = terminalInkOn(t.lime);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedMetrics.remove(metric.name);
            } else {
              _selectedMetrics.add(metric.name);
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? t.lime : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? t.lime : t.muted,
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? Icon(Icons.check, size: 14, color: checkFg)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metric.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      metric.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w600,
                        color: t.muted,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                metric.typeTag,
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: isSelected ? t.lime : t.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelection(TerminalThemeContext t) {
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < _periods.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _buildSegmentButton(
                  t,
                  label: _periods[i].shortLabel,
                  selected: _selectedPeriod == _periods[i].value,
                  onTap: () =>
                      setState(() => _selectedPeriod = _periods[i].value),
                ),
              ),
            ],
          ],
        ),
        if (_selectedPeriod == 'Custom Range') ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildDateBox(
                  t,
                  label: 'FROM',
                  date: _customFrom,
                  onTap: () => _pickDate(isFrom: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDateBox(
                  t,
                  label: 'TO',
                  date: _customTo,
                  onTap: () => _pickDate(isFrom: false),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDateBox(
    TerminalThemeContext t, {
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    final text = DateFormat('dd/MM/yyyy').format(date);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: t.mono(
                        size: 8.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      style: t
                          .mono(
                            size: 11.5,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.calendar_today_outlined, size: 14, color: t.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormatSelection(TerminalThemeContext t) {
    return Row(
      children: [
        for (var i = 0; i < _formats.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _buildSegmentButton(
              t,
              label: _formats[i],
              selected: _selectedFormat == _formats[i],
              onTap: () => setState(() => _selectedFormat = _formats[i]),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSegmentButton(
    TerminalThemeContext t, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final fill = selected ? t.lime : t.card;
    final fg = selected ? terminalInkOn(t.lime) : t.muted;
    final stroke = selected ? t.lime : t.line;

    return Material(
      color: fill,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: stroke, width: 1.5),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewPanel(TerminalThemeContext t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalContextBanner(
          label: 'EXPORT PAYLOAD',
          title: _selectedTemplate ?? 'Custom Report',
          subtitle: 'Period: $_resolvedPeriodLabel • Format: $_selectedFormat',
          trailing: TerminalStatusChip(
            label: _selectedFormat,
            color: t.lime,
            filled: true,
          ),
        ),
        const SizedBox(height: 14),
        const TerminalSectionBar(
          title: 'Included Schema Fields',
          trailing: 'MANIFEST',
        ),
        const SizedBox(height: 10),
        if (_selectedMetrics.isEmpty)
          TerminalNoticeBanner(
            isError: false,
            label: 'EMPTY',
            message: 'Select at least one metric on the Build tab to export.',
          )
        else
          TerminalPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _selectedMetrics.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(width: 6, height: 6, color: t.lime),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _selectedMetrics[i],
                            style: t.mono(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        ),
                        TerminalStatusChip(label: 'INCLUDED', color: t.lime),
                      ],
                    ),
                  ),
                  if (i != _selectedMetrics.length - 1)
                    Divider(color: t.line, height: 1, thickness: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: isFrom ? _customFrom : _customTo,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _customFrom = picked;
        if (_customTo.isBefore(_customFrom)) {
          _customTo = _customFrom;
        }
      } else {
        _customTo = picked;
        if (_customFrom.isAfter(_customTo)) {
          _customFrom = _customTo;
        }
      }
    });
  }

  /// Builds the report locally in the selected format and opens the system
  /// "Save to" picker. Scheduled delivery needs a backend scheduler, so only
  /// manual generation is offered here.
  Future<void> _generateReport() async {
    final stamp = WorkforceExportHelper.fileTimestamp();
    final period = _resolvedPeriodLabel;
    final generatedAt = DateTime.now().toIso8601String();
    try {
      ExportSaveResult? result;
      if (_selectedFormat == 'JSON') {
        final content = jsonEncode({
          'generatedAt': generatedAt,
          'period': period,
          'template': _selectedTemplate,
          'metrics': _selectedMetrics,
        });
        result = await WorkforceExportHelper.saveTextFile(
          filename: 'workforce-report-$stamp.json',
          content: content,
        );
      } else if (_selectedFormat == 'PDF') {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            build: (context) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(text: 'Workforce Report'),
                pw.Text('Period: $period'),
                pw.Text('Generated: $generatedAt'),
                pw.SizedBox(height: 16),
                pw.TableHelper.fromTextArray(
                  headers: const ['Metric'],
                  data: _selectedMetrics.map((m) => [m]).toList(),
                ),
              ],
            ),
          ),
        );
        result = await WorkforceExportHelper.saveBytes(
          filename: 'workforce-report-$stamp.pdf',
          bytes: await doc.save(),
        );
      } else {
        final csv = WorkforceExportHelper.toCsv(const [
          'metric',
          'period',
          'generated_at',
        ], _selectedMetrics.map((m) => [m, period, generatedAt]).toList());
        result = await WorkforceExportHelper.saveTextFile(
          filename: 'workforce-report-$stamp.csv',
          content: csv,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == null
                ? 'Export failed'
                : result.cancelled
                ? 'Export cancelled'
                : result.saved
                ? 'Report saved'
                : 'Export failed',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.reportExportFailed),
        ),
      );
    }
  }
}

class _MetricOption {
  final String name;
  final String subtitle;
  final String typeTag;
  final IconData icon;

  const _MetricOption({
    required this.name,
    required this.subtitle,
    required this.typeTag,
    required this.icon,
  });
}

class _PeriodOption {
  final String shortLabel;
  final String value;

  const _PeriodOption({required this.shortLabel, required this.value});
}

class _TemplateOption {
  final String name;
  final String description;
  final IconData icon;
  final Color accent;

  const _TemplateOption({
    required this.name,
    required this.description,
    required this.icon,
    required this.accent,
  });
}
