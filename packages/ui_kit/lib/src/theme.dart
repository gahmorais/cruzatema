import 'package:material_ui/material_ui.dart';

/// Builds the app theme from a [seed] color, in light or dark [brightness].
ThemeData buildUiKitTheme({
  required Color seed,
  Brightness brightness = Brightness.light,
}) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
    ),
  );
}
