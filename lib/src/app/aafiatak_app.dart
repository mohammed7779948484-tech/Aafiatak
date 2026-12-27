import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../design_system/design_system.dart';
import 'patient_flow.dart';
import 'connected_patient_flow.dart';

class AafiatakApp extends StatelessWidget {
  const AafiatakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عافيتك',
      debugShowCheckedModeBanner: false,
      theme: AafiatakTheme.light,
      builder: (context, child) => ColoredBox(
        color: AafiatakColors.surfaceContainer,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: child,
          ),
        ),
      ),
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const bool.fromEnvironment('LEGACY_UI')
          ? const PatientFlow()
          : const ConnectedPatientFlow(),
    );
  }
}
