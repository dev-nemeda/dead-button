import 'dart:async';

import 'package:flutter/material.dart';

/// Shares route visibility and preserves the existing level selection on return.
final class AppNavigation extends RouteObserver<ModalRoute<void>> {
  final _routes = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    super.didPop(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute == null) {
        _routes.removeAt(index);
      } else {
        _routes[index] = newRoute;
      }
    }
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  void showLevels(BuildContext context) {
    final navigator = Navigator.of(context);
    final existing = _routes.where(
      (route) => route.settings.name == '/levels' && route.isActive,
    );
    if (existing.isNotEmpty) {
      final target = existing.last;
      navigator.popUntil((route) => identical(route, target));
    } else {
      unawaited(navigator.popAndPushNamed('/levels'));
    }
  }
}
