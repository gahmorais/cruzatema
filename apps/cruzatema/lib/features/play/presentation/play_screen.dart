import 'package:cruzatema/features/catalog/presentation/home_screen.dart';
import 'package:cruzatema/features/play/application/play_controller.dart';
import 'package:cruzatema/features/play/presentation/clue_bar.dart';
import 'package:cruzatema/features/play/presentation/crossword_grid.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

enum _Action { check, revealLetter, revealEntry }

/// Plays one puzzle: grid, clue bar and keyboard.
class PlayScreen extends ConsumerStatefulWidget {
  /// Creates the screen for [puzzleId].
  const new({required this.puzzleId, super.key});

  /// Puzzle to play.
  final String puzzleId;

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  static final _letter = RegExp(r'^[a-zA-Z]$');

  late final AppLifecycleListener _lifecycle;

  String get puzzleId => widget.puzzleId;

  PlayController get _controller =>
      ref.read(playControllerProvider(puzzleId).notifier);

  @override
  void initState() {
    super.initState();
    // The clock stops while the app is in the background.
    _lifecycle = AppLifecycleListener(
      onHide: () => _controller.pause(),
      onShow: () => _controller.resume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = playControllerProvider(puzzleId);
    final controller = ref.read(provider.notifier);

    ref.listen(provider.select((s) => s.value?.isCompleted ?? false), (
      previous,
      completed,
    ) {
      if (previous == false && completed) {
        final progress = ref.read(provider).requireValue.progress;
        _showCompleted(context, progress.elapsed, progress.hintsUsed);
      }
    });

    final size = ref.watch(
      provider.select(
        (s) => s.whenData((v) => (v.puzzle.grid.width, v.puzzle.grid.height)),
      ),
    );

    final title = ref.watch(
      provider.select(
        (s) => s.value == null
            ? null
            : l10n.puzzleSubtitle(
                formatName(l10n, s.value!.puzzle.format),
                s.value!.puzzle.difficulty,
              ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: title == null ? null : Text(title),
        actions: [
          PopupMenuButton<_Action>(
            tooltip: l10n.playActions,
            icon: const Icon(Icons.lightbulb_outline),
            onSelected: (action) => _onAction(context, action),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _Action.check,
                child: Text(l10n.playCheckEntry),
              ),
              PopupMenuItem(
                value: _Action.revealLetter,
                child: Text(l10n.playRevealLetter),
              ),
              PopupMenuItem(
                value: _Action.revealEntry,
                child: Text(l10n.playRevealEntry),
              ),
            ],
          ),
        ],
      ),
      body: switch (size) {
        AsyncData(value: (final width, final height)) => Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            if (event.logicalKey == LogicalKeyboardKey.backspace) {
              controller.backspace();
              return KeyEventResult.handled;
            }
            final character = event.character;
            if (character != null && _letter.hasMatch(character)) {
              controller.typeLetter(character);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Center(
                      child: CrosswordGrid(
                        puzzleId: puzzleId,
                        width: width,
                        height: height,
                      ),
                    ),
                  ),
                ),
                ClueBar(puzzleId: puzzleId),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
                  child: LetterKeyboard(
                    onLetter: controller.typeLetter,
                    onBackspace: controller.backspace,
                    backspaceLabel: l10n.keyboardBackspace,
                  ),
                ),
              ],
            ),
          ),
        ),
        AsyncError() => Center(child: Text(l10n.playLoadError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _onAction(BuildContext context, _Action action) async {
    final controller = ref.read(playControllerProvider(puzzleId).notifier);
    final denied = AppLocalizations.of(context).playHintDenied;
    final messenger = ScaffoldMessenger.of(context);
    final granted = switch (action) {
      _Action.check => _check(controller),
      _Action.revealLetter => await controller.revealLetter(),
      _Action.revealEntry => await controller.revealEntry(),
    };
    if (!granted) {
      messenger.showSnackBar(SnackBar(content: Text(denied)));
    }
  }

  static bool _check(PlayController controller) {
    controller.checkEntry();
    return true;
  }

  void _showCompleted(BuildContext context, Duration elapsed, int hints) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.playCompletedTitle),
        content: Text(l10n.playCompletedBody(formatElapsed(elapsed), hints)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.go('/');
            },
            child: Text(l10n.playCompletedBack),
          ),
        ],
      ),
    );
  }
}

/// [elapsed] as `m:ss`, or `h:mm:ss` from one hour on.
String formatElapsed(Duration elapsed) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = elapsed.inHours;
  final minutes = elapsed.inMinutes.remainder(60);
  final seconds = elapsed.inSeconds.remainder(60);
  return hours > 0
      ? '$hours:${two(minutes)}:${two(seconds)}'
      : '$minutes:${two(seconds)}';
}
