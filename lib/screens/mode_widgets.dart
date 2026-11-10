import 'dart:async';

import 'package:flutter/material.dart';

import '../modes/mode_controller.dart';

/// Separate from the Story notice because the two stores can fail independently.
class ModeStorageNotice extends StatelessWidget {
  const ModeStorageNotice({required this.controller, super.key});
  final ModeController controller;

  @override
  Widget build(BuildContext context) {
    final message = controller.saveError ?? controller.notice;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: ModeMessage(
        message: message,
        isError: controller.saveError != null,
        onRetry: controller.saveError == null
            ? null
            : () => unawaited(controller.retrySave()),
        retryLabel: 'ERNEUT SPEICHERN',
      ),
    );
  }
}

class ModeMessage extends StatelessWidget {
  const ModeMessage({
    required this.message,
    this.onRetry,
    this.retryLabel = 'ERNEUT VERSUCHEN',
    this.isError = true,
    super.key,
  });
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: isError ? colors.errorContainer : colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(
                  color: isError ? colors.onErrorContainer : colors.onSurface,
                ),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onRetry,
                child: Text(retryLabel, textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ModeLoading extends StatelessWidget {
  const ModeLoading({this.label = 'Aufgabe wird vorbereitet …', super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (MediaQuery.disableAnimationsOf(context))
            const Icon(Icons.hourglass_top_rounded)
          else
            const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(label),
        ],
      ),
    ),
  );
}

class DailyChallengeCard extends StatelessWidget {
  const DailyChallengeCard({
    required this.daily,
    required this.onOpen,
    super.key,
  });
  final DailySummary daily;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text('DAILY', style: theme.textTheme.titleLarge),
                Icon(
                  daily.completed
                      ? Icons.check_circle_outline_rounded
                      : Icons.today_rounded,
                  color: theme.colorScheme.secondary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${daily.date} · UTC', style: theme.textTheme.labelLarge),
            const SizedBox(height: 12),
            Text(
              daily.completed
                  ? 'Tagesaufgabe geschafft. Du kannst sie erneut spielen.'
                  : 'Eine Aufgabe pro UTC-Tag. Ganz offline.',
              style: theme.textTheme.bodyLarge,
            ),
            if (daily.attempts > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${daily.attempts} ${daily.attempts == 1 ? 'Versuch' : 'Versuche'}',
                style: theme.textTheme.labelLarge,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              key: const ValueKey('open-daily'),
              onPressed: onOpen,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                daily.completed ? 'ERNEUT SPIELEN' : 'HEUTE SPIELEN',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
