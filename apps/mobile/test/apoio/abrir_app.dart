import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/conta/application/convite.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/autenticacao.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/lembretes/application/lembretes.dart';
import 'package:kairos/features/mapa/application/como_chegar.dart';
import 'package:kairos/features/mapa/application/pagina_externa.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/widgets/cabecalho_mapa.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/mapa/presentation/widgets/mapa_base.dart';
import 'package:kairos/features/roteiros/application/enviar_ao_calendario.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:kairos/features/widget_inicial/application/manter_widget.dart';
import 'package:latlong2/latlong.dart';
import 'package:kairos/features/visitados/application/meus_visitados.dart';
import 'package:kairos/features/voz/application/ditado.dart';
import 'package:material_ui/material_ui.dart';

import 'assistente.dart';
import 'comentarios.dart';
import 'convite.dart';
import 'falsos.dart';
import 'favoritos.dart';
import 'lembretes.dart';
import 'preferencias.dart';
import 'roteiros.dart';
import 'tela_inicial.dart';
import 'visitados.dart';
import 'voz.dart';

/// Abre o app inteiro, sem tocar no aparelho nem na rede.
Future<void> abrirApp(
  WidgetTester tester, {
  bool demo = true,
  LocalizacaoFalsa? localizacao,
  ImagensFalsas? imagens,
  LugaresFalsos? lugares,
  DateTime? agora,
  Relogio? relogioDoTeste,
  ImageProvider Function(Uri)? fotos,
  AppDeMapasFalso? mapas,
  NavegadorFalso? navegador,
  RepositorioViagens? viagens,
  FavoritosFalsos? favoritos,
  VisitadosFalsos? visitados,
  RoteirosFalsos? roteiros,
  CalendarioFalso? calendario,
  VozFalsa? voz,
  TelaInicialFalsa? telaInicial,
  NotificadorFalso? notificador,
  LembretesFalsos? lembretes,
  Autenticacao? autenticacao,
  ConviteFalso? convite,
  ComentariosFalsos? comentarios,
  GuardadosFalsos? comentariosGuardados,
  PreferenciasFalsas? preferencias,
  Assistente assistente = const RegrasLocais(),
  Planejador planejador = const SemPlanejador(),
  MemoriaFalsa? memoria,
  bool movimento = false,
  Locale lingua = const Locale('pt', 'BR'),
}) async {
  tester.platformDispatcher.localesTestValue = [lingua];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(() => idiomaAtual = Idioma.portugues);
  // O tamanho padrão dos testes não é o de um celular
  if (tester.view.physicalSize == const Size(2400, 1800)) {
    usarTela(tester, const Size(390, 844), texto: _texto(tester));
  }
  // As bolhas balançam sem parar; parado é o padrão para os testes terminarem
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: !movimento);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final relogio = relogioDoTeste ?? RelogioParado(agora ?? noiteDeDomingo);
  await tester.pumpWidget(
    raizDoApp(
      Configuracao.validar(
        demo: demo,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: Configuracao.tileUrlPadrao,
      ),
      aparelho: (_) => [
        servicoLocalizacaoProvider.overrideWithValue(
          localizacao ?? LocalizacaoFalsa(),
        ),
        relogioProvider.overrideWithValue(relogio),
        aleatorioProvider.overrideWithValue(const AcasoFixo(1)),
        repositorioLugaresProvider.overrideWithValue(
          lugares ?? (demo ? LugaresDemonstracao(relogio) : LugaresFalsos()),
        ),
        appDeMapasProvider.overrideWithValue(mapas ?? AppDeMapasFalso()),
        navegadorProvider.overrideWithValue(navegador ?? NavegadorFalso()),
        fotosProvider.overrideWithValue(fotos ?? abrirFoto),
        repositorioPreferenciasProvider.overrideWithValue(
          preferencias ?? PreferenciasFalsas(),
        ),
        repositorioViagensProvider.overrideWithValue(
          viagens ?? ViagensFalsas(),
        ),
        repositorioFavoritosProvider.overrideWithValue(
          favoritos ?? FavoritosFalsos(),
        ),
        repositorioComentariosProvider.overrideWith(
          (ref, _) => comentarios ??= ComentariosFalsos(),
        ),
        comentariosGuardadosProvider.overrideWithValue(
          comentariosGuardados ?? GuardadosFalsos(),
        ),
        autenticacaoProvider.overrideWithValue(
          autenticacao ?? AutenticacaoFalsa(),
        ),
        // Só aparece no teste que o pede, para não cobrir os outros
        repositorioConviteProvider.overrideWithValue(
          convite ?? ConviteFalso(recusou: true),
        ),
        telaInicialProvider.overrideWithValue(
          telaInicial ?? TelaInicialFalsa(),
        ),
        notificadorProvider.overrideWithValue(
          notificador ?? NotificadorFalso(),
        ),
        repositorioLembretesProvider.overrideWithValue(
          lembretes ?? LembretesFalsos(),
        ),
        servicoDeVozProvider.overrideWithValue(voz ?? VozFalsa()),
        calendarioDoAparelhoProvider.overrideWithValue(
          calendario ?? CalendarioFalso(),
        ),
        repositorioVisitadosProvider.overrideWithValue(
          visitados ?? VisitadosFalsos(),
        ),
        repositorioRoteirosProvider.overrideWithValue(
          roteiros ?? RoteirosFalsos(),
        ),
        assistenteProvider.overrideWithValue(assistente),
        planejadorProvider.overrideWithValue(planejador),
        repositorioMemoriaProvider.overrideWithValue(memoria ?? MemoriaFalsa()),
        imagensDoMapaProvider.overrideWithValue(imagens ?? ImagensFalsas()),
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  // O recado de carregando sai, e o mapa ganha o espaço dele
  await tester.pump();
  // E a barra de sugestão entra no lugar
  await tester.pump();
}

double _texto(WidgetTester tester) => tester.platformDispatcher.textScaleFactor;

void usarTela(WidgetTester tester, Size tamanho, {double texto = 1}) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = texto;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// [ponto] está no meio do mapa que sobra entre o cabeçalho e a pesquisa.
void esperarNoMeio(WidgetTester tester, Coordenada ponto) {
  final onde = MapCamera.of(tester.element(find.byType(MarkerLayer)))
      .latLngToScreenOffset(LatLng(ponto.lat, ponto.lng));
  final cabecalho = tester.getRect(find.byType(CabecalhoMapa));
  final pesquisa = tester.getRect(find.byType(PainelPesquisa));
  expect(onde.dx, closeTo(cabecalho.center.dx, 1));
  expect(onde.dy, closeTo((cabecalho.bottom + pesquisa.top) / 2, 1));
}

/// Nenhum erro de layout, nenhum texto cortado nem saindo pela lateral.
void esperarTextoInteiro(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final texto in find.byType(RichText).evaluate()) {
    final paragrafo = texto.renderObject! as RenderParagraph;
    final area = paragrafo.localToGlobal(Offset.zero) & paragrafo.size;
    final largura =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(
      area.left >= 0 && area.right <= largura + 0.01,
      isTrue,
      reason: 'fora da tela: ${paragrafo.text.toPlainText()}',
    );
    expect(
      paragrafo.didExceedMaxLines,
      isFalse,
      reason: 'cortado: ${paragrafo.text.toPlainText()}',
    );
  }
}
