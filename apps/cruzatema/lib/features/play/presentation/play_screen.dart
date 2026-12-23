import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/labels.dart';
import 'package:cruzatema/features/play/application/play_controller.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/presentation/clue_bar.dart';
import 'package:cruzatema/features/play/presentation/crossword_grid.dart';
import 'package:cruzatema/features/store/application/ad_coordinator.dart';
import 'package:cruzatema/features/store/application/app_hint_policy.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

enum _Action { check, revealLetter, revealEntry }

/// Plays one puzzle: grid, clue bar and keyboard.
class PlayScreen extends ConsumerStatefulWidget {
  /// Creates the screen for [session]; [title] replaces the default
  /// "format · difficulty".
  const new({required this.session, this.title, super.key});

  /// What to play.
  final PlaySession session;

  /// App bar title, if not the default.
  final String? title;

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  static final _letter = RegExp(r'^[a-zA-Z]$');

  late final AppLifecycleListener _lifecycle;

  PlaySession get session => widget.session;

  PlayController get _controller =>
      ref.read(playControllerProvider(session).notifier);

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
    final provider = playControllerProvider(session);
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

    // Also on opening a puzzle saved full but unsolved: the value is false
    // while it loads.
    ref.listen(provider.select((s) => s.value?.isFilledWithErrors ?? false), (
      previous,
      filledWithErrors,
    ) {
      if (previous == false && filledWithErrors) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.playFilledWithErrors)));
      }
    });

    final size = ref.watch(
      provider.select(
        (s) => s.whenData((v) => (v.puzzle.grid.width, v.puzzle.grid.height)),
      ),
    );

    final defaultTitle = ref.watch(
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
        title: switch (widget.title ?? defaultTitle) {
          final String title => Text(title),
          null => null,
        },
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
                        session: session,
                        width: width,
                        height: height,
                      ),
                    ),
                  ),
                ),
                ClueBar(session: session),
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
    final controller = ref.read(playControllerProvider(session).notifier);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final decision = switch (action) {
      _Action.check => null,
      _Action.revealLetter => await controller.revealLetter(),
      _Action.revealEntry => await controller.revealEntry(),
    };
    if (action == _Action.check) controller.checkEntry();
    final message = switch (decision) {
      HintDenied(reason: HintDenialReason.quotaExhausted) =>
        l10n.hintQuotaExhausted(dailyFreeHints),
      HintDenied(reason: HintDenialReason.adUnavailable) =>
        l10n.hintAdUnavailable,
      HintDenied(reason: HintDenialReason.adNotCompleted) =>
        l10n.hintAdNotCompleted,
      HintGranted() || null => null,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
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
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              // The only moment an interstitial may appear: after a solved
              // puzzle, never in the middle of one.
              await ref.read(adCoordinatorProvider).leavingSolvedPuzzle();
              if (!context.mounted) return;
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
            child: Text(l10n.playCompletedBack),
          ),
        ],
      ),
    );
  }
}
