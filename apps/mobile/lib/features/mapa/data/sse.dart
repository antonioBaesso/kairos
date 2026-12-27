import 'dart:async';
import 'dart:convert';

/// Um evento SSE ou, com [nome] nulo, um comentário.
typedef EventoSse = ({String? nome, String dados});

/// Separa os eventos de uma resposta `text/event-stream`.
Stream<EventoSse> lerSse(Stream<List<int>> bytes) {
  var nome = 'message';
  final dados = <String>[];
  return const LineSplitter()
      .bind(utf8.decoder.bind(bytes))
      .transform(
        StreamTransformer.fromHandlers(
          handleData: (linha, saida) {
            if (linha.isEmpty) {
              if (dados.isNotEmpty) {
                saida.add((nome: nome, dados: dados.join('\n')));
              }
              nome = 'message';
              dados.clear();
              return;
            }
            final corte = linha.indexOf(':');
            if (corte == 0) {
              saida.add((nome: null, dados: linha.substring(1).trim()));
              return;
            }
            final campo = corte < 0 ? linha : linha.substring(0, corte);
            var valor = corte < 0 ? '' : linha.substring(corte + 1);
            if (valor.startsWith(' ')) valor = valor.substring(1);
            if (campo == 'event') nome = valor;
            if (campo == 'data') dados.add(valor);
          },
        ),
      );
}
