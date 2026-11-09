// Optional design review helper, excluded from the default test/ suite.
// Run with: flutter test tool/render_review.dart
// Outputs are headless Flutter widget renders, never Android screenshots.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/app/dead_button_app.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/levels/level_catalog.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/memory_store.dart';

const _output = '.impeccable/review';

Directory _sdkFonts() {
  for (
    var directory = File(Platform.resolvedExecutable).parent;
    directory.parent.path != directory.path;
    directory = directory.parent
  ) {
    final fonts = Directory(
      '${directory.path}/bin/cache/artifacts/material_fonts',
    );
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
  }
  throw StateError(
    'The Flutter SDK local material fonts could not be located.',
  );
}

Future<void> _loadReviewFonts() async {
  final fonts = _sdkFonts();
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(
      Future.value(
        ByteData.sublistView(
          File('${fonts.path}/Roboto-$weight.ttf').readAsBytesSync(),
        ),
      ),
    );
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(
        Future.value(
          ByteData.sublistView(
            File('${fonts.path}/MaterialIcons-Regular.otf').readAsBytesSync(),
          ),
        ),
      ))
      .load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = LevelCatalog.fromJson(
    jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final cases = [
    (
      name: 'home-dark-phone',
      route: '/',
      size: const Size(390, 844),
      theme: AppThemeMode.dark,
      textScale: 1.0,
    ),
    (
      name: 'home-light-phone',
      route: '/',
      size: const Size(390, 844),
      theme: AppThemeMode.light,
      textScale: 1.0,
    ),
    (
      name: 'game-ready-dark-phone',
      route: '/game',
      size: const Size(390, 844),
      theme: AppThemeMode.dark,
      textScale: 1.0,
    ),
    (
      name: 'game-ready-dark-phone-large-text',
      route: '/game',
      size: const Size(320, 568),
      theme: AppThemeMode.dark,
      textScale: 1.8,
    ),
    (
      name: 'levels-dark-phone',
      route: '/levels',
      size: const Size(390, 844),
      theme: AppThemeMode.dark,
      textScale: 1.0,
    ),
    (
      name: 'settings-light-phone',
      route: '/settings',
      size: const Size(390, 844),
      theme: AppThemeMode.light,
      textScale: 1.0,
    ),
    (
      name: 'game-ready-dark-tablet',
      route: '/game',
      size: const Size(1200, 800),
      theme: AppThemeMode.dark,
      textScale: 1.0,
    ),
  ];

  setUpAll(() async {
    await _loadReviewFonts();
    Directory(_output).createSync(recursive: true);
    File('$_output/README.md').writeAsStringSync(
      '''# Headless Flutter widget renders

These are **headless Flutter test renders**, produced from the current worktree by
`flutter test tool/render_review.dart`. They are **not Android screenshots** and
must not be used as emulator/device QA or Store screenshot evidence.

The helper loads Roboto Regular/Medium/Bold and MaterialIcons from the installed
Flutter SDK at test runtime. It adds no font dependency or shipping asset.

Images use 1 image pixel per logical dp. The test simulates 24 dp top and bottom
safe-area insets; Android system chrome is absent. Motion is reduced for stable
review captures. The large-text phone uses text scale 1.8; other captures use 1.0.

The real authored campaign and the native Flutter application/routes are rendered.
Only the first room is unlocked in these fresh local sessions.

Generated UTC: ${DateTime.now().toUtc().toIso8601String()}
''',
    );
    File('$_output/widget-render-manifest.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'kind': 'headless-flutter-widget-render',
        'androidScreenshot': false,
        'storeEvidence': false,
        'fontSource': 'installed Flutter SDK local material fonts',
        'renders': [
          for (final item in cases)
            {
              'file': 'widget-render-${item.name}.png',
              'route': item.route,
              'widthDp': item.size.width,
              'heightDp': item.size.height,
              'theme': item.theme.name,
              'textScale': item.textScale,
            },
        ],
      }),
    );
  });

  for (final item in cases) {
    testWidgets('widget-render-${item.name}', (tester) async {
      tester.view.physicalSize = item.size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = item.textScale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = AppController(
        AppRepository(MemoryStore()),
        FeedbackService(null),
        levelOrder: catalog.ids,
      );
      addTearDown(controller.dispose);
      await controller.updateSettings(
        controller.settings.copyWith(theme: item.theme, reduceMotion: true),
      );
      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: capture,
          child: DeadButtonApp(
            controller: controller,
            level: catalog.levels.first,
            catalog: catalog,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      if (item.route != '/') {
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .pushNamed(item.route);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      final boundary =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await File(
          '$_output/widget-render-${item.name}.png',
        ).writeAsBytes(bytes.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    });
  }
}
