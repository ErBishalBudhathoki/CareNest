import 'dart:async';

import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/services/geofence/geofence_service.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/flushbar_widget.dart';
import 'package:carenest/app/shared/widgets/nav_bar_widget.dart';
import 'package:carenest/app/shared/utils/pdf/pdf_viewer_io.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfx/src/renderer/io/pigeon.dart';
import 'package:pdfx/pdfx.dart' show hasPdfSupport;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  void setViewport(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget app(Widget home, Brightness brightness) => MaterialApp(
    theme: brightness == Brightness.dark
        ? BauhausDesign.darkTheme
        : BauhausDesign.lightTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
      child: child!,
    ),
    home: home,
  );

  const message =
      'The invoice could not be saved. Check your connection and try again.';

  for (final brightness in Brightness.values) {
    testWidgets(
      'drawer account details wrap and remain reachable at 2x in $brightness',
      (tester) async {
        setViewport(tester, const Size(320, 640));
        await tester.pumpWidget(
          ProviderScope(
            child: app(
              Builder(
                builder: (context) => Scaffold(
                  appBar: AppBar(),
                  drawer: NavBarWidget(
                    context: context,
                    email: 'alexandra.support@carenest.test',
                    firstName: 'Alexandra',
                    lastName: 'Montgomery',
                    role: UserRole.admin,
                    organizationName: 'Community Care and Disability Support',
                    organizationCode: 'COMMUNITY-CARE',
                  ),
                ),
              ),
              brightness,
            ),
          ),
        );
        tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(tester.getSize(find.byType(Drawer)).width, 264);
        for (final text in [
          'Alexandra Montgomery',
          'alexandra.support@carenest.test',
          'Organization: Community Care and Disability Support',
          'Organization Code: COMMUNITY-CARE',
          'Settings',
        ]) {
          final target = find.text(text);
          await tester.scrollUntilVisible(target, 150);
          await tester.pump();
          expect(target.hitTestable(), findsOneWidget);
          expect(
            tester.renderObject<RenderParagraph>(target).didExceedMaxLines,
            isFalse,
          );
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('PDF fallback scrolls at 2x in a short window in $brightness', (
      tester,
    ) async {
      setViewport(tester, const Size(320, 320));
      const channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.PdfxApi.openDocumentFile',
        PdfxApi.codec,
      );
      final opening = Completer<void>();
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(channel, (call) async {
            await opening.future;
            return ['missing_file', 'Test PDF is unavailable', null];
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(channel, null),
      );
      // Windows uses the method channel; Apple/Android use Pigeon.
      const windowsChannel = MethodChannel('io.scer.pdf_renderer');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        windowsChannel,
        (call) async {
          await opening.future;
          throw PlatformException(code: 'missing_file');
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          windowsChannel,
          null,
        ),
      );
      await tester.pumpWidget(
        app(
          const PdfViewPage(pdfPath: 'missing.pdf', receiptUrls: []),
          brightness,
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(PdfViewPage)),
      )!;
      final supported = await hasPdfSupport();
      if (supported) {
        expect(find.text(l10n.pdfLoading), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      opening.complete();
      await tester.pumpAndSettle();
      final message = find.text(
        supported ? l10n.pdfCouldNotLoad : l10n.pdfViewingUnsupported,
      );
      expect(message, findsOneWidget);
      await tester.ensureVisible(message);
      await tester.pump();
      expect(message.hitTestable(), findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(message).didExceedMaxLines,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    for (final background in [false, true]) {
      testWidgets(
        'location explanation scrolls at 2x ($background, $brightness)',
        (tester) async {
          setViewport(tester, const Size(320, 480));
          const channel = MethodChannel('flutter.baseflow.com/geolocator');
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            (call) async => background ? 2 : 0,
          );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockMethodCallHandler(channel, null),
          );
          late BuildContext context;
          await tester.pumpWidget(
            app(
              Scaffold(
                body: Builder(
                  builder: (value) {
                    context = value;
                    return const SizedBox();
                  },
                ),
              ),
              brightness,
            ),
          );
          final result = GeofenceService().requestLocationPermissions(
            context: context,
          );
          await tester.pumpAndSettle();
          final l10n = AppLocalizations.of(context)!;
          final lastParagraph = find.text(
            background
                ? l10n.backgroundLocationAllowAlwaysHint
                : l10n.locationPrivacyNotice,
          );
          await tester.ensureVisible(lastParagraph);
          await tester.pump();
          final viewport = tester.getRect(find.byType(SingleChildScrollView));
          expect(
            tester.getRect(lastParagraph).top,
            greaterThanOrEqualTo(viewport.top),
          );
          expect(tester.getRect(lastParagraph).top, lessThan(viewport.bottom));
          await Scrollable.ensureVisible(
            tester.element(lastParagraph),
            alignment: 1,
          );
          await tester.pump();
          expect(
            tester.getRect(lastParagraph).bottom,
            lessThanOrEqualTo(viewport.bottom + 1),
          );
          expect(
            tester.getRect(lastParagraph).bottom,
            greaterThan(viewport.top),
          );
          final cancel = find.text(
            background ? l10n.skipLimitedFeatures : l10n.notNow,
          );
          expect(cancel.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect((await result).backgroundGranted, isFalse);
        },
      );
    }

    testWidgets('feedback remains readable at 2x in $brightness', (
      tester,
    ) async {
      setViewport(tester, const Size(320, 640));
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Builder(
              builder: (value) {
                context = value;
                return const SizedBox();
              },
            ),
          ),
          brightness,
        ),
      );

      showAppSnackBar(context, message, actionLabel: 'Retry', onAction: () {});
      await tester.pumpAndSettle();
      var paragraph = tester.renderObject<RenderParagraph>(find.text(message));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.takeException(), isNull);
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      await tester.pumpAndSettle();

      final flushbar = FlushBarWidget().flushBar(
        context: context,
        title: 'Invoice could not be saved',
        message: message,
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 30),
      );
      // Flushbar's icon pulses continuously; settling waits for its expiry.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      for (final text in [message, 'Invoice could not be saved']) {
        paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.textScaler.scale(14), 28);
      }
      expect(tester.takeException(), isNull);
      flushbar.dismiss();
      await tester.pumpAndSettle();
    });

    testWidgets('access denied scrolls in short windows in $brightness', (
      tester,
    ) async {
      setViewport(tester, const Size(320, 320));
      await tester.pumpWidget(
        app(const AdminRouteAccessDeniedView(), brightness),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      await tester.ensureVisible(button);
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
