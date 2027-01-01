import 'dart:math';

import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

import 'perfil.dart';
import 'plano.dart';
import 'roteiro.dart';
import 'tema.dart';

final class PedidoDeSurpresa {
  const PedidoDeSurpresa({this.inicio, this.km = 3});

  /// O dia e o turno que a pessoa disse. Sem nenhum, ou se já passou, é agora.
  factory PedidoDeSurpresa.ler(String mensagem, DateTime agora) {
    final texto = simplificar(mensagem);
    bool diz(String partes) => RegExp('\\b(?:$partes)\\b').hasMatch(texto);
    final dias = diz('depois de amanha|day after tomorrow')
        ? 2
        : diz('amanha|tomorrow')
        ? 1
        : 0;
    final hora = diz('noite|night|tonight|evening')
        ? 19
        : diz('de manha|pela manha|morning')
        ? 10
        : 14;
    if (dias == 0 && diz('mais tarde|later')) {
      return const PedidoDeSurpresa().outrasTentativas(agora).first;
    }
    if (dias == 0 && hora != 19) return const PedidoDeSurpresa();
    final local = agora.toLocal();
    final inicio = DateTime(local.year, local.month, local.day + dias, hora);
    return PedidoDeSurpresa(inicio: inicio.isAfter(agora) ? inicio : null);
  }

  static const horas = 3;
  static const paradas = 2;

  /// Até onde a procura vai sozinha, uma vez só, sem nada mais perto.
  static const kmAmpliado = 5;

  /// Só se a pessoa pedir.
  static const kmMaximo = 10;

  /// Nulo começa agora.
  final DateTime? inicio;
  final int km;

  String porEscrito(DateTime agora) => [
    tr('Surprise me', 'Me surpreenda'),
    if (inicio case final i?) quandoComeca(i, agora, null),
    if (km == kmMaximo) tr('up to $km km', 'até $km km'),
  ].join(', ');

  /// O que mudar quando nada foi encontrado: o horário ou a distância.
  List<PedidoDeSurpresa> outrasTentativas(DateTime agora) {
    final depoisDe = (inicio ?? agora).add(const Duration(hours: 1));
    final local = agora.toLocal();
    DateTime as(int dias, int hora) =>
        DateTime(local.year, local.month, local.day + dias, hora);
    return [
      PedidoDeSurpresa(
        inicio: [
          as(0, 14),
          as(0, 19),
          as(1, 14),
          as(1, 19),
        ].firstWhere((h) => h.isAfter(depoisDe), orElse: () => as(2, 14)),
        km: km,
      ),
      if (km < kmMaximo) PedidoDeSurpresa(inicio: inicio, km: kmMaximo),
    ];
  }
}

/// "Me surpreenda" e "outra surpresa", nas duas línguas.
bool pedeSurpresa(String mensagem) => _pede.hasMatch(simplificar(mensagem));

/// "Esse bar me surpreendeu", "não quero outra surpresa" e "uma surpresa para a
/// Ana" não são pedidos. A negação só vale perto: "não sei o que fazer, me
/// surpreenda" é um.
final _pede = RegExp(
  r"(?<!\b(?:nao|nada|nunca|nem|sem|not|nothing|never|"
  r"(?:do|does|did|would|wo|will|ca|could)n['’]?t)(?: \w+){0,2} )"
  r'(?<!\b(?:would|will|could|might|may) )'
  r'(?:\bme surpreend(?:a|er)\b|^(?:entao |vai |por favor,? )?me surpreende\b|'
  r'\bsurpreend[ae][ -]me\b|\bme fa(?:ca|z) uma surpresa\b|'
  r'\b(?:outra|quero uma) surpresa\b'
  r'(?!.*\b(?:para|pra|pro)\b(?! '
  r'(?:mim|hoje|amanha|depois de amanha|a noite|mais tarde|agora)\b))|'
  r'\broteiro[ -]surpresa\b|\bsurprise me\b|'
  r'\banother surprise\b(?!.* for\b'
  r'(?! (?:me|today|tonight|tomorrow|the day after tomorrow|later|now)\b))|'
  r'\bsurprise itinerary\b)',
);

/// Duas paradas fora do costume da pessoa.
final class Surpresa {
  const Surpresa({
    required this.paradas,
    required this.pedido,
    required this.km,
    required this.transporte,
    required this.modoDaPrimeira,
    this.costume,
  });

  final List<Parada> paradas;
  final PedidoDeSurpresa pedido;

  /// Até onde se procurou. Passa de [pedido] quando não havia nada mais perto.
  final int km;
  final Transporte transporte;

  /// De onde a pessoa está até a primeira parada.
  final Transporte modoDaPrimeira;

  /// O que a pessoa mais escolhe. Nulo sem histórico: aí nada se diz dela.
  final Tema? costume;

  /// Só fatos: nenhuma dedução sobre quem a pessoa é.
  String motivo(Parada p) {
    final tipo = switch (p.lugar.categoria) {
      _ when p.lugar.temas.contains(Tema.teatro.codigo) => tr(
        'a theater',
        'um teatro',
      ),
      Categoria.balada => tr('a nightclub', 'uma balada'),
      Categoria.bar => tr('a bar', 'um bar'),
      Categoria.restaurante => tr('a restaurant', 'um restaurante'),
      Categoria.cinema => tr('a cinema', 'um cinema'),
      Categoria.turismo => tr('an attraction', 'um ponto turístico'),
    };
    return switch (costume) {
      final c? => tr(
        'You usually choose ${c.nome}; this is $tipo.',
        'Você costuma escolher ${c.nome}; este é $tipo.',
      ),
      null => tr(
        "It isn't in your favorites or trips; this is $tipo.",
        'Não está nos seus favoritos nem nas suas viagens; este é $tipo.',
      ),
    };
  }
}

/// O que não surpreende a pessoa.
final class Conhecidos {
  Conhecidos({
    required Iterable<PontoInteresse> guardados,
    required this.jaSugeridos,
    required Memoria memoria,
  }) : _ids = {for (final l in guardados) l.id},
       _guardados = List.unmodifiable(guardados),
       _costumes = memoria.costumes.toSet(),
       _perfil = Perfil.de(memoria);

  final Set<String> _ids;
  final List<PontoInteresse> _guardados;
  final Set<String> jaSugeridos;
  final Set<Tema> _costumes;
  final Perfil _perfil;

  bool surpreende(PontoInteresse l) =>
      !_ids.contains(l.id) &&
      !jaSugeridos.contains(l.id) &&
      !_deCostume(l) &&
      !_perfil.recusa(l) &&
      // O mesmo lugar pode estar no mapa duas vezes, com outro id
      !_guardados.any(
        (g) =>
            g.local.distanciaAte(l.local) < 100 &&
            simplificar(g.nome) == simplificar(l.nome),
      );

  /// A fonte só marca alguns como atração, e a tela chama todos de ponto
  /// turístico.
  bool _deCostume(PontoInteresse l) {
    final temas = Tema.doLugar(l);
    return temas.any(_costumes.contains) ||
        _costumes.contains(Tema.atracao) &&
            l.categoria == Categoria.turismo &&
            !temas.contains(Tema.teatro);
  }
}

/// Sorteia [quantas] paradas entre [opcoes], todas abertas durante a visita e
/// dentro do tempo. Vazia quando não há como.
List<Parada> sortearParadas(
  List<PontoInteresse> opcoes, {
  required Coordenada centro,
  required DateTime inicio,
  required int km,
  required Transporte transporte,
  required Random sorte,
  int quantas = PedidoDeSurpresa.paradas,
}) {
  final perto = [
    for (final l in opcoes)
      if (centro.distanciaAte(l.local) <= km * 1000) l,
  ];
  // Perto da hora de abrir, vale esperar um pouco
  for (final espera in const [0, 30, 60]) {
    final comeco = inicio.add(Duration(minutes: espera));
    final fim = comeco.add(const Duration(hours: PedidoDeSurpresa.horas));
    List<Parada> possiveis(Coordenada de, DateTime hora, List<Parada> antes) =>
        [
          for (final l in perto)
            if (!antes.any((a) => a.lugar.id == l.id))
              if (visitar(l, de, hora, Ritmo.equilibrado, transporte)
                  case final p
                  when !p.saida.isAfter(fim) && custoDaVisita(p, antes) != null)
                p,
        ];
    final primeiras = possiveis(centro, comeco, const []);
    for (var i = 0; i < _tentativas && primeiras.isNotEmpty; i++) {
      final primeira = primeiras.removeAt(_sorteado(primeiras.length, sorte));
      if (quantas == 1) return [primeira];
      final seguintes = possiveis(primeira.lugar.local, primeira.saida, [
        primeira,
      ]).sortedBy<num>((p) => custoDaVisita(p, [primeira])!);
      if (seguintes.isNotEmpty) {
        final melhores = min(3, seguintes.length);
        return [primeira, seguintes[_sorteado(melhores, sorte)]];
      }
    }
  }
  return const [];
}

/// Cada uma olha todos os lugares; mais que isto faria a tela esperar.
const _tentativas = 60;

int _sorteado(int quantos, Random sorte) =>
    min((sorte.nextDouble() * quantos).floor(), quantos - 1);
