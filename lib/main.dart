import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:showcaseview/showcaseview.dart';
import 'pages/question_banks_page.dart';
import 'services/preload_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize EasyLocalization
  await EasyLocalization.ensureInitialized();

  // Load pre-loaded question packs on first launch
  await PreloadService.loadPreloadedPacks();

  // Lock to portrait orientation only
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const SekuDualApp(),
    ),
  );
}

class SekuDualApp extends StatelessWidget {
  const SekuDualApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Seku Dual',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: Colors.deepPurple,
          secondary: Colors.purpleAccent,
          surface: Colors.grey[900]!,
        ),
        useMaterial3: true,
        // Apply Press Start 2P font for game aesthetic
        textTheme: GoogleFonts.pressStart2pTextTheme(ThemeData.dark().textTheme)
            .copyWith(
          // Reduce font sizes for better readability
          bodyLarge: GoogleFonts.pressStart2p(fontSize: 12, height: 1.0),
          bodyMedium: GoogleFonts.pressStart2p(fontSize: 10, height: 1.0),
          bodySmall: GoogleFonts.pressStart2p(fontSize: 8, height: 1.0),
          titleLarge: GoogleFonts.pressStart2p(fontSize: 14, height: 1.0),
          titleMedium: GoogleFonts.pressStart2p(fontSize: 12, height: 1.0),
          titleSmall: GoogleFonts.pressStart2p(fontSize: 10, height: 1.0),
          labelLarge: GoogleFonts.pressStart2p(fontSize: 10, height: 1.0),
        ),
        cardTheme: CardTheme(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.pressStart2p(fontSize: 10),
          ),
        ),
      ),
      home: ShowCaseWidget(
        builder: (context) => const QuestionBanksPage(),
      ),
    );
  }
}
