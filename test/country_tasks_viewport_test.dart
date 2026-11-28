import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_explorer/app/atlas_app.dart';
import 'package:world_explorer/app/services.dart';
import 'package:world_explorer/data/database/atlas_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'NotoSansSC',
    )..addFont(rootBundle.load('assets/images/NotoSansSC.ttf'))).load();
  });

  testWidgets('Egyptian tasks stay reachable above the tablet footer', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 60);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 60);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final services = (await tester.runAsync(
      () => AtlasServices.load(
        database: AtlasDatabase(NativeDatabase.memory()),
        migrate: false,
      ),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(services.dispose);
    });

    await tester.pumpWidget(
      WorldAtlasApp(
        services: services,
        initialLocation: '/countries/egypt/explore',
      ),
    );
    await tester.pumpAndSettle();

    final questions = [
      for (final id in [
        'egypt-find-delta',
        'egypt-giza-photo-check',
        'egypt-first-look-check',
      ])
        services.content.exercise(id)!.question,
    ];
    for (final (size, textScale) in [
      (const Size(1280, 800), 1.0),
      (const Size(960, 720), 1.3),
    ]) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      await tester.pumpAndSettle();

      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      final footer = find.widgetWithText(FilledButton, '去看看我的发现');
      expect(tester.getRect(footer).bottom, lessThanOrEqualTo(size.height - 60));
      for (final question in questions) {
        final row = find.widgetWithText(ListTile, question);
        expect(row.hitTestable(), findsOneWidget);
        if (textScale > 1) {
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
        }
        final rect = tester.getRect(row);
        expect(rect.top, greaterThanOrEqualTo(viewport.top));
        expect(rect.bottom, lessThanOrEqualTo(viewport.bottom), reason: question);
      }
    }

    await tester.tap(find.widgetWithText(ListTile, questions.last));
    await tester.pumpAndSettle();
    expect(find.textContaining('想一想 · '), findsOneWidget);
    expect(find.text(questions.last), findsOneWidget);
  });
}
