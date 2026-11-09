import 'package:flutter/material.dart';

abstract final class AppSpace {
  static const small = 8.0;
  static const medium = 16.0;
  static const large = 24.0;
  static const section = 32.0;
  static const wide = 840.0;
  static const maxWidth = 1120.0;
}

class PageBody extends StatelessWidget {
  const PageBody({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpace.maxWidth),
          child: child,
        ),
      ),
    ),
  );
}
