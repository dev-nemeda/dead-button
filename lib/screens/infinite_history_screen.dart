import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/layout.dart';
import '../modes/mode_controller.dart';
import 'mode_widgets.dart';

class InfiniteHistoryScreen extends StatefulWidget {
  const InfiniteHistoryScreen({required this.controller, super.key});
  final ModeController controller;

  @override
  State<InfiniteHistoryScreen> createState() => _InfiniteHistoryScreenState();
}

class _InfiniteHistoryScreenState extends State<InfiniteHistoryScreen> {
  static const _pageSize = 8;
  int _page = 0;
  int? _openingIndex, _retryIndex;
  String? _launchError;

  Future<void> _open(int index) async {
    if (_openingIndex != null || widget.controller.busy) return;
    final route = ModalRoute.of<void>(context);
    setState(() {
      _openingIndex = index;
      _retryIndex = index;
      _launchError = null;
    });
    try {
      final run = await widget.controller.openInfinite(index);
      if (mounted && run != null && route?.isCurrent == true) {
        unawaited(
          Navigator.pushNamed(context, '/generated-game', arguments: run),
        );
      }
    } on Object {
      if (mounted) {
        setState(
          () => _launchError =
              'Dieses Level konnte nicht geladen werden. Bitte versuche es erneut.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final history = widget.controller.infiniteHistory;
      final pageCount = math.max(1, (history.length / _pageSize).ceil());
      final page = math.min(_page, pageCount - 1);
      final busy = _openingIndex != null || widget.controller.busy;
      final error = _launchError ?? widget.controller.error;
      return Scaffold(
        appBar: AppBar(title: const Text('Bisherige Levels')),
        body: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModeStorageNotice(controller: widget.controller),
              Text(
                'Deine INFINITE-Räume',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                '${history.length} gespeicherte Levels. Öffne einen Raum zum Weiterspielen oder Wiederholen.',
              ),
              const SizedBox(height: 24),
              if (busy)
                const ModeLoading(label: 'Gespeichertes Level wird geladen …'),
              if (error != null) ...[
                ModeMessage(
                  message: error,
                  onRetry: busy || _retryIndex == null
                      ? null
                      : () => unawaited(_open(_retryIndex!)),
                ),
                const SizedBox(height: 16),
              ],
              if (history.isEmpty)
                const Text(
                  'Dein erster INFINITE-Raum wartet in der Levelauswahl.',
                ),
              // The index contains metadata only; opening a row loads its leaf.
              for (final summary
                  in history.skip(page * _pageSize).take(_pageSize)) ...[
                Card.filled(
                  child: ListTile(
                    key: ValueKey('history-${summary.index}'),
                    enabled: !busy,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    title: Text(
                      'INFINITE ${summary.index} · ${summary.difficulty.label}',
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${summary.completed ? 'Abgeschlossen · Erneut spielen' : 'Angefangen · Weiterspielen'}\nSeed ${summary.seed} · ${summary.generatorVersion}',
                      ),
                    ),
                    trailing: Icon(
                      summary.completed
                          ? Icons.check_circle_outline_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    onTap: busy ? null : () => unawaited(_open(summary.index)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (history.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Seite ${page + 1} von $pageCount',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('history-previous'),
                      onPressed: busy || page == 0
                          ? null
                          : () => setState(() => _page = page - 1),
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text('ZURÜCK'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('history-next'),
                      onPressed: busy || page + 1 >= pageCount
                          ? null
                          : () => setState(() => _page = page + 1),
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: const Text('WEITERE'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
