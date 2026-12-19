import 'package:cruzatema/app/localization_delegates.dart';
import 'package:cruzatema/app/router.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Brand seed color of CruzaTema.
const brandSeed = Color(0xFF1E6F5C);

/// Root widget of CruzaTema.
class CruzaTemaApp extends ConsumerWidget {
  /// Creates the root widget.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: const Locale('pt'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: buildUiKitTheme(seed: brandSeed),
      darkTheme: buildUiKitTheme(seed: brandSeed, brightness: Brightness.dark),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
