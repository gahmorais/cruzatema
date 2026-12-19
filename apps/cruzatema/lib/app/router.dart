import 'package:cruzatema/features/catalog/presentation/home_screen.dart';
import 'package:cruzatema/features/play/presentation/play_screen.dart';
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
          path: 'play/:puzzleId',
          builder: (context, state) =>
              PlayScreen(puzzleId: state.pathParameters['puzzleId']!),
        ),
      ],
    ),
  ],
);
