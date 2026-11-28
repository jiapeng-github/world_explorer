import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_explorer/app/atlas_app.dart';
import 'package:world_explorer/app/services.dart';
import 'package:world_explorer/data/database/atlas_database.dart';
import 'package:world_explorer/design/components.dart';
import 'package:world_explorer/features/discover/discover_screen.dart';
import 'package:world_explorer/features/encyclopedia/encyclopedia_screens.dart';
import 'package:world_explorer/map_engine/atlas_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AtlasGeometry.load);

  testWidgets('tablet list endpoints remain reachable above the taskbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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

    final bookmarked = services.content.article('egypt-nature')!;
    await tester.runAsync(
      () => services.journal.toggle('article', bookmarked.id, bookmarked.title),
    );
    final finalCountry = services.content.featured.last;
    final finalGeographyArticle = services.content.article(
      services.content.country('egypt')!.sections['geography']!.last,
    )!;
    final finalLandmark = services.content.placesIn('egypt').last;
    final vertical = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );

    Future<void> setBottomInset(double inset) async {
      final padding = FakeViewPadding(top: 24, bottom: inset);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      await tester.pumpAndSettle();
    }

    for (final (route, target) in [
      ('/me', find.widgetWithText(QuestionTile, bookmarked.title)),
      ('/encyclopedia', find.widgetWithText(CountryCard, finalCountry.name)),
      (
        '/countries/egypt/sections/geography',
        find.widgetWithText(ContentRow, finalGeographyArticle.title),
      ),
      ('/atlas', find.widgetWithText(ContentRow, finalLandmark.name)),
    ]) {
      await setBottomInset(0);
      await tester.pumpWidget(
        WorldAtlasApp(
          key: ValueKey(route),
          services: services,
          initialLocation: route,
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      final originalBottom = tester.getRect(vertical).bottom;

      await setBottomInset(60);
      final viewport = tester.getRect(vertical);
      expect(viewport.bottom, originalBottom - 60, reason: route);
      expect(viewport.bottom, lessThanOrEqualTo(740), reason: route);
      await tester.scrollUntilVisible(target, 250, scrollable: vertical);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();

      final row = tester.getRect(target);
      expect(row.top, greaterThanOrEqualTo(viewport.top), reason: route);
      expect(row.bottom, lessThanOrEqualTo(viewport.bottom), reason: route);
      expect(target.hitTestable(), findsOneWidget, reason: route);
    }
  });
}
