import 'package:cruzatema/features/catalog/presentation/home_screen.dart';
import 'package:cruzatema/features/catalog/presentation/theme_screen.dart';
import 'package:cruzatema/features/daily/presentation/daily_screen.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
import 'package:cruzatema/features/store/presentation/store_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'router.g.dart';

/// Routes of the app.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'theme/:themeId',
          builder: (context, state) =>
              ThemeScreen(themeId: state.pathParameters['themeId']!),
        ),
        GoRoute(
          path: 'play/:puzzleId',
          builder: (context, state) => PlayScreen(
            session: PlaySession.theme(state.pathParameters['puzzleId']!),
          ),
        ),
        GoRoute(
          path: 'store',
          builder: (context, state) => const StoreScreen(),
        ),
        GoRoute(
          path: 'daily',
          builder: (context, state) => const DailyScreen(),
        ),
      ],
    ),
  ],
);
