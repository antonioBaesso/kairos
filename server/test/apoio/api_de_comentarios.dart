import 'dart:convert';

import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/comentar.dart';
import 'package:server/application/excluir_conta.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/application/vincular_aparelho.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/autores_de_toda_parte.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/autor.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'comentarios_na_memoria.dart';
import 'relogio_parado.dart';

const segredoDeTeste = 'segredo-da-moderacao-com-32-letras';
const bar = '/v1/lugares/osm/n123/comentarios';

/// A API inteira, na memória, com o que cada teste precisa mexer.
final class ApiDeComentarios {
  ApiDeComentarios() {
    api = criar(moderacao: segredoDeTeste);
  }

  final banco = ComentariosNaMemoria();
  final relogio = RelogioParado();
  final log = <String>[];
  late Handler api;
  int _chaves = 0;

  Handler criar({Autores? contas, bool ligado = true, String? moderacao}) {
    final buscar = BuscarPontos(
      fonte: FonteDemonstracao(relogio),
      relogio: relogio,
    );
    final aparelhos = IdentidadeDeAparelho(
      hashes: banco,
      sortear: sortearSegredo,
      agora: relogio.agora,
    );
    return criarApi(
      buscarPontos: buscar,
      acompanharPontos: AcompanharPontos(buscar),
      perguntar: Perguntar(buscarPontos: buscar, assistente: null),
      relogio: relogio,
      registrar: log.add,
      pedidosPorMinuto: 1000,
      cabecalhoIp: 'x-ip',
      comentarios: !ligado
          ? null
          : (
              comentar: Comentar(
                armazem: banco,
                relogio: relogio,
                novoId: sortearSegredo,
              ),
              autores: AutoresDeTodaParte(
                aparelhos: aparelhos,
                vinculos: banco,
                contas: contas,
              ),
              aparelhos: aparelhos,
              vincular: VincularAparelho(
                armazem: banco,
                aparelhos: aparelhos,
                relogio: relogio,
              ),
              excluir: ExcluirConta(armazem: banco, relogio: relogio),
              segredoDaModeracao: moderacao,
            ),
    );
  }

  Future<(int, dynamic, Response)> pedir(
    String metodo,
    String caminho, {
    String? quem,
    String? aparelho,
    Object? corpo,
    String? chave,
    String ip = '10.0.0.1',
  }) async {
    final r = await api(
      Request(
        metodo,
        Uri.parse('http://localhost$caminho'),
        headers: {
          'x-ip': ip,
          if (quem != null) 'authorization': 'Bearer $quem',
          'x-aparelho': ?aparelho,
          'idempotency-key': ?chave,
        },
        body: corpo == null ? null : jsonEncode(corpo),
      ),
    );
    final texto = await r.readAsString();
    return (r.statusCode, texto.isEmpty ? null : jsonDecode(texto), r);
  }

  Future<String> pessoa() async {
    final (status, json, _) = await pedir('POST', '/v1/aparelhos');
    expect(status, 201);
    return (json as Map)['credencial'] as String;
  }

  Future<(int, dynamic, Response)> publicar(
    String? quem, {
    String texto = 'Bom lugar',
    String? chave,
    String onde = bar,
  }) => pedir(
    'POST',
    onde,
    quem: quem,
    chave: chave ?? 'chave-de-envio-${_chaves++}',
    corpo: {'apelido': 'Ana', 'texto': texto},
  );
}
