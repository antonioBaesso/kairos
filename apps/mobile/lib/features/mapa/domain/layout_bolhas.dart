import 'dart:math';

import 'package:collection/collection.dart';

import 'coordenada.dart';
import 'horario.dart';
import 'ponto_interesse.dart';

/// Parte da tela onde as bolhas podem ficar. O eixo y cresce para baixo.
final class QuadroMapa {
  const QuadroMapa({
    required this.largura,
    required this.altura,
    required this.origem,
    required this.metrosPorPixel,
    this.alturaRotulo = 38,
    this.obstaculo,
  });

  final double largura;
  final double altura;

  /// Onde o centro (o usuário) aparece.
  final Point<double> origem;
  final double metrosPorPixel;

  /// Espaço para o nome e a distância abaixo de cada bolha.
  final double alturaRotulo;

  /// Círculo num canto, coberto por outro elemento. As bolhas param antes.
  final ({Point<double> centro, double raio})? obstaculo;

  /// Se até a maior bolha caberia centrada na origem. Sem isso, as mais
  /// próximas ficariam de fora.
  bool get comportaOrigem =>
      _limiteNaReta(this, Bolha.maiorDiametro, 0, 0) != null;
}

final class Bolha {
  const Bolha({
    required this.lugar,
    required this.distancia,
    required this.diametro,
    required this.posicao,
  });

  static const menorDiametro = 56.0;
  static const maiorDiametro = 112.0;

  /// A partir desta distância, em metros, todas têm o menor tamanho.
  static const distanciaDoMenor = 3000.0;

  /// Cresce com a proximidade e com a disponibilidade: perto e aberto é a
  /// maior. Nenhuma fica menor que [menorDiametro].
  static double diametroPara(double metros, SituacaoHorario? situacao) {
    final perto = 1 - min(metros / distanciaDoMenor, 1);
    final disponivel = switch (situacao) {
      Aberto() => 1.0,
      // Pode estar aberto: some pouco, para não parecer fechado
      null => 0.8,
      Fechado() => 0.4,
    };
    return menorDiametro + (maiorDiametro - menorDiametro) * perto * disponivel;
  }

  final PontoInteresse lugar;

  /// Metros até o centro.
  final double distancia;
  final double diametro;

  /// Centro da bolha na tela.
  final Point<double> posicao;

  @override
  bool operator ==(Object other) =>
      other is Bolha &&
      other.lugar == lugar &&
      other.distancia == distancia &&
      other.diametro == diametro &&
      other.posicao == posicao;

  @override
  int get hashCode => Object.hash(lugar, distancia, diametro, posicao);
}

/// Lugares que não couberam, do mais perto ao mais longe da pessoa.
final class GrupoBolhas {
  const GrupoBolhas({required this.lugares, required this.posicao});

  final List<PontoInteresse> lugares;
  final Point<double> posicao;

  String get rotulo => '+${lugares.length}';

  @override
  bool operator ==(Object other) =>
      other is GrupoBolhas &&
      other.posicao == posicao &&
      const ListEquality<PontoInteresse>().equals(other.lugares, lugares);

  @override
  int get hashCode => Object.hash(posicao, Object.hashAll(lugares));
}

final class LayoutBolhas {
  const LayoutBolhas({required this.bolhas, this.grupo});

  /// Da mais perto à mais longe do ponto de partida.
  final List<Bolha> bolhas;
  final GrupoBolhas? grupo;

  @override
  bool operator ==(Object other) =>
      other is LayoutBolhas &&
      other.grupo == grupo &&
      const ListEquality<Bolha>().equals(other.bolhas, bolhas);

  @override
  int get hashCode => Object.hash(Object.hashAll(bolhas), grupo);
}

/// Posiciona os lugares ao redor do centro, cada um na direção geográfica real.
///
/// Cada bolha só anda na reta que sai do centro: fica no ponto exato do mapa ou
/// se afasta. Só se aproxima quando o ponto está fora da tela, e aí para na
/// borda. O que não couber vai para um grupo. Os mais próximos têm prioridade, e
/// quem tem foto passa na frente de quem não tem, até [_vantagemDaFoto].
///
/// O tamanho depende da distância até [centro] e de o lugar estar aberto em
/// [agora]. As retas saem de [partida], o
/// ponto do mapa que está na origem do quadro; em geral é o próprio centro.
LayoutBolhas calcularLayout(
  Iterable<PontoInteresse> lugares, {
  required Coordenada centro,
  required DateTime agora,
  required QuadroMapa quadro,
  Coordenada? partida,
}) {
  final origem = partida ?? centro;
  final porPrioridade = [
    for (final l in lugares)
      (
        l,
        origem.distanciaAte(l.local) / (l.foto == null ? 1 : _vantagemDaFoto),
      ),
  ]..sort(_maisPerto);

  Bolha? colocar(PontoInteresse lugar, List<Bolha> antes) {
    final distancia = centro.distanciaAte(lugar.local);
    final diametro = Bolha.diametroPara(
      distancia,
      lugar.horario?.situacaoEm(agora),
    );
    final posicao = _Reta.criar(
      quadro,
      antes,
      diametro: diametro,
      direcao: origem.direcaoAte(lugar.local) * pi / 180,
    )?.aPartirDe(origem.distanciaAte(lugar.local) / quadro.metrosPorPixel);
    return posicao == null
        ? null
        : Bolha(
            lugar: lugar,
            distancia: distancia,
            diametro: diametro,
            posicao: posicao,
          );
  }

  /// [bolhas] com mais [lugar], refeitas dele em diante: quem está mais longe
  /// fica atrás. Nulo se alguma deixar de caber.
  List<Bolha>? incluir(PontoInteresse lugar, List<Bolha> bolhas) {
    (PontoInteresse, double) medida(PontoInteresse l) =>
        (l, origem.distanciaAte(l.local));
    final novo = medida(lugar);
    final i = bolhas.indexWhere((b) => _maisPerto(novo, medida(b.lugar)) < 0);
    final perto = i < 0 ? bolhas : bolhas.sublist(0, i);
    final longe = i < 0 ? const <Bolha>[] : bolhas.sublist(i);
    final novas = [...perto];
    for (final l in [lugar, for (final b in longe) b.lugar]) {
      final bolha = colocar(l, novas);
      if (bolha == null) return null;
      novas.add(bolha);
    }
    return novas;
  }

  var bolhas = <Bolha>[];
  final escolhidos = <PontoInteresse>[];
  final sobras = <PontoInteresse>[];
  for (final (lugar, _) in porPrioridade) {
    if (incluir(lugar, bolhas) case final novas?) {
      bolhas = novas;
      escolhidos.add(lugar);
    } else {
      sobras.add(lugar);
    }
  }
  if (sobras.isEmpty) return LayoutBolhas(bolhas: bolhas);

  // O grupo também precisa de espaço: se faltar, a última escolhida entra
  var posicaoGrupo = _vagaDoGrupo(quadro, bolhas);
  while (posicaoGrupo == null && bolhas.isNotEmpty) {
    final ultimo = escolhidos.removeLast();
    bolhas.removeWhere((b) => b.lugar == ultimo);
    sobras.add(ultimo);
    posicaoGrupo = _vagaDoGrupo(quadro, bolhas);
  }
  // Na lista, as distâncias escritas são até a pessoa, e a ordem as segue
  final porDistancia = [
    for (final l in sobras) (l, centro.distanciaAte(l.local)),
  ]..sort(_maisPerto);
  return LayoutBolhas(
    bolhas: bolhas,
    grupo: GrupoBolhas(
      lugares: [for (final (l, _) in porDistancia) l],
      posicao: posicaoGrupo ?? Point(quadro.largura / 2, quadro.altura / 2),
    ),
  );
}

/// Um lugar com foto disputa espaço como se estivesse este tanto mais perto.
const _vantagemDaFoto = 4;

/// No empate decide o id, e não a ordem de chegada.
int _maisPerto((PontoInteresse, double) a, (PontoInteresse, double) b) {
  final porDistancia = a.$2.compareTo(b.$2);
  return porDistancia != 0 ? porDistancia : a.$1.id.compareTo(b.$1.id);
}

/// Diâmetro reservado para o marcador "Você".
const _diametroUsuario = 44.0;
const _folga = 0.01;

/// Procura lugar para o grupo a partir da borda de baixo, girando a tela toda.
Point<double>? _vagaDoGrupo(QuadroMapa quadro, List<Bolha> bolhas) {
  for (var graus = 0; graus < 360; graus += 10) {
    final vaga = _Reta.criar(
      quadro,
      bolhas,
      diametro: Bolha.menorDiametro,
      direcao: (180 + graus) * pi / 180,
    )?.maisLonge();
    if (vaga != null) return vaga;
  }
  return null;
}

/// Reta que sai do centro do mapa, com os trechos já ocupados por outras bolhas.
///
/// Cada bolha ocupa um círculo que inclui o rótulo. Como o rótulo desloca todos
/// os círculos igualmente, basta comparar os centros das bolhas.
final class _Reta {
  const _Reta(this._origem, this._dx, this._dy, this._limite, this._ocupados);

  /// Nula se uma bolha de [diametro] não couber nem no centro.
  static _Reta? criar(
    QuadroMapa quadro,
    List<Bolha> bolhas, {
    required double diametro,
    required double direcao,
  }) {
    final dx = sin(direcao), dy = -cos(direcao);
    final limite = _limiteNaReta(quadro, diametro, dx, dy);
    if (limite == null) return null;

    final ocupados = <(double, double)>[];
    void ocupar(Point<double> outro, double diametroOutro) {
      final soma =
          (diametro + diametroOutro) / 2 + quadro.alturaRotulo + _folga;
      final proximo = outro.x * dx + outro.y * dy;
      final resto =
          proximo * proximo -
          (outro.x * outro.x + outro.y * outro.y) +
          soma * soma;
      if (resto <= 0) return;
      final meio = sqrt(resto);
      ocupados.add((proximo - meio, proximo + meio));
    }

    ocupar(const Point(0, 0), _diametroUsuario);
    for (final b in bolhas) {
      ocupar(b.posicao - quadro.origem, b.diametro);
    }
    final ate = _antesDoObstaculo(quadro, diametro, dx, dy, limite);
    return ate == null ? null : _Reta(quadro.origem, dx, dy, ate, ocupados);
  }

  final Point<double> _origem;
  final double _dx;
  final double _dy;
  final double _limite;
  final List<(double, double)> _ocupados;

  /// Em [desejado] ou depois dele, atrás de tudo o que já está na reta.
  Point<double>? aPartirDe(double desejado) {
    var r = min(desejado, _limite);
    for (final (_, fim) in _ocupados) {
      r = max(r, fim);
    }
    return r <= _limite ? _ponto(r) : null;
  }

  /// O ponto livre mais afastado do centro.
  Point<double>? maisLonge() {
    var r = _limite;
    final doFim = [..._ocupados]..sort((a, b) => b.$2.compareTo(a.$2));
    for (final (inicio, fim) in doFim) {
      if (r > inicio && r < fim) r = inicio;
    }
    return r >= 0 ? _ponto(r) : null;
  }

  Point<double> _ponto(double r) =>
      Point(_origem.x + _dx * r, _origem.y + _dy * r);
}

/// [limite], ou menos se o obstáculo estiver no caminho. Nulo se ele cobrir a
/// própria origem.
double? _antesDoObstaculo(
  QuadroMapa q,
  double diametro,
  double dx,
  double dy,
  double limite,
) {
  final obstaculo = q.obstaculo;
  if (obstaculo == null) return limite;
  // O círculo da bolha inclui o rótulo, e por isso o centro dele é mais baixo
  final centro =
      obstaculo.centro - q.origem - Point<double>(0, q.alturaRotulo / 2);
  final soma = (diametro + q.alturaRotulo) / 2 + obstaculo.raio;
  final proximo = centro.x * dx + centro.y * dy;
  final resto =
      proximo * proximo -
      (centro.x * centro.x + centro.y * centro.y) +
      soma * soma;
  if (resto <= 0) return limite;
  final (inicio, fim) = (proximo - sqrt(resto), proximo + sqrt(resto));
  if (fim <= 0) return limite;
  return inicio < 0 ? null : min(limite, inicio);
}

/// Até onde o centro da bolha pode ir sem que ela saia do quadro.
double? _limiteNaReta(QuadroMapa q, double diametro, double dx, double dy) {
  final lateral = (diametro + q.alturaRotulo) / 2;
  final esquerda = lateral, direita = q.largura - lateral;
  final topo = diametro / 2;
  final base = q.altura - diametro / 2 - q.alturaRotulo;
  final o = q.origem;
  if (o.x < esquerda || o.x > direita || o.y < topo || o.y > base) return null;
  var limite = double.infinity;
  if (dx > 1e-9) limite = min(limite, (direita - o.x) / dx);
  if (dx < -1e-9) limite = min(limite, (esquerda - o.x) / dx);
  if (dy > 1e-9) limite = min(limite, (base - o.y) / dy);
  if (dy < -1e-9) limite = min(limite, (topo - o.y) / dy);
  return limite;
}
