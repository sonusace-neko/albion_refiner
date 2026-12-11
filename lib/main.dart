import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'content/field_help.dart';
import 'logic/refining_chain.dart';
import 'logic/refining_report.dart';
import 'platform/pdf_download.dart';

part 'chain_page.dart';
part 'widgets/refining_widgets.dart';
part 'widgets/forge_branding.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AlbionRefiner());
}

class AlbionRefiner extends StatelessWidget {
  const AlbionRefiner({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Albion Refiner',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          visualDensity: VisualDensity.standard,
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: Color(0xFF9E3026),
            selectionColor: Color(0x339E3026),
          ),
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF9E3026),
            onPrimary: Color(0xFFFFF4DC),
            secondary: Color(0xFFA77B39),
            surface: Color(0xFFF4EBD7),
            onSurface: Color(0xFF352A21),
            error: Color(0xFFA12824),
            outline: Color(0xFFB9A27B),
          ),
          scaffoldBackgroundColor: const Color(0xFF24211D),
          filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            textStyle: const TextStyle(
                fontWeight: FontWeight.w700, letterSpacing: 0.4),
          )),
          outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            side: const BorderSide(color: Color(0xFF9E3026)),
          )),
          dividerColor: const Color(0xFFD4C09B),
          cardTheme: CardThemeData(
            elevation: 2,
            shadowColor: Colors.black38,
            margin: const EdgeInsets.only(bottom: 16),
            color: const Color(0xFFF4EBD7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
              side: const BorderSide(color: Color(0xFFC4AB7E)),
            ),
          ),
          iconButtonTheme: IconButtonThemeData(
              style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: const Color(0xFFFFF0CF),
          )),
          expansionTileTheme: const ExpansionTileThemeData(
            iconColor: Color(0xFF9E3026),
            collapsedIconColor: Color(0xFF80643E),
            textColor: Color(0xFF352A21),
            collapsedTextColor: Color(0xFF352A21),
            shape: Border(),
            collapsedShape: Border(),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFFFFBF2),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            constraints: const BoxConstraints(minHeight: 52),
            labelStyle: const TextStyle(color: Color(0xFF6E5940)),
            helperStyle: const TextStyle(color: Color(0xFF6E5940), height: 1.4),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Color(0xFFC8B28C))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide:
                    const BorderSide(color: Color(0xFF9E3026), width: 2)),
          ),
        ),
        home: const Scaffold(
            body: DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF332920), Color(0xFF1D1B18)],
          )),
          child: ChainPage(),
        )),
      );
}
