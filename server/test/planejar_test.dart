import 'package:server/application/ganchos.dart';
import 'package:server/application/planejar.dart';
import 'package:server/core/result.dart';
import 'package:server/data/trajetos_estimados.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/planejador.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

const casa = Coordenada(-23.5614, -46.6559);

/// 13:00 de domingo em São Paulo.
final agora = DateTime.utc(2026, 12, 27, 16);
DateTime as(int hora, [int minuto = 0]) =>
    DateTime.utc(2026, 12, 27, hora + 3, minuto);

Candidato lugar(
  String id, {
  double norte = 0.03,
  bool adulto = false,
  bool lgbt = false,
  bool combina = true,
  Horario? horario,
}) => Candidato(
  ponto: Ponto(
    id: id,
    nome: id,
    categoria: Categoria.restaurante,
    local: Coordenada(casa.lat + norte, casa.lng),
    adulto: adulto,
    horario: horario,
  ),
  metros: 3000,
  combina: combina,
  lgbt: lgbt,
);

Horario aberto(int abre, int fecha) => Horario(
  fusoMinutos: -180,
  periodos: [Periodo(dia: 7, abre: abre * 60, fecha: fecha * 60)],
);

final class ModeloFalso implements Planejador {
  Entendido? entendido;
  Montagem? montagem = (texto: 'Bora!', escolhas: []);
  List<List<Candidato>>? vistos;

  @override
  Future<Result<Entendido?>> entender(PedidoDePlano p) async => Ok(entendido);

  @override
  Future<Result<Montagem?>> montar(
    PedidoDePlano p,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
  ) async {
    vistos = candidatos;
    return Ok(montagem);
  }
}

final class BuscaFalsa implements BuscaDeEtapas {
  List<List<Candidato>> devolve = [];

  @override
  Future<Result<List<List<Candidato>>>> buscar(
    Coordenada centro,
    List<Etapa> etapas,
  ) async => Ok(devolve);
}

final class SemTrajeto implements Trajetos {
  @override
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  }) async => null;
}

void main() {
  late ModeloFalso modelo;
  late BuscaFalsa busca;
  setUp(() {
    modelo = ModeloFalso();
    busca = BuscaFalsa();
  });

  Future<Plano?> planejar({
    Transporte? transporte = Transporte.carro,
    bool adultos = false,
    String mensagem = 'algo diferente',
    Trajetos? carro,
  }) async {
    final r =
        await Planejar(
          planejador: modelo,
          busca: busca,
          trajetos: {
            for (final t in Transporte.values) t: TrajetosEstimados(t),
            Transporte.carro: ?carro,
          },
        )(
          PedidoDePlano(
            mensagem: mensagem,
            centro: casa,
            momento: Momento(agora, -180),
            transporte: transporte,
            adultos: adultos,
          ),
        );
    return (r as Ok<Plano?>).valor;
  }

  Entendido roteiro(List<Etapa> etapas, {Transporte? transporte}) => Entendido(
    acao: Acao.roteiro,
    etapas: etapas,
    transporte: transporte,
    aprendidos: [(texto: 'gosta de sushi', sensivel: false)],
  );
  Etapa etapa(int hora, {int minutos = 90}) =>
      Etapa(tipo: TipoEtapa.restaurante, chegada: as(hora), minutos: minutos);

  test('sem saber o transporte, pergunta e guarda o que aprendeu', () async {
    modelo.entendido = roteiro([etapa(20)]);
    final plano = await planejar(transporte: null);
    expect(plano!.acao, Acao.pergunta);
    expect(plano.opcoes, ['Public transport', 'Car', 'On foot']);
    expect(plano.aprendidos.single.texto, 'gosta de sushi');
    expect(modelo.vistos, isNull, reason: 'não gasta a cota à toa');
  });

  test('chega na hora, com trajeto entre as paradas e volta', () async {
    modelo
      ..entendido = roteiro([etapa(15), etapa(20)])
      ..montagem = (
        texto: 'Bora!',
        escolhas: [
          (etapa: 0, id: 'a', motivo: 'Verde.'),
          (etapa: 1, id: 'b', motivo: 'Sushi.'),
        ],
      );
    busca.devolve = [
      [lugar('a')],
      [lugar('c'), lugar('b', norte: -0.03)],
    ];
    final plano = (await planejar())!;
    expect(plano.paradas.map((p) => p.ponto.id), ['a', 'b']);
    expect(plano.paradas.map((p) => p.chegada), [as(15), as(20)]);
    expect(plano.paradas[0].saida, as(16, 30), reason: 'sobra tempo livre');
    expect(plano.paradas[1].trajeto.saida.isBefore(as(20)), isTrue);
    expect(plano.volta!.saida, plano.paradas[1].saida);
  });

  test('id inventado, repetido ou fechado cai na próxima opção', () async {
    modelo
      ..entendido = roteiro([etapa(15), etapa(20)])
      ..montagem = (
        texto: '',
        escolhas: [
          (etapa: 0, id: 'inventado', motivo: 'Ótimas avaliações!'),
          (etapa: 1, id: 'a', motivo: 'De novo.'),
        ],
      );
    busca.devolve = [
      [lugar('a')],
      [lugar('a'), lugar('fechado', horario: aberto(9, 18)), lugar('b')],
    ];
    final plano = (await planejar())!;
    expect(plano.paradas.map((p) => p.ponto.id), ['a', 'b']);
    expect(plano.paradas[0].motivo, isNot(contains('avaliações')));
    expect(modelo.vistos![1].map((c) => c.ponto.id), ['a', 'b']);
  });

  test('atrasado, chega depois; se já fechou, usa outro lugar', () async {
    // Pede para chegar em 1 minuto, e o caminho leva mais
    modelo.entendido = roteiro([
      Etapa(
        tipo: TipoEtapa.cafe,
        chegada: agora.add(const Duration(minutes: 1)),
        minutos: 60,
      ),
    ]);
    busca.devolve = [
      [lugar('fecha logo', horario: aberto(9, 13)), lugar('b')],
      [],
    ];
    busca.devolve[0][0] = lugar(
      'fecha logo',
      horario: const Horario(
        fusoMinutos: -180,
        periodos: [Periodo(dia: 7, abre: 540, fecha: 785)],
      ),
    );
    final parada = (await planejar())!.paradas.single;
    expect(parada.ponto.id, 'b');
    expect(parada.trajeto.saida, agora);
    expect(parada.chegada.isAfter(agora), isTrue);
  });

  test('lugar adulto só entra para quem ligou', () async {
    modelo.entendido = roteiro([etapa(20)]);
    busca.devolve = [
      [lugar('x', adulto: true)],
    ];
    final semOpcao = (await planejar())!;
    expect(semOpcao.acao, Acao.conversa);
    expect(semOpcao.texto, contains('Show adult places'));
    expect((await planejar(adultos: true))!.paradas.single.ponto.id, 'x');
  });

  test('pedido LGBT não é completado com lugar comum', () async {
    Etapa balada({String? manter}) => Etapa(
      tipo: TipoEtapa.balada,
      chegada: as(23),
      minutos: 120,
      lgbt: true,
      manter: manter,
    );
    modelo.entendido = roteiro([balada()]);
    busca.devolve = [
      [lugar('comum'), lugar('Aloka', lgbt: true)],
    ];
    Future<Plano?> pedir() => planejar(mensagem: 'um clube gay');
    expect((await pedir())!.paradas.single.ponto.id, 'Aloka');

    busca.devolve = [
      [lugar('comum')],
    ];
    final nada = (await pedir())!;
    expect(nada.paradas, isEmpty);
    expect(nada.texto, contains('LGBT'));

    // O que a pessoa já aceitou no roteiro continua
    modelo.entendido = roteiro([balada(manter: 'comum')]);
    expect((await pedir())!.paradas.single.ponto.id, 'comum');

    // Vindo só dos gostos, é preferência e não esvazia o roteiro
    modelo.entendido = roteiro([balada()]);
    expect((await planejar())!.paradas.single.ponto.id, 'comum');
  });

  test('o que o app não procura é dito, e não trocado', () async {
    Etapa farmacia() =>
        Etapa(tipo: TipoEtapa.outro, chegada: as(20), minutos: 30);
    modelo.entendido = roteiro([farmacia()]);
    final so = (await planejar(transporte: null))!;
    expect(so.paradas, isEmpty);
    expect(so.texto, contains("can't search"));

    modelo.entendido = roteiro([farmacia(), etapa(20)]);
    busca.devolve = [
      [lugar('a')],
    ];
    final junto = (await planejar())!;
    expect(junto.paradas.single.ponto.id, 'a');
    expect(junto.texto, "Bora! I can't search for that kind of place yet.");
  });

  test('lugar que não combina leva o aviso do código, não o elogio', () async {
    modelo
      ..entendido = roteiro([
        Etapa(
          tipo: TipoEtapa.balada,
          chegada: as(22),
          minutos: 60,
          palavras: const ['forro'],
        ),
      ])
      ..montagem = (
        texto: 'Noite de forró!',
        escolhas: [(etapa: 0, id: 'a', motivo: 'O melhor forró.')],
      );
    busca.devolve = [
      [lugar('a', combina: false)],
    ];
    final plano = (await planejar())!;
    expect(plano.texto, startsWith("I didn't find exactly"));
    expect(plano.paradas.single.motivo, startsWith('Not exactly'));
  });

  test('perto vai a pé; sem como chegar, avisa', () async {
    modelo.entendido = roteiro([etapa(20)]);
    busca.devolve = [
      [lugar('a', norte: 0.004)],
    ];
    final perto = (await planejar(carro: SemTrajeto()))!;
    expect(perto.paradas.single.trajeto.modo, Transporte.aPe);
    busca.devolve = [
      [lugar('a', norte: 0.013)],
    ];
    final medio = (await planejar(carro: SemTrajeto()))!;
    expect(medio.paradas.single.trajeto.modo, Transporte.aPe);
    busca.devolve = [
      [lugar('a')],
    ];
    final longe = (await planejar(carro: SemTrajeto()))!;
    expect(longe.paradas, isEmpty);
    expect(longe.texto, contains("couldn't find"));
  });

  test('no ajuste, o lugar que a pessoa não trocou continua', () async {
    modelo
      ..entendido = Entendido(
        acao: Acao.roteiro,
        transporte: Transporte.carro,
        etapas: [
          Etapa(
            tipo: TipoEtapa.bar,
            chegada: as(20),
            minutos: 60,
            manter: 'Boutique do Samba',
          ),
        ],
      )
      ..montagem = (
        texto: '',
        escolhas: [(etapa: 0, id: 'a', motivo: 'Outro bar.')],
      );
    busca.devolve = [
      [for (var i = 0; i < 9; i++) lugar('$i'), lugar('Boutique do Samba')],
    ];
    final plano = (await planejar())!;
    expect(plano.paradas.single.ponto.nome, 'Boutique do Samba');
    expect(plano.transporte, isNull, reason: 'o app já sabia');
  });

  test('sem cota, fica para o modo básico', () async {
    expect(await planejar(), isNull);
    modelo
      ..entendido = roteiro([etapa(20)])
      ..montagem = null;
    busca.devolve = [
      [lugar('a')],
    ];
    expect(await planejar(), isNull);
  });

  test('antes de guardar, marca como sensível o que o modelo não viu', () {
    final guardar = antesDeGuardar(
      [
        (texto: 'gosta de festas LGBT', sensivel: false),
        (texto: 'é celíaca', sensivel: false),
        (texto: 'Gosta de Sushi!', sensivel: false),
        (texto: 'curte trilha', sensivel: false),
        (texto: 'x' * 81, sensivel: false),
      ],
      ['gosta de sushi'],
    );
    expect(guardar, [
      (texto: 'gosta de festas LGBT', sensivel: true),
      (texto: 'é celíaca', sensivel: true),
      (texto: 'curte trilha', sensivel: false),
    ]);
  });

  test('ninguém fica no lugar depois que ele fecha', () async {
    Etapa etapa(DateTime chegada) => Etapa(
      tipo: TipoEtapa.restaurante,
      palavras: const [],
      lgbt: false,
      chegada: chegada,
      minutos: 120,
    );
    modelo.entendido = Entendido(
      acao: Acao.roteiro,
      texto: '',
      etapas: [etapa(as(20)), etapa(as(22))],
    );
    busca.devolve = [
      [lugar('fecha às 21', horario: aberto(10, 21))],
      [lugar('sem horário', norte: 0.05)],
    ];
    final paradas = (await planejar())!.paradas;
    expect(paradas.map((p) => p.saida), [as(21), as(24)]);

    // Sozinho no roteiro, também
    modelo.entendido = Entendido(
      acao: Acao.roteiro,
      texto: '',
      etapas: [etapa(as(20))],
    );
    expect((await planejar())!.paradas.single.saida, as(21));
  });
}
