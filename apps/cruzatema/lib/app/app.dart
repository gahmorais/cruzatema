import 'package:cruzatema/app/localization_delegates.dart';
import 'package:cruzatema/app/router.dart';
import 'package:cruzatema/features/store/application/ad_coordinator.dart';
import 'package:cruzatema/features/store/application/ads_startup.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Brand seed color of CruzaTema.
const brandSeed = Color(0xFF1E6F5C);

/// Root widget of CruzaTema.
class CruzaTemaApp extends ConsumerStatefulWidget {
  /// Creates the root widget.
  const new({super.key});

  @override
  ConsumerState<CruzaTemaApp> createState() => _CruzaTemaAppState();
}

class _CruzaTemaAppState extends ConsumerState<CruzaTemaApp> {
  @override
  void initState() {
    super.initState();
    // Counts solved puzzles from the start of the session.
    ref.read(adCoordinatorProvider);
    // Consent forms need a screen: start ads after the first frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(adsStartupProvider),
    );
  }

  @override
  Widget build(BuildContext context) {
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
