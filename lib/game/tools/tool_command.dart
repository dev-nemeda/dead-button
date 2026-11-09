enum GameTool {
  pause,
  rewind,
  reset;

  // Legacy source compatibility for the phase1 scene.
  static const pauseBarrier = pause;
}

/// The command is applied BEFORE movement at this simulation tick.
final class ToolCommand {
  const ToolCommand({
    required this.tick,
    required this.tool,
    this.targetId = 'b1',
    this.rewindTicks = 120,
  });

  factory ToolCommand.fromJson(Map<String, dynamic> json) => ToolCommand(
    tick: json['tick'] as int,
    tool: GameTool.values.byName(json['tool'] as String),
    targetId: json['targetId'] as String,
    rewindTicks: json['rewindTicks'] as int? ?? 120,
  );

  final int tick;
  final GameTool tool;
  final String targetId;
  final int rewindTicks;

  Map<String, Object?> toJson() => {
    'tick': tick,
    'tool': tool.name,
    'targetId': targetId,
    'rewindTicks': rewindTicks,
  };
}
