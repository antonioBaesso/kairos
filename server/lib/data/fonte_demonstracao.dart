import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

/// Lugares fictícios em São Paulo e no Rio. Só para o modo demonstração.
final class FonteDemonstracao implements FontePontos {
  const FonteDemonstracao(this._relogio);

  final Relogio _relogio;

  static const _fuso = -180;

  @override
  bool get demonstracao => true;

  @override
  List<String> get atribuicoes => const [];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async =>
      Ok([for (final e in _exemplos) e.noDia(_relogio.agora().toUtc())]);
}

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
  final ({String titulo, String descricao, int inicio, int fim})? evento;
  final List<String> temas;

  Ponto noDia(DateTime agoraUtc) {
    const fuso = Duration(minutes: FonteDemonstracao._fuso);
    final local = agoraUtc.add(fuso);
    // De madrugada ainda vale a programação que começou no dia anterior
    final virada = evento != null && evento!.fim > 24 * 60;
    final minuto = local.hour * 60 + local.minute;
    final ontem = virada && minuto < evento!.fim - 24 * 60 ? 1 : 0;
    final meiaNoite = DateTime.utc(
      local.year,
      local.month,
      local.day - ontem,
    ).subtract(fuso);
    return Ponto(
      id: id,
      nome: nome,
      categoria: categoria,
      local: this.local,
      endereco: endereco,
      foto: foto,
      temas: temas,
      horario: Horario(
        fusoMinutos: FonteDemonstracao._fuso,
        periodos: [
          for (var dia = 1; dia <= 7; dia++)
            Periodo(dia: dia, abre: abre, fecha: fecha),
        ],
      ),
      programacao: [
        if (evento case final e?)
          Programacao(
            titulo: e.titulo,
            descricao: e.descricao,
            inicio: meiaNoite.add(Duration(minutes: e.inicio)),
            fim: meiaNoite.add(Duration(minutes: e.fim)),
          ),
      ],
    );
  }
}

const _exemplos = [
  _Exemplo(
    'demo-bar-do-patio',
    'Bar do Pátio',
    Categoria.bar,
    Coordenada(-23.5601, -46.6565),
    'Al. Santos · Bela Vista, São Paulo',
    abre: 17 * 60,
    fecha: 0,
    foto: 'demo:bar',
    evento: (
      titulo: 'Jazz no pátio',
      descricao:
          'Trio ao vivo no pátio, com mesas ao ar livre e bons drinques.',
      inicio: 20 * 60,
      fim: 22 * 60,
    ),
  ),
  _Exemplo(
    'demo-casa-manjericao',
    'Casa Manjericão',
    Categoria.restaurante,
    Coordenada(-23.5577, -46.6498),
    'R. Pamplona · Bela Vista, São Paulo',
    abre: 12 * 60,
    fecha: 23 * 60,
    foto: 'demo:comida',
    evento: (
      titulo: 'Jantar da casa',
      descricao:
          'Pizza no forno a lenha, entradas para dividir e um cardápio que muda com a '
          'estação.',
      inicio: 19 * 60,
      fim: 23 * 60,
    ),
  ),
  _Exemplo(
    'demo-cine-aurora',
    'Cine Aurora',
    Categoria.cinema,
    Coordenada(-23.5656, -46.6507),
    'R. Augusta · Consolação, São Paulo',
    abre: 14 * 60,
    fecha: 23 * 60 + 30,
    foto: 'demo:cinema',
    evento: (
      titulo: 'Sessão de cinema',
      descricao:
          'Uma sessão de filmes independentes em uma sala intimista de rua.',
      inicio: 21 * 60,
      fim: 23 * 60,
    ),
  ),
  _Exemplo(
    'demo-subsolo',
    'Subsolo',
    Categoria.balada,
    Coordenada(-23.5698, -46.6613),
    'R. Augusta · Consolação, São Paulo',
    abre: 23 * 60,
    fecha: 5 * 60,
    foto: 'demo:balada',
    evento: (
      titulo: 'Noite eletrônica',
      descricao: 'DJs locais ocupam a pista com house e disco até a madrugada.',
      inicio: 23 * 60,
      fim: 29 * 60,
    ),
  ),
  _Exemplo(
    'demo-mirante-da-vila',
    'Mirante da Vila',
    Categoria.turismo,
    Coordenada(-23.5538, -46.6571),
    'Bela Vista, São Paulo',
    abre: 9 * 60,
    fecha: 18 * 60,
    temas: ['mirante'],
  ),
  _Exemplo(
    'demo-bar-da-enseada',
    'Bar da Enseada',
    Categoria.bar,
    Coordenada(-22.9478, -43.1857),
    'Praia de Botafogo · Rio de Janeiro',
    abre: 17 * 60,
    fecha: 60,
    foto: 'demo:enseada',
    evento: (
      titulo: 'Fim de tarde na Enseada',
      descricao:
          'Petiscos e drinques em um terraço, com vista para a baía de '
          'Botafogo.',
      inicio: 17 * 60,
      fim: 20 * 60,
    ),
  ),
  _Exemplo(
    'demo-mesa-da-praia',
    'Mesa da Praia',
    Categoria.restaurante,
    Coordenada(-22.9560, -43.1814),
    'Botafogo · Rio de Janeiro',
    abre: 12 * 60,
    fecha: 22 * 60,
    foto: 'demo:praia',
    evento: (
      titulo: 'Sabores da costa',
      descricao:
          'Peixe fresco e pratos brasileiros para dividir em um almoço sem '
          'pressa.',
      inicio: 12 * 60,
      fim: 16 * 60,
    ),
  ),
];
