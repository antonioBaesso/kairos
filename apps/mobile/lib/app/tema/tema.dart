import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import 'cores.dart';

final temaClaro = _montar(coresClaras, Brightness.light);
final temaEscuro = _montar(coresEscuras, Brightness.dark);

const _cantosDoPainel = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(Cantos.painel)),
);

ThemeData _montar(CoresApp cores, Brightness brilho) {
  final esquema =
      ColorScheme.fromSeed(seedColor: cores.acao, brightness: brilho).copyWith(
        primary: cores.acao,
        onPrimary: cores.sobreAcao,
        surface: cores.superficie,
        onSurface: cores.texto,
        onSurfaceVariant: cores.textoSecundario,
      );
  final base = ThemeData(
    colorScheme: esquema,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: cores.fundo,
    extensions: [cores],
  );
  final textos = base.textTheme.apply(
    bodyColor: cores.texto,
    displayColor: cores.texto,
  );
  return base.copyWith(
    textTheme: textos.copyWith(
      headlineMedium: textos.headlineMedium?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
      titleLarge: textos.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      titleMedium: textos.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      labelLarge: textos.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      bodyMedium: textos.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        height: 1.42,
      ),
      labelSmall: textos.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: cores.fundo,
      foregroundColor: cores.texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cores.painel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Cantos.painel),
        ),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cores.painel,
      shape: _cantosDoPainel,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: cores.painel,
      // No tamanho padrão, a data é cortada com a tela deitada
      headerHeadlineStyle: textos.titleLarge,
      shape: _cantosDoPainel,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(alvoDeToque, alvoDeToque),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cantos.campo),
        ),
      ),
    ),
  );
}
