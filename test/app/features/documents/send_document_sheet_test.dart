import 'dart:async';

import 'package:carenest/app/features/documents/models/document_send_result.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Harness {
  DocumentSendResult? result;
  bool closed = false;
}

Future<_Harness> _pumpSheet(
  WidgetTester tester, {
  String? defaultRecipient = 'client@example.com',
  List<DocumentRecipientSuggestion> suggestions = const [],
  required Future<DocumentSendResult> Function(String email, String note)
  onSend,
  VoidCallback? onSent,
}) async {
  final harness = _Harness();
  tester.view.physicalSize = const Size(900, 1900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                harness.result = await showSendDocumentSheet(
                  context,
                  documentTitle: 'Invoice INV-1001',
                  contextSummary: 'Ada Nguyen · \$805.00',
                  attachmentName: 'invoice_INV-1001.pdf',
                  attachmentSizeBytes: 2048,
                  defaultRecipient: defaultRecipient,
                  suggestions: suggestions,
                  adminEmail: 'admin@example.com',
                  onSend: onSend,
                  onSent: onSent,
                );
                harness.closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return harness;
}

DocumentSendResult _success({bool duplicate = false, String to = 'client@example.com'}) {
  return DocumentSendResult(
    success: true,
    duplicate: duplicate,
    sentTo: to,
    fileName: 'invoice_INV-1001.pdf',
    sizeBytes: 2048,
  );
}

void main() {
  testWidgets('prefills the recipient, sends note, and shows success', (
    tester,
  ) async {
    final calls = <List<String>>[];
    final harness = await _pumpSheet(
      tester,
      onSend: (email, note) async {
        calls.add([email, note]);
        return _success();
      },
    );

    final recipientField = tester.widget<TextField>(
      find.byKey(const Key('send-document-recipient')),
    );
    expect(recipientField.controller?.text, 'client@example.com');
    expect(find.text('invoice_INV-1001.pdf · 2.0 KB'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('send-document-note')),
      'Please pay by Friday',
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();

    expect(calls, [
      ['client@example.com', 'Please pay by Friday'],
    ]);
    expect(find.text('SENT'), findsOneWidget);
    expect(find.textContaining('Emailed to client@example.com'), findsOneWidget);

    await tester.tap(find.byKey(const Key('send-document-done')));
    await tester.pumpAndSettle();
    expect(harness.closed, isTrue);
    expect(harness.result?.success, isTrue);
  });

  testWidgets('blocks an invalid recipient before calling onSend', (
    tester,
  ) async {
    var called = 0;
    await _pumpSheet(
      tester,
      onSend: (email, note) async {
        called++;
        return _success();
      },
    );
    await tester.enterText(
      find.byKey(const Key('send-document-recipient')),
      'not-an-email',
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(called, 0);
    expect(find.text('Enter a valid email address'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('send-document-recipient')),
      '',
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the recipient email address'), findsOneWidget);
  });

  testWidgets('suggestion chips set the recipient', (tester) async {
    final calls = <String>[];
    await _pumpSheet(
      tester,
      defaultRecipient: 'client@example.com',
      suggestions: const [
        DocumentRecipientSuggestion(
          label: 'Client',
          email: 'client@example.com',
        ),
        DocumentRecipientSuggestion(
          label: 'Plan manager',
          email: 'accounts@myplan.com.au',
        ),
      ],
      onSend: (email, note) async {
        calls.add(email);
        return _success(to: email);
      },
    );
    await tester.tap(find.text('Plan manager: accounts@myplan.com.au'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(calls, ['accounts@myplan.com.au']);
  });

  testWidgets('shows the error and retries successfully', (tester) async {
    var attempts = 0;
    await _pumpSheet(
      tester,
      onSend: (email, note) async {
        attempts++;
        if (attempts == 1) {
          return const DocumentSendResult(
            success: false,
            errorCode: 'EMAIL_SEND_FAILED',
            error: 'The email could not be delivered: 535 BadCredentials',
          );
        }
        return _success();
      },
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('535 BadCredentials'), findsOneWidget);
    expect(find.text('RETRY SEND'), findsOneWidget);
    expect(find.byKey(const Key('send-document-open-settings')), findsNothing);

    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('SENT'), findsOneWidget);
  });

  testWidgets('offers Email Settings shortcut when settings are missing', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      onSend: (email, note) async => const DocumentSendResult(
        success: false,
        errorCode: 'EMAIL_SETTINGS_MISSING',
        error: 'Email Settings are not configured for this organisation.',
      ),
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('send-document-open-settings')), findsOneWidget);
  });

  testWidgets('ignores a second tap while sending', (tester) async {
    final completer = Completer<DocumentSendResult>();
    var calls = 0;
    await _pumpSheet(
      tester,
      onSend: (email, note) {
        calls++;
        return completer.future;
      },
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pump();
    expect(find.text('SENDING...'), findsOneWidget);
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pump();
    expect(calls, 1);
    completer.complete(_success());
    await tester.pumpAndSettle();
    expect(find.text('SENT'), findsOneWidget);
  });

  testWidgets('shows already-sent state for duplicate delivery', (tester) async {
    await _pumpSheet(
      tester,
      onSend: (email, note) async => _success(duplicate: true),
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(find.text('ALREADY SENT'), findsOneWidget);
    expect(find.textContaining('not sent again'), findsOneWidget);
  });

  testWidgets('requires a recipient when the document has none', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      defaultRecipient: null,
      onSend: (email, note) async => _success(),
    );
    await tester.tap(find.byKey(const Key('send-document-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the recipient email address'), findsOneWidget);
  });
}
