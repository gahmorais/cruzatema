import 'package:cruzatema/features/daily/application/daily_challenge.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Plays today's challenge, as its own daily attempt.
class DailyScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The session is fixed once loaded, so a screen left open past midnight
    // keeps playing the day it was opened.
    final session = ref.watch(
      dailyChallengeProvider.select((c) => c.whenData((v) => v.session)),
    );
    return switch (session) {
      AsyncData(:final value) => PlayScreen(
        session: value,
        title: l10n.dailyTitle,
      ),
      AsyncError() => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.dailyUnavailable)),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}
