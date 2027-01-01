import 'dart:async';

import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';

import '../domain/coordenada.dart';
import '../domain/horario.dart';
import '../domain/lugares_proximos.dart';
import '../domain/ponto_interesse.dart';

/// Lugares fictícios, sem servidor. Só para o modo demonstração.
///
/// São Paulo e Rio têm exemplos próprios. Em outro ponto, os de São Paulo
/// aparecem em volta de onde a pessoa está e ficam parados se ela andar.
final class LugaresDemonstracao implements RepositorioLugares {
  LugaresDemonstracao(this._relogio);

  final Relogio _relogio;
  Coordenada? _outroPonto;

  static const _saoPaulo = Coordenada(-23.5614, -46.6559);
  static const _rio = Coordenada(-22.9511, -43.1809);
  static const _alcance = 10000.0;
  static const _entreConferencias = Duration(seconds: 15);

  @override
  Future<Result<LugaresProximos>> buscar(
    Coordenada centro, {
    int? metros,
    int? alemDe,
  }) async => Ok(_emVoltaDe(centro));

  @override
  Stream<Result<NovidadeLugares>> acompanhar(Coordenada centro) =>
      Stream.multi((saida) {
        var antes = _emVoltaDe(centro);
        saida.add(Ok(ListaCompleta(antes)));
        final conferencias = Timer.periodic(_entreConferencias, (_) {
          final agora = _emVoltaDe(centro);
          final igual = const ListEquality<PontoInteresse>().equals(
            agora.lugares,
            antes.lugares,
          );
          antes = agora;
          saida.add(Ok(igual ? const NadaMudou() : ListaCompleta(agora)));
        });
        saida.onCancel = conferencias.cancel;
      });

  LugaresProximos _emVoltaDe(Coordenada centro) {
    final agora = _relogio.agora().toUtc();
    bool perto(Coordenada? c) => c != null && c.distanciaAte(centro) < _alcance;

    final List<PontoInteresse> lugares;
    if (perto(_saoPaulo)) {
      lugares = [for (final e in _emSaoPaulo) e.lugar(agora)];
    } else if (perto(_rio)) {
      lugares = [for (final e in _noRio) e.lugar(agora)];
    } else {
      if (!perto(_outroPonto)) _outroPonto = centro;
      lugares = [
        for (final e in _emSaoPaulo)
          e.lugar(agora, de: _saoPaulo, para: _outroPonto),
      ];
    }
    return LugaresProximos(
      lugares: lugares,
      atualizadoEm: agora,
      demonstracao: true,
    );
  }
}

typedef _Evento = ({String titulo, String descricao, int inicio, int fim});

final class _Exemplo {
  const _Exemplo(
    this.id,
    this.nome,
    this.categoria,
    this.local,
    this.endereco, {
    required this.abre,
    required this.fecha,
    this.foto,
    this.evento,
    this.temas = const [],
  });

  final String id;
  final String nome;
  final Categoria categoria;
  final Coordenada local;
  final String endereco;
  final int abre;
  final int fecha;
  final String? foto;
  final _Evento? evento;
  final List<String> temas;

  /// Com [de] e [para], leva o exemplo para outro ponto do mundo.
  PontoInteresse lugar(DateTime agora, {Coordenada? de, Coordenada? para}) {
    final movido = de != null && para != null;
    final onde = movido
        ? Coordenada(
            para.lat + local.lat - de.lat,
            para.lng + local.lng - de.lng,
          )
        : local;
    // Aproximação pela longitude, suficiente para dados de exemplo
    final fuso = (onde.lng / 15).round() * 60;
    return PontoInteresse(
      id: movido
          ? '$id@${para.lat.toStringAsFixed(3)},${para.lng.toStringAsFixed(3)}'
          : id,
      nome: nome,
      categoria: categoria,
      local: onde,
      endereco: movido ? tr('Sample address', 'Endereço de exemplo') : endereco,
      temas: temas,
      foto: foto == null ? null : Uri(scheme: 'demo', path: foto),
      horario: Horario(
        fusoMinutos: fuso,
        periodos: [
          for (var dia = 1; dia <= 7; dia++)
            Periodo(dia: dia, abre: abre, fecha: fecha),
        ],
      ),
      programacao: [
        if (evento case final e?) _programar(e, agora, Duration(minutes: fuso)),
      ],
    );
  }

  static Programacao _programar(_Evento e, DateTime agora, Duration fuso) {
    final local = agora.add(fuso);
    // De madrugada ainda vale o evento que começou no dia anterior
    final minuto = local.hour * 60 + local.minute;
    final ontem = minuto < e.fim - 24 * 60 ? 1 : 0;
    final meiaNoite = DateTime.utc(
      local.year,
      local.month,
      local.day - ontem,
    ).subtract(fuso);
    return Programacao(
      titulo: e.titulo,
      descricao: e.descricao,
      inicio: meiaNoite.add(Duration(minutes: e.inicio)),
      fim: meiaNoite.add(Duration(minutes: e.fim)),
    );
  }
}

List<_Exemplo> get _emSaoPaulo => [
  _Exemplo(
    'demo-bar-do-patio',
    'Bar do Pátio',
    Categoria.bar,
    const Coordenada(-23.5601, -46.6565),
    'Al. Santos · Bela Vista, São Paulo',
    abre: 17 * 60,
    fecha: 0,
    foto: 'bar',
    evento: (
      titulo: tr('Jazz on the patio', 'Jazz no pátio'),
      descricao: tr(
        'Live trio on the patio, with outdoor tables and good drinks.',
        'Trio ao vivo no pátio, com mesas ao ar livre e bons drinques.',
      ),
      inicio: 20 * 60,
      fim: 22 * 60,
    ),
  ),
  _Exemplo(
    'demo-casa-manjericao',
    'Casa Manjericão',
    Categoria.restaurante,
    const Coordenada(-23.5577, -46.6498),
    'R. Pamplona · Bela Vista, São Paulo',
    abre: 12 * 60,
    fecha: 23 * 60,
    foto: 'comida',
    evento: (
      titulo: tr('House dinner', 'Jantar da casa'),
      descricao: tr(
        'Wood-fired pizza, starters to share and a menu that changes with the season.',
        'Pizza no forno a lenha, entradas para dividir e um cardápio que muda com a '
            'estação.',
      ),
      inicio: 19 * 60,
      fim: 23 * 60,
    ),
  ),
  _Exemplo(
    'demo-cine-aurora',
    'Cine Aurora',
    Categoria.cinema,
    const Coordenada(-23.5656, -46.6507),
    'R. Augusta · Consolação, São Paulo',
    abre: 14 * 60,
    fecha: 23 * 60 + 30,
    foto: 'cinema',
    evento: (
      titulo: tr('Film screening', 'Sessão de cinema'),
      descricao: tr(
        'An independent film in a cosy street cinema.',
        'Uma sessão de filmes independentes em uma sala intimista de rua.',
      ),
      inicio: 21 * 60,
      fim: 23 * 60,
    ),
  ),
  _Exemplo(
    'demo-subsolo',
    'Subsolo',
    Categoria.balada,
    const Coordenada(-23.5698, -46.6613),
    'R. Augusta · Consolação, São Paulo',
    abre: 23 * 60,
    fecha: 5 * 60,
    foto: 'balada',
    evento: (
      titulo: tr('Electronic night', 'Noite eletrônica'),
      descricao: tr(
        'Local DJs fill the floor with house and disco until dawn.',
        'DJs locais ocupam a pista com house e disco até a madrugada.',
      ),
      inicio: 23 * 60,
      fim: 29 * 60,
    ),
  ),
  _Exemplo(
    'demo-mirante-da-vila',
    'Mirante da Vila',
    Categoria.turismo,
    const Coordenada(-23.5538, -46.6571),
    'Bela Vista, São Paulo',
    abre: 9 * 60,
    fecha: 18 * 60,
    temas: const ['mirante'],
  ),
];

List<_Exemplo> get _noRio => [
  _Exemplo(
    'demo-bar-da-enseada',
    'Bar da Enseada',
    Categoria.bar,
    const Coordenada(-22.9478, -43.1857),
    'Praia de Botafogo · Rio de Janeiro',
    abre: 17 * 60,
    fecha: 60,
    foto: 'enseada',
    evento: (
      titulo: tr('Sunset at the Enseada', 'Fim de tarde na Enseada'),
      descricao: tr(
        'Snacks and drinks on a terrace overlooking Botafogo bay.',
        'Petiscos e drinques em um terraço, com vista para a baía de '
            'Botafogo.',
      ),
      inicio: 17 * 60,
      fim: 20 * 60,
    ),
  ),
  _Exemplo(
    'demo-mesa-da-praia',
    'Mesa da Praia',
    Categoria.restaurante,
    const Coordenada(-22.9560, -43.1814),
    'Botafogo · Rio de Janeiro',
    abre: 12 * 60,
    fecha: 22 * 60,
    foto: 'praia',
    evento: (
      titulo: tr('Flavours of the coast', 'Sabores da costa'),
      descricao: tr(
        'Fresh fish and Brazilian dishes to share over an unhurried lunch.',
        'Peixe fresco e pratos brasileiros para dividir em um almoço sem '
            'pressa.',
      ),
      inicio: 12 * 60,
      fim: 16 * 60,
    ),
  ),
];
