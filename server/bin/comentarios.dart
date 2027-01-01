import 'package:server/application/comentar.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/banco_postgres.dart';
import 'package:server/data/comentarios_postgres.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/http/comentarios.dart';

/// Nulo sem banco ou na demonstração: a API diz que não há comentários.
ServicoDeComentarios? criarComentarios(
  Map<String, String> ambiente,
  Relogio relogio,
  Registrar registrar,
) {
  String ler(String nome) => ambiente[nome]?.trim() ?? '';
  final url = ler('DATABASE_URL');
  if (url.isEmpty || ambiente['DEMO'] == 'true') return null;
  final banco = BancoPostgres.abrir(url, registrar);
  if (banco == null) {
    registrar('DATABASE_URL ignorada: use postgres://usuario:senha@host/banco');
    return null;
  }
  final segredo = ler('SEGREDO_DA_MODERACAO');
  if (segredo.isNotEmpty && segredo.length < tamanhoMinimoDoSegredo) {
    registrar(
      'SEGREDO_DA_MODERACAO ignorado: use ao menos '
      '$tamanhoMinimoDoSegredo caracteres',
    );
  }
  final guardados = ComentariosPostgres(banco);
  final aparelhos = IdentidadeDeAparelho(
    hashes: guardados,
    sortear: sortearSegredo,
    agora: relogio.agora,
  );
  return (
    comentar: Comentar(
      armazem: guardados,
      relogio: relogio,
      novoId: sortearSegredo,
    ),
    autores: aparelhos,
    aparelhos: aparelhos,
    segredoDaModeracao: segredo.length < tamanhoMinimoDoSegredo
        ? null
        : segredo,
  );
}

const tamanhoMinimoDoSegredo = 32;
