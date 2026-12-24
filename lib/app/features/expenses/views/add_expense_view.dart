import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../../client/models/client_model.dart';
import '../../client/providers/client_provider.dart';
import '../presentation/widgets/enhanced_file_attachment_widget.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _AddExpenseViewBody extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String? organizationName;
  final String? initialCategory;
  final ExpenseModel?
  expenseToEdit; // If provided, we're editing an existing expense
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
      // Load existing receipt files if available
      if (widget.expenseToEdit!.receiptFiles != null &&
          widget.expenseToEdit!.receiptFiles!.isNotEmpty) {
        _receiptFiles = widget.expenseToEdit!.receiptFiles!
            .map((url) => File(url))
            .toList();
      } else if (widget.expenseToEdit!.receiptPhotos != null &&
          widget.expenseToEdit!.receiptPhotos!.isNotEmpty) {
        // Backward compatibility for receiptPhotos
        _receiptFiles = widget.expenseToEdit!.receiptPhotos!
            .map((url) => File(url))
            .toList();
      } else if (widget.expenseToEdit!.receiptUrl != null) {
        // Backward compatibility for single receiptUrl
        _receiptFiles = [File(widget.expenseToEdit!.receiptUrl!)];
      }
      _fileDescription =
          widget.expenseToEdit!.fileDescription ??
          widget.expenseToEdit!.photoDescription ??
          '';
      // Note: Client selection for existing expense would need clientId to email mapping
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

        // Handle receipt files if provided
        List<String>? receiptFiles;
        List<String>? receiptPhotos; // For backward compatibility
        if (_receiptFiles.isNotEmpty) {
          // Show upload progress for multiple files
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.surface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(l10n.expenseUploadProgress(_receiptFiles.length)),
                  ],
                ),
                backgroundColor: TerminalTheme.info,
                duration: const Duration(
                  seconds: 30,
                ), // Longer duration for uploads
              ),
            );
          }

          // Store local file paths (the repository will handle the actual upload)
          receiptFiles = _receiptFiles.map((file) => file.path).toList();
          // Extract only image files for backward compatibility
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
              : null, // Backward compatibility
          receiptPhotos: receiptPhotos,
          receiptFiles: receiptFiles,
          photoDescription:
              receiptPhotos?.isNotEmpty == true && _fileDescription.isNotEmpty
              ? _fileDescription
              : null, // Backward compatibility
          fileDescription: _fileDescription.isEmpty ? null : _fileDescription,
          status: widget.expenseToEdit?.status ?? 'pending',
          submittedBy: widget.adminEmail,
          approvedBy: widget.expenseToEdit?.approvedBy,
          createdAt: widget.expenseToEdit?.createdAt ?? DateTime.now(),
          updatedAt: widget.expenseToEdit != null ? DateTime.now() : null,
          isRecurring: _isRecurring,
          recurringFrequency: _isRecurring ? _recurringFrequency : null,
          organizationId: widget.organizationId,
          clientId:
              _selectedClient?.id, // Use MongoDB ObjectId instead of email
        );

        if (widget.expenseToEdit != null) {
          // Update existing expense
          await ref.read(expenseProvider.notifier).updateExpense(expense);
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                    SizedBox(width: 8),
                    Text(l10n.expenseUpdateSuccess),
                  ],
                ),
                backgroundColor: TerminalTheme.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                ),
              ),
            );
            Navigator.pop(context, true);
          }
        } else {
          // Add new expense
          await ref.read(expenseProvider.notifier).addExpense(expense);
          final queuedOffline =
              ref.read(expenseProvider).lastAddQueuedOffline;
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      queuedOffline ? Icons.cloud_off : Icons.check_circle,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        queuedOffline
                            ? 'Expense saved offline — it will sync when you are back online'
                            : l10n.expenseSubmitSuccess,
                      ),
                    ),
                  ],
                ),
                backgroundColor: TerminalTheme.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                ),
              ),
            );
            Navigator.pop(context, true);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();

          // Show detailed error message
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
                  Icon(
                    Icons.error,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                  SizedBox(width: 8),
                  Expanded(child: Text(errorMessage)),
                ],
              ),
              backgroundColor: TerminalTheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
              ),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: l10n.expenseRetryButton,
                textColor: Theme.of(context).colorScheme.onError,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.expenseToEdit != null
              ? l10n.editExpenseTitle
              : l10n.addExpenseTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: BauhausCard(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.expenseDetailsTitle,
                    style: TerminalTheme.textTheme(context).headlineMedium
                        ?.copyWith(
                          color: TerminalTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 24.0),
                  BauhausTextField(
                    controller: _titleController,
                    label: l10n.expenseTitleLabel,
                    hintText: l10n.expenseTitleHint,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return l10n.expenseTitleError;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  BauhausTextField(
                    controller: _amountController,
                    label: l10n.expenseAmountLabel,
                    hintText: l10n.expenseAmountHint,
                    keyboardType: TextInputType.number,
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text(
                        '\$ ',
                        style: TerminalTheme.textTheme(context).bodyMedium,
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
                  const SizedBox(height: 16.0),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    style: TerminalTheme.textTheme(context).bodyMedium,
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    decoration:
                        BauhausDesign.inputDecoration(
                          context,
                          l10n.expenseCategoryLabel,
                        ).copyWith(
                          labelText: l10n.expenseCategoryLabel,
                          prefixIcon: Icon(
                            Icons.category,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                    items: _categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16.0),
                  Consumer(
                    builder: (context, ref, child) {
                      final clients = ref.watch(clientsListProvider);
                      final isLoading = ref.watch(clientsLoadingProvider);
                      final error = ref.watch(clientErrorProvider);

                      if (error != null) {
                        return Container(
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: TerminalTheme.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusMd,
                            ),
                            border: Border.all(
                              color: TerminalTheme.error.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error, color: TerminalTheme.error),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: Text(
                                  l10n.expenseClientError(error.toString()),
                                  style: TerminalTheme.textTheme(context)
                                      .bodyMedium
                                      ?.copyWith(color: TerminalTheme.error),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return DropdownButtonFormField<Patient>(
                        initialValue: _selectedClient,
                        style: TerminalTheme.textTheme(context).bodyMedium,
                        dropdownColor: Theme.of(context).colorScheme.surface,
                        decoration:
                            BauhausDesign.inputDecoration(
                              context,
                              l10n.expenseClientLabel,
                            ).copyWith(
                              labelText: l10n.expenseClientLabel,
                              prefixIcon: Icon(
                                Icons.person,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              suffixIcon: isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: TerminalTheme.primary,
                                      ),
                                    )
                                  : null,
                            ),
                        hint: Text(
                          l10n.expenseClientHint,
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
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
                  const SizedBox(height: 16.0),
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: AbsorbPointer(
                      child: BauhausTextField(
                        controller: TextEditingController(
                          text: DateFormat(
                            'MMM dd, yyyy',
                          ).format(_selectedDate),
                        ),
                        label: l10n.expenseDateLabel,
                        prefixIcon: Icon(
                          Icons.calendar_today,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  BauhausTextField(
                    controller: _descriptionController,
                    label: l10n.expenseDescriptionLabel,
                    hintText: l10n.expenseDescriptionHint,
                    prefixIcon: Icon(
                      Icons.description,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16.0),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: BauhausDesign.borderThick,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.expenseRecurringLabel,
                                style: TerminalTheme.textTheme(
                                  context,
                                ).labelLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.expenseRecurringSubtitle,
                                style: TerminalTheme.textTheme(
                                  context,
                                ).bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        BauhausSwitch(
                          value: _isRecurring,
                          onChanged: (value) =>
                              setState(() => _isRecurring = value),
                        ),
                      ],
                    ),
                  ),
                  if (_isRecurring) ...[
                    const SizedBox(height: 8.0),
                    DropdownButtonFormField<String>(
                      initialValue: _recurringFrequency,
                      style: TerminalTheme.textTheme(context).bodyMedium,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      decoration:
                          BauhausDesign.inputDecoration(
                            context,
                            l10n.expenseFrequencyLabel,
                          ).copyWith(
                            labelText: l10n.expenseFrequencyLabel,
                            prefixIcon: Icon(
                              Icons.repeat,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                      items: _frequencies.map((frequency) {
                        return DropdownMenuItem<String>(
                          value: frequency,
                          child: Text(
                            frequency[0].toUpperCase() + frequency.substring(1),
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
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 24.0),
                  BauhausActionButton(
                    onPressed: _isSubmitting ? null : _submitExpense,
                    text: _isSubmitting
                        ? (_receiptFiles.isNotEmpty
                              ? l10n.expenseButtonUploading
                              : l10n.expenseButtonSubmitting)
                        : (widget.expenseToEdit != null
                              ? l10n.expenseButtonUpdate
                              : l10n.expenseButtonSubmit),
                    variant: BauhausActionVariant.primary,
                    icon: _isSubmitting ? null : Icons.save,
                  ),
                ],
              ),
            ),
          ),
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

  const AddExpenseView({super.key, required this.adminEmail, required this.organizationId, this.organizationName, this.initialCategory, this.expenseToEdit, this.initialReceiptFilePaths, this.initialTitle, this.initialAmount, this.initialDate, this.initialDescription});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddExpenseViewBody(adminEmail: adminEmail, organizationId: organizationId, organizationName: organizationName, initialCategory: initialCategory, expenseToEdit: expenseToEdit, initialReceiptFilePaths: initialReceiptFilePaths, initialTitle: initialTitle, initialAmount: initialAmount, initialDate: initialDate, initialDescription: initialDescription),
    );
  }
}
