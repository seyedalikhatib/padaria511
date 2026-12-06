import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'presentation/windows/windows_shell.dart';
import 'dart:io';
import 'presentation/android/android_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: Padaria511App()));
}

class Padaria511App extends StatelessWidget {
  const Padaria511App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Padaria 511',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
     home: (Platform.isAndroid || Platform.isIOS)
    ? const AndroidShell()
    : const WindowsShell(),
    );
  }
}