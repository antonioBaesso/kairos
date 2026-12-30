import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/mapa/domain/agenda.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

import 'assistente.dart';
import 'perfil.dart';

/// Longe disto, o lugar é da lista de outra cidade, que ainda não saiu.
const _alcance = 30000.0;

/// Fechado por mais que isto, não vale sugerir agora.
const _esperaMaxima = Duration(hours: 12);

/// O lugar que mais combina com a pessoa agora. Nulo quando nenhum combina: é
/// melhor dizer isso do que sugerir algo fora do perfil dela.
///
/// Os [recentes], do mais antigo ao mais novo, só voltam se não houver outro.
Sugestao? sugerirPeloPerfil(Contexto c, {List<String> recentes = const []}) {
  Sugestao? melhor;
  double? maior;
  for (final l in c.lugares) {
    final avaliado = _avaliar(l, c);
    if (avaliado == null) continue;
    final (nota, sugestao) = avaliado;
    // O sugerido há mais tempo volta primeiro
    final vez = recentes.lastIndexOf(l.id);
    final total = nota - (vez < 0 ? 0 : 100 * (vez + 1));
    if (maior == null || total > maior) (maior, melhor) = (total, sugestao);
  }
  return melhor;
}

/// A sugestão de [lugar] como está agora. Nula quando ele já não serve.
Sugestao? reavaliar(PontoInteresse lugar, Contexto c) => _avaliar(lugar, c)?.$2;

(double, Sugestao)? _avaliar(PontoInteresse l, Contexto c) {
  final metros = c.centro.distanciaAte(l.local);
  final afinidade = c.perfil.com(l);
  if (afinidade == null ||
      afinidade.nota < Perfil.minimo ||
      metros > _alcance) {
    return null;
  }
  final double momento;
  String? quando;
  switch ((OQueFazer.em(l, c.agora), l.horario?.situacaoEm(c.agora))) {
    // O painel do lugar conta o resto: aqui só cabe a hora
    case (Acontecendo(), _):
      momento = 2;
      quando = tr('on now', 'acontece agora');
    case (EmBreve(:final programacao), _)
        when programacao.inicio.difference(c.agora) <= _esperaMaxima:
      momento = 1.5;
      quando = quandoComeca(programacao.inicio, c.agora, l.fusoMinutos);
    case (_, Aberto()):
      momento = 1;
      quando = tr('open now', 'aberto agora');
    case (_, Fechado(:final abreEm?))
        when abreEm.difference(c.agora) <= _esperaMaxima:
      momento = 0;
      final abre = quandoComeca(abreEm, c.agora, l.fusoMinutos);
      // Em inglês, "today at" levaria a barra a três linhas
      quando = tr('opens ${abre.replaceFirst('today at ', '')}', 'abre $abre');
    case (_, Fechado()):
      return null;
    case (_, null):
      momento = 0.3;
  }
  return (
    afinidade.nota + momento + l.fama * pesoDaFama - metros / 5000,
    Sugestao(l, [?afinidade.motivo, ?quando].join(' · ')),
  );
}
