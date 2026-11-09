enum GameTool { pauseBarrier }

/// The command is applied BEFORE movement at this simulation tick.
final class ToolCommand {
  const ToolCommand({required this.tick, required this.tool});

  final int tick;
  final GameTool tool;
}
