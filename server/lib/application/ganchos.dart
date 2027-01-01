import '../core/texto.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';

/// Checagens do código em volta do modelo. Valem mesmo que ele erre ou que
/// alguém tente convencê-lo a ignorar as instruções.

/// Antes da busca: tira o que o app não procura, o que só serve a quem pediu e,
/// se a pessoa disse que vai chover, o que é ao ar livre, a não ser que só haja
/// isso. [ditos] é tudo o que ela contou: gostos e falas anteriores.
List<Etapa> antesDeBuscar(
  List<Etapa> etapas,
  String mensagem, {
  Iterable<String> ditos = const [],
}) {
  final conhecidas = [
    for (final e in etapas)
      if (e.tipo != TipoEtapa.outro) e,
  ];
  final contado = simplificar([mensagem, ...ditos].join('. '));
  final comPerfil = [
    for (final e in conhecidas)
      if (_soSePediu[e.tipo]?.hasMatch(contado) ?? true) e,
  ];
  // Uma etapa só, desse tipo, é o próprio pedido, com outras palavras
  final sei = comPerfil.isEmpty ? conhecidas : comPerfil;
  final texto = simplificar(mensagem);
  final chove = _chuva.hasMatch(texto) && !_semChuva.hasMatch(texto);
  final cobertas = [
    for (final e in sei)
      if (e.tipo != TipoEtapa.parque && e.tipo != TipoEtapa.praia) e,
  ];
  return chove && cobertas.isNotEmpty ? cobertas : sei;
}

/// Ninguém recebe um destes como ideia para completar o passeio.
final _soSePediu = {
  TipoEtapa.sauna: RegExp(
    r'\b(saunas?|spas?|termas|bath\s?houses?|hamm?am|steam|banhos?)\b',
  ),
  TipoEtapa.swing: RegExp(r'\b(swing\w*|casais|couples)\b'),
  TipoEtapa.strip: RegExp(r'\bstrip\w*'),
};

final _chuva = RegExp(r'\b(chuva|chover|chovendo|chuvos[oa]|rain\w*)\b');
final _semChuva = RegExp(
  r"\b(sem chuva|nao (vai|deve) chover|no rain|(won t|not) rain)\b",
);

/// O texto fala de um lugar que não é nenhum dos [certos].
bool falaDeOutro(
  String texto,
  Iterable<Candidato> candidatos,
  Iterable<Ponto> certos,
) {
  final nomes = [for (final p in certos) simplificar(p.nome)];
  final onde = simplificar(texto);
  return candidatos
      .map((c) => simplificar(c.ponto.nome))
      .any(
        (n) =>
            n.length >= 5 &&
            onde.contains(n) &&
            !nomes.any((c) => c.contains(n)),
      );
}

/// Antes de o modelo ver os lugares: tira os adultos, a não ser que a pessoa
/// os tenha ligado, os que estarão fechados na hora e, com [soLgbt], os comuns:
/// é melhor dizer que não achou do que trocar o que ela pediu.
List<Candidato> antesDeEscolher(
  List<Candidato> candidatos,
  Etapa etapa, {
  required bool adultos,
  bool soLgbt = false,
  Set<String> favoritos = const {},
  bool? usarFavoritos,
  int maximo = 8,
}) {
  final servem = candidatos
      .where((c) => adultos || !c.ponto.adulto)
      .where((c) => usarFavoritos != false || !favoritos.contains(c.ponto.id))
      .where((c) => c.ponto.horario?.abertoEm(etapa.chegada) ?? true);
  final mantido = lugarMantido(servem, etapa);
  final outros = servem.where(
    (c) => c != mantido && (!soLgbt || !etapa.lgbt || c.lgbt),
  );
  final primeiro = usarFavoritos ?? false
      ? favoritosEntre(outros, favoritos)
      : const <Candidato>[];
  return [
    ?mantido,
    ...primeiro,
    ...outros.where((c) => !primeiro.contains(c)),
  ].take(maximo).toList();
}

/// Os favoritos que têm o que a etapa pede, e não só o tipo de lugar.
List<Candidato> favoritosEntre(
  Iterable<Candidato> candidatos,
  Set<String> ids,
) => [
  for (final c in candidatos)
    if (c.combina && ids.contains(c.ponto.id)) c,
];

/// O lugar do roteiro anterior que a pessoa não pediu para trocar.
Candidato? lugarMantido(Iterable<Candidato> candidatos, Etapa etapa) {
  final nome = simplificar(etapa.manter ?? '');
  return nome.isEmpty
      ? null
      : candidatos.where((c) => simplificar(c.ponto.nome) == nome).firstOrNull;
}

/// Depois da escolha: o escolhido primeiro e, atrás dele, os reservas. Um id
/// inventado, repetido ou de outra etapa é ignorado.
List<Candidato> depoisDeEscolher(
  List<Candidato> candidatos,
  String? id,
  Set<String> usados,
) {
  final livres = candidatos.where((c) => !usados.contains(c.ponto.id));
  return [
    ...livres.where((c) => c.ponto.id == id),
    ...livres.where((c) => c.ponto.id != id),
  ];
}

/// Antes de guardar: descarta o que é longo ou repetido e marca como sensível
/// o que o modelo deixou passar.
List<Aprendido> antesDeGuardar(List<Aprendido> novos, List<String> gostos) {
  final vistos = {for (final g in gostos) simplificar(g)};
  return [
    for (final (:texto, :sensivel) in novos)
      if (texto.trim().isNotEmpty &&
          texto.length <= 80 &&
          vistos.add(simplificar(texto)))
        (texto: texto.trim(), sensivel: sensivel || _sensivel(texto)),
  ].take(5).toList();
}

bool _sensivel(String texto) => _assuntos.hasMatch(simplificar(texto));

final _assuntos = RegExp(
  r'\b(lgbt\w*|gay\w*|lesbic\w*|bissex\w*|trans\w*|queer|drag|sexual\w*|'
  r'swing|relig\w*|igreja\w*|catolic\w*|evangelic\w*|umbanda|candomble|'
  r'judai\w*|judeu|judia|islam\w*|muculman\w*|espirita\w*|doen\w*|diabet\w*|'
  r'celiac\w*|alergi\w*|gravid\w*|deprim\w*|depress\w*|ansiedade|autis\w*|'
  r'deficien\w*|cadeir\w*|remedio\w*|partido|politic\w*|esquerda|direita|'
  r'indigena\w*|quilombol\w*|'
  // Em inglês, a língua principal
  r'lesbian\w*|bisexual\w*|homosexual\w*|nonbinary|non-binary|church\w*|'
  r'christian\w*|catholic\w*|muslim\w*|jewish|jew|hindu\w*|buddhis\w*|'
  r'atheis\w*|spiritis\w*|mosque\w*|synagogue\w*|disease\w*|illness\w*|'
  r'coeliac\w*|allerg\w*|pregnan\w*|anxiety|anxious|disab\w*|wheelchair\w*|'
  r'medicat\w*|left-wing|right-wing|democrat\w*|republican\w*|indigenous|'
  r'native american|swinger\w*)\b',
);

/// O modelo às vezes elogia um lugar que não tem o que foi pedido: aqui quem
/// fala é o código.
bool foraDoPedido(Candidato c, Etapa etapa) =>
    !c.combina && etapa.palavras.isNotEmpty;
