import 'dart:async';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:material_ui/material_ui.dart' show Theme;

import '../apoio/abrir_app.dart';
import '../apoio/falsos.dart';

typedef _Estado = ({
  LugaresFalsos lugares,
  LocalizacaoFalsa? localizacao,
  String texto,
});

const _semRede = FalhaLugares('Sem conexão com a internet.');

/// Os cinco estados de docs/DESIGN.md.
Map<String, _Estado Function()> _estados = {
  'carregando': () => (
    lugares: LugaresFalsos()..espera = Completer<void>(),
    localizacao: null,
    texto: 'Buscando lugares…',
  ),
  'vazio': () => (
    lugares: LugaresFalsos(),
    localizacao: null,
    texto: 'Nenhum lugar encontrado por aqui.',
  ),
  'erro': () => (
    lugares: LugaresFalsos()
      ..resposta = const Erro(FalhaLugares('Fora do ar.')),
    localizacao: null,
    texto: 'Fora do ar.',
  ),
  'sem conexão': () => (
    lugares: LugaresFalsos()..resposta = const Erro(_semRede),
    localizacao: null,
    texto: _semRede.mensagem,
  ),
  'sem permissão': () => (
    lugares: LugaresFalsos(),
    localizacao: LocalizacaoFalsa(atual: PermissaoLocalizacao.negadaParaSempre),
    texto: 'Abrir ajustes do app',
  ),
};

void main() {
  for (final tema in Brightness.values) {
    for (final MapEntry(key: nome, value: criar) in _estados.entries) {
      testWidgets('$nome no tema ${tema.name}: aparece e dá para ler', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = tema;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final estado = criar();
        await abrirApp(
          tester,
          demo: false,
          lugares: estado.lugares,
          localizacao: estado.localizacao,
        );
        await tester.pump(const Duration(seconds: 1));
        final texto = find.text(estado.texto);
        expect(texto.hitTestable(), findsOneWidget);
        expect(Theme.of(tester.element(texto)).brightness, tema);
        await expectLater(
          tester,
          meetsGuideline(
            CustomMinimumContrastGuideline(finder: texto, minimumRatio: 4.5),
          ),
        );
      });
    }
  }
}
