import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_explorer/app/atlas_app.dart';
import 'package:world_explorer/app/services.dart';
import 'package:world_explorer/data/database/atlas_database.dart';
import 'package:world_explorer/design/components.dart';

void main() {
  Future<AtlasServices> createServices(WidgetTester tester) async {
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
    return services;
  }

  testWidgets('reader toolbar and contents follow the tablet taskbar inset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    final services = await createServices(tester);

    await tester.pumpWidget(
      WorldAtlasApp(
        services: services,
        initialLocation: '/articles/egypt-nature',
      ),
    );
    await tester.pumpAndSettle();

    final contentsButton = find.widgetWithText(TextButton, '目录');
    const taskbarHeight = 60.0;
    Future<void> showTaskbar({required bool visible}) async {
      final insets = FakeViewPadding(
        top: 24,
        bottom: visible ? taskbarHeight : 0,
      );
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      await tester.pumpAndSettle();
    }

    for (final size in [const Size(1280, 800), const Size(800, 1280)]) {
      tester.view.physicalSize = size;
      await showTaskbar(visible: false);
      expect(contentsButton.hitTestable(), findsOneWidget);
      final initialBottom = tester.getBottomLeft(contentsButton).dy;

      await showTaskbar(visible: true);
      expect(contentsButton.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(contentsButton).dy,
        initialBottom - taskbarHeight,
      );

      await tester.tap(contentsButton);
      await tester.pumpAndSettle();
      expect(find.text('这篇文章').hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(find.byType(BottomSheet)).dy,
        size.height - taskbarHeight,
      );
      await tester.tapAt(const Offset(4, 40));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      await showTaskbar(visible: false);
      expect(tester.getBottomLeft(contentsButton).dy, initialBottom);
    }
  });

  testWidgets('reader recommendations and sources scroll fully above taskbar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 60);
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);
    final services = await createServices(tester);
    await tester.pumpWidget(
      WorldAtlasApp(
        services: services,
        initialLocation: '/articles/egypt-geography',
      ),
    );
    await tester.pumpAndSettle();

    final reader = find.byType(SingleChildScrollView);
    final scroll = tester.widget<SingleChildScrollView>(reader).controller!;
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final footer = tester
        .widget<Scaffold>(find.byType(Scaffold))
        .bottomNavigationBar!;
    final lastSuggestion = find.byType(ContentRow).last;
    expect(lastSuggestion.hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(lastSuggestion).dy,
      lessThan(tester.getTopLeft(find.byWidget(footer)).dy),
    );

    await tester.tap(find.text('查看这篇文章的资料来源'));
    await tester.pumpAndSettle();
    final creditsList = find.byKey(const ValueKey('credits-list'));
    final creditsScroll = find
        .descendant(of: creditsList, matching: find.byType(Scrollable))
        .first;
    final photoCredits = find.text('摄影与图片');
    await tester.scrollUntilVisible(
      photoCredits,
      300,
      scrollable: creditsScroll,
    );
    expect(photoCredits.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(photoCredits).dy, lessThan(740));
    final lastNote = find.textContaining('地图依数据源呈现');
    await tester.scrollUntilVisible(lastNote, 400, scrollable: creditsScroll);
    expect(lastNote.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(lastNote).dy, lessThan(740));
  });
}
