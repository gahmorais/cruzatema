import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

/// Replaces `AppLocalizations.localizationsDelegates`: `gen-l10n` still emits
/// the Material and Cupertino delegates from `flutter_localizations`, which
/// do not serve `material_ui` / `cupertino_ui` widgets.
const List<LocalizationsDelegate<Object>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
