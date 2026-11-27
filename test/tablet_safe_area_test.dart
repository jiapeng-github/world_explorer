import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_explorer/app/atlas_app.dart';
import 'package:world_explorer/app/services.dart';
import 'package:world_explorer/data/database/atlas_database.dart';

void main() {
  testWidgets('reader toolbar and contents follow the tablet taskbar inset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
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
}
