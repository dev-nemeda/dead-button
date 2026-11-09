import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../design/app_theme.dart';
import '../levels/level_definition.dart';
import '../levels/level_catalog.dart';
import '../screens/game_screen.dart';
import '../screens/home_screen.dart';
import '../screens/levels_screen.dart';
import '../screens/settings_screen.dart';
import '../settings/app_settings.dart';
import 'app_controller.dart';

class DeadButtonApp extends StatefulWidget {
  const DeadButtonApp({
    required this.controller,
    required this.level,
    this.catalog,
    super.key,
  });
  final AppController controller;
  final LevelDefinition level;
  final LevelCatalog? catalog;

  @override
  State<DeadButtonApp> createState() => _DeadButtonAppState();
}

class _DeadButtonAppState extends State<DeadButtonApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(
      widget.controller.feedback.setForeground(
        state == AppLifecycleState.resumed,
      ),
    );
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => MaterialApp(
      title: 'DEAD BUTTON',
      debugShowCheckedModeBanner: false,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.forBrightness(Brightness.light),
      darkTheme: AppTheme.forBrightness(Brightness.dark),
      themeMode: switch (widget.controller.settings.theme) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      themeAnimationDuration:
          widget.controller.settings.reduceMotion ||
              WidgetsBinding
                  .instance
                  .platformDispatcher
                  .accessibilityFeatures
                  .disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 200),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: MediaQuery(
            data: media.copyWith(
              disableAnimations:
                  media.disableAnimations ||
                  widget.controller.settings.reduceMotion,
            ),
            child: child!,
          ),
        );
      },
      onGenerateRoute: (settings) {
        final catalog = widget.catalog ?? LevelCatalog([widget.level]);
        Widget screen;
        switch (settings.name) {
          case '/levels':
            screen = LevelsScreen(
              controller: widget.controller,
              level: widget.level,
              catalog: catalog,
            );
          case '/settings':
            screen = SettingsScreen(controller: widget.controller);
          case '/game':
            final id = settings.arguments is String
                ? settings.arguments! as String
                : widget.controller.recommendedLevelId;
            final level = catalog.findById(id);
            if (level == null ||
                !widget.controller.unlockedLevelIds.contains(id)) {
              screen = LevelsScreen(
                controller: widget.controller,
                level: widget.level,
                catalog: catalog,
              );
            } else {
              unawaited(widget.controller.beginLevel(id));
              screen = GameScreen(
                controller: widget.controller,
                level: level,
                catalog: catalog,
              );
            }
          default:
            screen = HomeScreen(
              controller: widget.controller,
              level: widget.level,
            );
        }
        return _AppPageRoute(
          settings: settings,
          builder: (_) => screen,
          reduceMotion: () =>
              widget.controller.settings.reduceMotion ||
              WidgetsBinding
                  .instance
                  .platformDispatcher
                  .accessibilityFeatures
                  .disableAnimations,
        );
      },
    ),
  );
}

class _AppPageRoute extends MaterialPageRoute<void> {
  _AppPageRoute({
    required super.settings,
    required super.builder,
    required this.reduceMotion,
  });
  final bool Function() reduceMotion;

  @override
  Duration get transitionDuration =>
      reduceMotion() ? Duration.zero : super.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion() ? Duration.zero : super.reverseTransitionDuration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => reduceMotion()
      ? child
      : super.buildTransitions(context, animation, secondaryAnimation, child);
}
