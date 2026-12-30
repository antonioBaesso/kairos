import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/perfil.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/assistente/domain/sugestao_do_perfil.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

Horario _todoDia(int abre, int fecha) => Horario(
  fusoMinutos: -180,
  periodos: [
    for (var d = 1; d <= 7; d++)
      Periodo(dia: d, abre: abre * 60, fecha: fecha * 60),
  ],
);

PontoInteresse _lugar(
  String nome,
  Categoria categoria, {
  List<String> temas = const [],
  Horario? horario,
  double norte = 0.001,
  int fama = 0,
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: categoria,
  temas: temas,
  fama: fama,
  horario: horario,
  local: Coordenada(ondeEstou.lat + norte, ondeEstou.lng),
);

final _teatro = _lugar(
  'Ópera do Centro',
  Categoria.turismo,
  temas: ['teatro'],
  norte: 0.01,
);
final _cinema = _lugar('Cine Rex', Categoria.cinema, norte: 0.012);
final _sauna = _lugar('Sauna Vapor', Categoria.turismo);
final _balada = _lugar('Porão', Categoria.balada);
final _bar = _lugar('Boteco', Categoria.bar);
final _sushi = _lugar('Hakka Sushi', Categoria.restaurante);
final _cantina = _lugar('Cantina', Categoria.restaurante, temas: ['italian']);

Memoria _gosta(List<String> gostos) => Memoria(gostos: gostos);

Contexto _contexto(Memoria m, List<PontoInteresse> lugares) => Contexto(
  centro: ondeEstou,
  agora: noiteDeDomingo,
  lugares: lugares,
  perfil: Perfil.de(m),
);

String? _sugere(
  Memoria m,
  List<PontoInteresse> lugares, {
  List<String> recentes = const [],
}) => sugerirPeloPerfil(_contexto(m, lugares), recentes: recentes)?.lugar.nome;

void main() {
  setUp(() => idiomaAtual = Idioma.portugues);

  test('quem gosta de teatro e cinema recebe isso, e não o mais perto', () {
    final m = _gosta(['gosta de teatro', 'gosta de cinema']);
    final todos = [_sauna, _balada, _bar, _teatro, _cinema];
    expect(_sugere(m, todos), 'Ópera do Centro');
    expect(_sugere(m, todos, recentes: ['Ópera do Centro']), 'Cine Rex');
    // Com os dois já sugeridos, volta o mais antigo, e nunca um de fora
    expect(
      _sugere(m, todos, recentes: ['Ópera do Centro', 'Cine Rex']),
      'Ópera do Centro',
    );
    expect(_sugere(m, [_sauna, _balada, _bar]), isNull);
  });

  test('outro perfil recebe outra coisa dos mesmos lugares', () {
    final todos = [_teatro, _cinema, _balada, _sushi, _cantina];
    expect(_sugere(_gosta(['likes nightclubs']), todos), 'Porão');
    expect(_sugere(_gosta(['adora comida japonesa']), todos), 'Hakka Sushi');
    expect(_sugere(_gosta(['curte massas']), todos), 'Cantina');
    expect(
      _sugere(const Memoria(escolhas: {Tema.cinema: 3}), todos),
      'Cine Rex',
    );
  });

  test('uma escolha só não faz um costume; o vizinho do gosto serve', () {
    expect(Perfil.de(const Memoria(escolhas: {Tema.bar: 1})).semGostos, isTrue);
    final sugestao = sugerirPeloPerfil(
      _contexto(_gosta(['gosta de cinema']), [_teatro, _bar]),
    )!;
    expect(sugestao.lugar, _teatro);
    expect(sugestao.motivo, 'Combina com seu gosto por cinema');
  });

  test('o que ela recusa não volta, nem pelo costume', () {
    final m = _gosta(['não gosta de balada'])
        .comEscolha({Tema.balada, Tema.bar}, 6);
    expect(_sugere(m, [_balada, _bar]), 'Boteco');
    // O gosto mais novo vale mais
    final mudou = m.comGostos(['gosta de balada']);
    expect(_sugere(mudou, [_balada, _bar]), 'Porão');
    // Recusar um tipo de filme não recusa o cinema
    final terror = _gosta(['gosta de cinema', 'não gosta de filme de terror']);
    expect(_sugere(terror, [_cinema]), 'Cine Rex');
  });

  test('entende as recusas numa frase com os dois', () {
    ({Set<Tema> sim, Set<Tema> nao}) ler(String frase) => (
      sim: {
        for (final t in trechosDe(frase))
          if (t.gosta) ...Tema.citadosEm(t.texto),
      },
      nao: {
        for (final t in trechosDe(frase))
          if (!t.gosta) ...Tema.citadosEm(t.texto),
      },
    );
    for (final frase in [
      'gosto de teatro mas não gosto de balada, bar',
      "I love theater but I don't like nightclubs, bars",
      'Não curto balada nem bar. Adoro teatro!',
    ]) {
      final (:sim, :nao) = ler(frase);
      expect(sim, {Tema.teatro}, reason: frase);
      expect(nao, {Tema.balada, Tema.bar}, reason: frase);
    }
  });

  test('lê a recusa onde quer que ela apareça na frase', () {
    const teatro = 'gosta de teatro';
    const cinema = 'gosta de cinema';
    const semBalada = 'não gosta de balada';
    const semBar = 'não gosta de bares';
    for (final (frase, gostos) in [
      ('não gosto de balada e adoro teatro', [semBalada, teatro]),
      ("I don't like bars and I love theater", [semBar, teatro]),
      ('gosto de cinema, balada não', [cinema, semBalada]),
      ('gosto de tudo menos balada', [semBalada]),
      ('I like bars but not nightclubs', ['gosta de bares', semBalada]),
      ('gosto de teatro e cinema', [teatro, cinema]),
      ('me sugere um bar do meu gosto', <String>[]),
    ]) {
      expect(gostosDitos(frase), gostos, reason: frase);
    }
    for (final gosto in [
      'nunca vai a baladas',
      'não gosta de frequentar baladas',
    ]) {
      final m = Memoria(gostos: [gosto], escolhas: const {Tema.balada: 9});
      expect(_sugere(m, [_balada]), isNull, reason: gosto);
    }
  });

  test('gostar de cinema não traz cinema adulto', () {
    const adulto = PontoInteresse(
      id: 'x',
      nome: 'Cine X',
      categoria: Categoria.cinema,
      local: ondeEstou,
      adulto: true,
    );
    expect(_sugere(_gosta(['gosta de cinema']), [adulto]), isNull);
  });

  test('gostos ditos no modo básico; pedido não é gosto', () {
    expect(gostosDitos('adoro teatro e não gosto de balada'), [
      'gosta de teatro',
      'não gosta de balada',
    ]);
    expect(gostosDitos('tem cinema por perto?'), isEmpty);
    expect(gostosDitos('gosto de homens'), isEmpty);
  });

  test('fechado por muito tempo não é sugerido; abrindo hoje, avisa', () {
    final m = _gosta(['gosta de cinema']);
    PontoInteresse cine(Horario h) =>
        _lugar('Cine', Categoria.cinema, horario: h);
    // São 20h30
    expect(_sugere(m, [cine(_todoDia(10, 20))]), isNull);
    final sugestao = sugerirPeloPerfil(_contexto(m, [cine(_todoDia(22, 24))]))!;
    expect(sugestao.motivo, 'Você gosta de cinema · abre hoje às 22:00');
  });

  test('o motivo não repete no mapa a frase que a pessoa contou', () {
    final sugestao = sugerirPeloPerfil(
      _contexto(_gosta(['curte festas lgbt']), [
        _lugar('Espaço LGBT', Categoria.turismo),
      ]),
    )!;
    expect(sugestao.motivo, 'Combina com o que você contou');
  });

  test('no chat básico, pergunta aberta só traz o perfil', () {
    final c = _contexto(_gosta(['gosta de teatro', 'não gosta de balada']), [
      _sauna,
      _balada,
      _teatro,
    ]);
    List<String> nomes(String m, Contexto c) => [
      for (final s in RegrasLocais.sugerir(m, c).sugestoes) s.lugar.nome,
    ];
    expect(nomes('o que fazer agora?', c), ['Ópera do Centro']);
    // Pediu balada: vale o pedido
    expect(nomes('quero uma balada', c), ['Porão']);
    expect(nomes('não quero balada', c), ['Ópera do Centro']);
    final longe = RegrasLocais.sugerir(
      'o que fazer?',
      _contexto(_gosta(['gosta de teatro']), [_bar]),
    );
    expect(longe.texto, contains('Não achei nada do seu gosto'));
  });

  test('entre os que combinam, o famoso vem antes do mais perto', () {
    final arena = _lugar('Arena', Categoria.turismo, temas: ['teatro']);
    final municipal = _lugar(
      'Municipal',
      Categoria.turismo,
      temas: ['teatro'],
      fama: 3,
      norte: 0.01,
    );
    final torre = _lugar('Torre', Categoria.turismo, fama: 5);
    final todos = [arena, torre, municipal];
    final m = _gosta(['gosta de teatro']);
    expect(_sugere(m, todos), 'Municipal');
    // Famoso, mas fora do perfil, não entra
    expect(_sugere(m, [torre]), isNull);
    final r = RegrasLocais.sugerir('tem teatro?', _contexto(m, todos));
    expect(r.sugestoes.map((s) => s.lugar), [municipal, arena]);
  });

  test('contar dois gostos no chat traz os dois', () {
    final cinemas = [
      for (var i = 0; i < 4; i++) _lugar('Cine $i', Categoria.cinema),
    ];
    final r = RegrasLocais.sugerir(
      'I love theater and movies',
      _contexto(_gosta(['likes theater', 'likes movies']), [
        ...cinemas,
        _teatro,
        _bar,
      ]),
    );
    expect(r.sugestoes, hasLength(3));
    expect(r.sugestoes.map((s) => s.lugar), contains(_teatro));
    expect(r.sugestoes.map((s) => s.lugar), isNot(contains(_bar)));
  });

  test('pedir comida japonesa não traz qualquer restaurante', () {
    final r = RegrasLocais.sugerir(
      'onde tem comida japonesa?',
      _contexto(const Memoria(), [_cantina, _sushi]),
    );
    expect(r.sugestoes.map((s) => s.lugar), [_sushi]);
  });

  test('o roteiro básico prefere o gosto e pula o que ela recusa', () {
    final aberto = _todoDia(0, 24);
    final museu = _lugar(
      'Museu',
      Categoria.turismo,
      temas: ['museu'],
      horario: aberto,
      norte: 0.004,
    );
    final mirante = _lugar(
      'Mirante',
      Categoria.turismo,
      temas: ['mirante'],
      horario: aberto,
    );
    final balada = _lugar('Clube', Categoria.balada, horario: aberto);
    final paradas = montarRoteiro(
      const PreferenciasRoteiro(horas: 6),
      _contexto(_gosta(['gosta de museu', 'não gosta de balada']), [
        balada,
        mirante,
        museu,
      ]),
    );
    expect(paradas.first.lugar, museu);
    expect(paradas.map((p) => p.lugar), isNot(contains(balada)));
  });

  test('a memória soma as escolhas, esfria as antigas e cabe no pedido', () {
    var m = const Memoria().comEscolha({Tema.bar}, 50);
    m = m.comEscolha({Tema.teatro}, 12);
    expect(m.escolhas, {Tema.bar: 25, Tema.teatro: 6});
    expect(m.costumes, [Tema.bar, Tema.teatro]);
    final cheia = m.comGostos([for (var i = 0; i < 40; i++) 'gosto $i']);
    expect(cheia.gostos, hasLength(30));
    expect(cheia.paraOAssistente, hasLength(30));
    expect(cheia.paraOAssistente.last, 'costuma escolher: bares, teatro');
    expect(m.semCostume(Tema.bar).costumes, [Tema.teatro]);
  });
}
