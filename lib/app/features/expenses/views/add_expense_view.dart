import 'dart:io';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../client/models/client_model.dart';
import '../../client/providers/client_provider.dart';
import '../models/expense_model.dart';
import '../presentation/widgets/enhanced_file_attachment_widget.dart';
import '../providers/expense_provider.dart';

class _AddExpenseViewBody extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String? organizationName;
  final String? initialCategory;
  final ExpenseModel? expenseToEdit;
  final List<String>? initialReceiptFilePaths;
  final String? initialTitle;
  final double? initialAmount;
  final DateTime? initialDate;
  final String? initialDescription;

  const _AddExpenseViewBody({
    required this.adminEmail,
    required this.organizationId,
    this.organizationName,
    this.initialCategory,
    this.expenseToEdit,
    this.initialReceiptFilePaths,
    this.initialTitle,
    this.initialAmount,
    this.initialDate,
    this.initialDescription,
  });

  @override
  ConsumerState<_AddExpenseViewBody> createState() => _AddExpenseViewState();
}

class _AddExpenseViewState extends ConsumerState<_AddExpenseViewBody> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  String _selectedCategory = 'Office';
  DateTime _selectedDate = DateTime.now();
  bool _isRecurring = false;
  String _recurringFrequency = 'monthly';
  Patient? _selectedClient;
  List<File> _receiptFiles = [];
  String _fileDescription = '';

  bool _isSubmitting = false;

  final List<String> _categories = [
    'Office',
    'Travel',
    'Meals',
    'Software',
    'Hardware',
    'Utilities',
    'Rent',
    'Salaries',
    'Marketing',
    'Other',
  ];

  final List<String> _frequencies = ['daily', 'weekly', 'monthly', 'yearly'];

  @override
  void initState() {
    super.initState();

    // Fetch clients when the widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(clientProvider.notifier)
          .fetchClientsByOrganization(widget.organizationId);
    });

    // If a quick category was provided, preselect it (when not editing)
    if (widget.expenseToEdit == null && widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory!;
    }

    // Initialize from OCR/quick capture if provided
    if (widget.expenseToEdit == null) {
      if (widget.initialTitle != null) {
        _titleController.text = widget.initialTitle!;
      }
      if (widget.initialAmount != null) {
        _amountController.text = widget.initialAmount!.toStringAsFixed(2);
      }
      if (widget.initialDate != null) {
        _selectedDate = widget.initialDate!;
      }
      if (widget.initialDescription != null) {
        _descriptionController.text = widget.initialDescription!;
      }
      if (widget.initialReceiptFilePaths != null) {
        _receiptFiles = widget.initialReceiptFilePaths!
            .map((path) => File(path))
            .toList();
      }
    }

    // If editing an existing expense, populate the form
    if (widget.expenseToEdit != null) {
      _titleController.text = widget.expenseToEdit!.title;
      _amountController.text = widget.expenseToEdit!.amount.toString();
      _descriptionController.text = widget.expenseToEdit!.description ?? '';
      _selectedCategory = widget.expenseToEdit!.category;
      _selectedDate = widget.expenseToEdit!.date;
      _isRecurring = widget.expenseToEdit!.isRecurring;
      _recurringFrequency =
          widget.expenseToEdit!.recurringFrequency ?? 'monthly';
      if (widget.expenseToEdit!.receiptFiles != null &&
          widget.expenseToEdit!.receiptFiles!.isNotEmpty) {
        _receiptFiles = widget.expenseToEdit!.receiptFiles!
            .map((url) => File(url))
            .toList();
      } else if (widget.expenseToEdit!.receiptPhotos != null &&
          widget.expenseToEdit!.receiptPhotos!.isNotEmpty) {
        _receiptFiles = widget.expenseToEdit!.receiptPhotos!
            .map((url) => File(url))
            .toList();
      } else if (widget.expenseToEdit!.receiptUrl != null) {
        _receiptFiles = [File(widget.expenseToEdit!.receiptUrl!)];
      }
      _fileDescription =
          widget.expenseToEdit!.fileDescription ??
          widget.expenseToEdit!.photoDescription ??
          '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _isImageFile(String filePath) {
    final extension = filePath.toLowerCase().split('.').last;
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(extension);
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showBauhausDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submitExpense() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });

      try {
        final double amount = double.parse(_amountController.text);

        List<String>? receiptFiles;
        List<String>? receiptPhotos;
        if (_receiptFiles.isNotEmpty) {
          if (mounted) {
            final t = TerminalTheme.forContext(context);
            final infoBg = t.cobalt;
            final infoFg = terminalInkOn(infoBg);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(infoFg),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.expenseUploadProgress(_receiptFiles.length),
                        style: t.mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: infoFg,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: infoBg,
                behavior: SnackBarBehavior.floating,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                duration: const Duration(seconds: 30),
              ),
            );
          }

          receiptFiles = _receiptFiles.map((file) => file.path).toList();
          receiptPhotos = _receiptFiles
              .where((file) => _isImageFile(file.path))
              .map((file) => file.path)
              .toList();
        }

        final ExpenseModel expense = ExpenseModel(
          id: widget.expenseToEdit?.id ?? const Uuid().v4(),
          title: _titleController.text,
          amount: amount,
          category: _selectedCategory,
          date: _selectedDate,
          description: _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text,
          receiptUrl: receiptPhotos?.isNotEmpty == true
              ? receiptPhotos!.first
              : null,
          receiptPhotos: receiptPhotos,
          receiptFiles: receiptFiles,
          photoDescription:
              receiptPhotos?.isNotEmpty == true && _fileDescription.isNotEmpty
              ? _fileDescription
              : null,
          fileDescription: _fileDescription.isEmpty ? null : _fileDescription,
          status: widget.expenseToEdit?.status ?? 'pending',
          submittedBy: widget.adminEmail,
          approvedBy: widget.expenseToEdit?.approvedBy,
          createdAt: widget.expenseToEdit?.createdAt ?? DateTime.now(),
          updatedAt: widget.expenseToEdit != null ? DateTime.now() : null,
          isRecurring: _isRecurring,
          recurringFrequency: _isRecurring ? _recurringFrequency : null,
          organizationId: widget.organizationId,
          clientId: _selectedClient?.id,
        );

        if (widget.expenseToEdit != null) {
          await ref.read(expenseProvider.notifier).updateExpense(expense);
          if (mounted) {
            final t = TerminalTheme.forContext(context);
            final okBg = t.lime;
            final okFg = terminalInkOn(okBg);
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: okFg, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.expenseUpdateSuccess,
                        style: t.mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: okFg,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: okBg,
                behavior: SnackBarBehavior.floating,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
            );
            Navigator.pop(context, true);
          }
        } else {
          await ref.read(expenseProvider.notifier).addExpense(expense);
          final queuedOffline = ref.read(expenseProvider).lastAddQueuedOffline;
          if (mounted) {
            final t = TerminalTheme.forContext(context);
            final okBg = t.lime;
            final okFg = terminalInkOn(okBg);
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      queuedOffline ? Icons.cloud_off : Icons.check_circle,
                      color: okFg,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        queuedOffline
                            ? 'Expense saved offline — it will sync when you are back online'
                            : l10n.expenseSubmitSuccess,
                        style: t.mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: okFg,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: okBg,
                behavior: SnackBarBehavior.floating,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
            );
            Navigator.pop(context, true);
          }
        }
      } catch (e) {
        if (mounted) {
          final t = TerminalTheme.forContext(context);
          final errBg = t.error;
          final errFg = terminalInkOn(errBg);
          ScaffoldMessenger.of(context).hideCurrentSnackBar();

          String errorMessage = l10n.expenseSubmitGenericError;
          if (e.toString().contains('upload')) {
            errorMessage = l10n.expenseUploadError;
          } else if (e.toString().contains('network')) {
            errorMessage = l10n.expenseNetworkError;
          } else if (e.toString().contains('size')) {
            errorMessage = l10n.expenseSizeError;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: errFg, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage,
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: errFg,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: errBg,
              behavior: SnackBarBehavior.floating,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: l10n.expenseRetryButton,
                textColor: errFg,
                onPressed: () => _submitExpense(),
              ),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }
  }

  Widget _stepHeader(
    BuildContext context, {
    required String index,
    required String title,
    bool showLed = false,
  }) {
    final t = TerminalTheme.forContext(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$index // ${title.toUpperCase()}',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.muted,
                letterSpacing: 0.9,
              ),
            ),
            const Spacer(),
            if (showLed) Container(width: 8, height: 8, color: t.lime),
          ],
        ),
        const SizedBox(height: 8),
        Divider(color: t.line, height: 1, thickness: 1),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final isEdit = widget.expenseToEdit != null;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: isEdit ? l10n.editExpenseTitle : l10n.addExpenseTitle,
        subtitle: 'NDIS // EXP',
        centerTitle: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              TerminalContextBanner(
                label: isEdit ? 'LEDGER // EDIT RECORD' : 'LEDGER // NEW ENTRY',
                title: l10n.expenseDetailsTitle,
                subtitle: widget.organizationName?.trim().isNotEmpty == true
                    ? widget.organizationName!.trim()
                    : 'Submit an expense claim with receipt evidence.',
                accent: t.lime,
                trailing: TerminalStatusChip(
                  label: isEdit ? 'EDIT MODE' : 'DRAFT',
                  color: isEdit ? t.cobalt : t.lime,
                  showLed: true,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 12),
              // 01 // Details, Amount & Date
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepHeader(
                      context,
                      index: '01',
                      title: 'Details & Amount',
                      showLed: true,
                    ),
                    Text(
                      l10n.expenseTitleLabel.toUpperCase(),
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      style: t.mono(
                        size: 13,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.expenseTitleHint,
                        filled: true,
                        fillColor: t.bg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return l10n.expenseTitleError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.expenseAmountLabel.toUpperCase(),
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _amountController,
                                keyboardType: TextInputType.number,
                                style: t
                                    .mono(
                                      size: 18,
                                      weight: FontWeight.w800,
                                      color: t.lime,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                decoration: InputDecoration(
                                  hintText: l10n.expenseAmountHint,
                                  filled: true,
                                  fillColor: t.bg,
                                  prefixText: '\$ ',
                                  prefixStyle: t.mono(
                                    size: 18,
                                    weight: FontWeight.w800,
                                    color: t.lime,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return l10n.expenseAmountError;
                                  }
                                  if (double.tryParse(value) == null) {
                                    return l10n.expenseAmountInvalid;
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.expenseDateLabel.toUpperCase(),
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Material(
                                color: t.bg,
                                child: InkWell(
                                  onTap: () => _selectDate(context),
                                  child: Container(
                                    height: 49,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: t.line,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            DateFormat('dd MMM yyyy')
                                                .format(_selectedDate)
                                                .toUpperCase(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t
                                                .mono(
                                                  size: 11.5,
                                                  weight: FontWeight.w800,
                                                  color: t.text,
                                                )
                                                .copyWith(
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.calendar_today,
                                          size: 15,
                                          color: t.muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 02 // Category
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepHeader(
                      context,
                      index: '02',
                      title: l10n.expenseCategoryLabel,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((category) {
                        final selected = _selectedCategory == category;
                        final bg = selected ? t.lime : t.bg;
                        final fg = selected ? terminalInkOn(bg) : t.muted;
                        return Material(
                          color: bg,
                          child: InkWell(
                            onTap: () => setState(() {
                              _selectedCategory = category;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: selected ? t.lime : t.line,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                category.toUpperCase(),
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: fg,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 03 // Linked Client
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepHeader(
                      context,
                      index: '03',
                      title: l10n.expenseClientLabel,
                    ),
                    Consumer(
                      builder: (context, ref, child) {
                        final clients = ref.watch(clientsListProvider);
                        final isLoading = ref.watch(clientsLoadingProvider);
                        final error = ref.watch(clientErrorProvider);

                        if (error != null) {
                          return TerminalNoticeBanner(
                            label: 'ERROR',
                            message: l10n.expenseClientError(error.toString()),
                            isError: true,
                          );
                        }

                        return DropdownButtonFormField<Patient>(
                          initialValue: _selectedClient,
                          style: t.mono(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                          dropdownColor: t.panel,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: t.bg,
                            prefixIcon: Icon(Icons.person, color: t.muted),
                            suffixIcon: isLoading
                                ? Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: t.lime,
                                      ),
                                    ),
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          hint: Text(
                            l10n.expenseClientHint,
                            style: t.mono(
                              size: 12,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                          items: clients.map((client) {
                            return DropdownMenuItem<Patient>(
                              value: client,
                              child: Text(
                                client.displayName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isLoading
                              ? null
                              : (Patient? value) {
                                  setState(() {
                                    _selectedClient = value;
                                  });
                                },
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 04 // Notes & Recurring
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepHeader(
                      context,
                      index: '04',
                      title: l10n.expenseDescriptionLabel,
                    ),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      style: t.mono(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: t.text,
                        height: 1.4,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.expenseDescriptionHint,
                        filled: true,
                        fillColor: t.bg,
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.expenseRecurringLabel,
                                      style: t.mono(
                                        size: 12,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TerminalStatusChip(
                                    label: _isRecurring ? 'ACTIVE' : 'ONE-OFF',
                                    color: _isRecurring ? t.lime : t.muted,
                                    fontSize: 8.5,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                l10n.expenseRecurringSubtitle,
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        BauhausSwitch(
                          value: _isRecurring,
                          onChanged: (value) =>
                              setState(() => _isRecurring = value),
                        ),
                      ],
                    ),
                    if (_isRecurring) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _recurringFrequency,
                        style: t.mono(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                        dropdownColor: t.panel,
                        decoration: InputDecoration(
                          labelText: l10n.expenseFrequencyLabel,
                          filled: true,
                          fillColor: t.bg,
                          prefixIcon: Icon(Icons.repeat, color: t.lime),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        items: _frequencies.map((frequency) {
                          return DropdownMenuItem<String>(
                            value: frequency,
                            child: Text(
                              frequency[0].toUpperCase() +
                                  frequency.substring(1),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _recurringFrequency = value!;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 05 // Receipts & Attachments
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                stripeColor: t.cobalt,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepHeader(
                      context,
                      index: '05',
                      title: l10n.attachedFilesLabel,
                    ),
                    EnhancedFileAttachmentWidget(
                      initialFiles: _receiptFiles,
                      onFilesSelected: (List<File> files) {
                        setState(() {
                          _receiptFiles = files;
                        });
                      },
                      description: _fileDescription,
                      onDescriptionChanged: (String description) {
                        setState(() {
                          _fileDescription = description;
                        });
                      },
                      maxFiles: 5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: _isSubmitting
              ? (_receiptFiles.isNotEmpty
                    ? l10n.expenseButtonUploading
                    : l10n.expenseButtonSubmitting)
              : (isEdit ? l10n.expenseButtonUpdate : l10n.expenseButtonSubmit),
          icon: _isSubmitting ? null : Icons.arrow_forward,
          isLoading: _isSubmitting,
          uppercase: false,
          onPressed: _isSubmitting ? null : _submitExpense,
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [AddExpenseView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class AddExpenseView extends StatelessWidget {
  final String adminEmail;
  final String organizationId;
  final String? organizationName;
  final String? initialCategory;
  final ExpenseModel? expenseToEdit;
  final List<String>? initialReceiptFilePaths;
  final String? initialTitle;
  final double? initialAmount;
  final DateTime? initialDate;
  final String? initialDescription;

  const AddExpenseView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    this.organizationName,
    this.initialCategory,
    this.expenseToEdit,
    this.initialReceiptFilePaths,
    this.initialTitle,
    this.initialAmount,
    this.initialDate,
    this.initialDescription,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddExpenseViewBody(
        adminEmail: adminEmail,
        organizationId: organizationId,
        organizationName: organizationName,
        initialCategory: initialCategory,
        expenseToEdit: expenseToEdit,
        initialReceiptFilePaths: initialReceiptFilePaths,
        initialTitle: initialTitle,
        initialAmount: initialAmount,
        initialDate: initialDate,
        initialDescription: initialDescription,
      ),
    );
  }
}
