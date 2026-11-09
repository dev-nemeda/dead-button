import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_controller.dart';

class StorageNotice extends StatelessWidget {
  const StorageNotice({required this.controller, super.key});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final message = controller.saveError ?? controller.loadNotice;
    if (message == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
              if (controller.saveError != null)
                TextButton(
                  onPressed: () => unawaited(controller.retrySave()),
                  child: const Text('ERNEUT SPEICHERN'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
