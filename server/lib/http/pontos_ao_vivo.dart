import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../application/acompanhar_pontos.dart';
import '../application/buscar_pontos.dart';
import '../core/idioma.dart';
import '../core/log.dart';
import '../core/result.dart';
import 'consulta_pontos.dart';
import 'intermediarios.dart';
import 'json_pontos.dart';

/// `/v1/pontos/stream`: a lista completa e, depois, só o que mudar, em SSE.
final class PontosAoVivo {
  PontosAoVivo({
    required this.buscarPontos,
    required this.acompanharPontos,
    required this.registrar,
    required this.maximo,
  });

  final BuscarPontos buscarPontos;
  final AcompanharPontos acompanharPontos;
  final Registrar registrar;

  /// Transmissões ao mesmo tempo; cada uma ocupa uma conexão e um relógio.
  final int maximo;
  int _abertas = 0;

  Future<Response> call(Request pedido) async {
    final ConsultaPontos consulta;
    switch (ConsultaPontos.ler(pedido.url.queryParameters)) {
      case Ok(:final valor):
        consulta = valor;
      case Erro(:final falha):
        return respostaFalha(falha);
    }
    if (_abertas >= maximo) {
      return respostaErro(503, 'muitas transmissões abertas');
    }
    final PontosEncontrados iniciais;
    // Quem ainda espera a primeira busca também ocupa uma vaga
    _abertas++;
    try {
      switch (await buscarPontos(consulta.area, consulta.categorias)) {
        case Ok(:final valor):
          iniciais = valor;
        case Erro(:final falha):
          return respostaFalha(falha);
      }
    } finally {
      _abertas--;
    }
    return Response.ok(
      _eventos(consulta, iniciais, idiomaAtual).map(utf8.encode),
      headers: {
        'content-type': 'text/event-stream; charset=utf-8',
        'cache-control': 'no-cache',
      },
      // Sem isto o servidor junta os eventos antes de enviar
      context: {'shelf.io.buffer_output': false},
    );
  }

  Stream<String> _eventos(
    ConsultaPontos consulta,
    PontosEncontrados iniciais,
    Idioma idioma,
  ) async* {
    _abertas++;
    // Os eventos saem fora da `Zone` do pedido, que diz a língua
    String evento(String nome, Object Function() dados) =>
        _evento(nome, comIdioma(idioma, dados));
    try {
      yield evento('completo', () => pontosParaJson(iniciais));
      yield* acompanharPontos(
            consulta.area,
            consulta.categorias,
            desde: iniciais,
          )
          .map(
            (novidade) => switch (novidade) {
              // Comentário: mostra que a conexão está viva e a lista, em dia
              SemMudancas() => ': sem mudanças\n\n',
              final PontosMudaram m => evento(
                'mudanca',
                () => mudancaParaJson(m),
              ),
            },
          )
          .handleError(
            // Só o tipo: a mensagem do defeito pode trazer a coordenada
            (Object e) =>
                registrar('transmissão interrompida ${e.runtimeType}'),
          );
    } finally {
      _abertas--;
    }
  }

  static String _evento(String nome, Object dados) =>
      'event: $nome\ndata: ${jsonEncode(dados)}\n\n';
}
