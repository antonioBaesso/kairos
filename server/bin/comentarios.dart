import 'package:http/http.dart' as http;
import 'package:server/application/comentar.dart';
import 'package:server/application/excluir_conta.dart';
import 'package:server/application/vincular_aparelho.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/autores_de_toda_parte.dart';
import 'package:server/data/banco_postgres.dart';
import 'package:server/data/chaves_do_google.dart';
import 'package:server/data/comentarios_postgres.dart';
import 'package:server/data/contas_do_firebase.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/autor.dart';
import 'package:server/http/comentarios.dart';

/// Nulo sem banco ou na demonstração: a API diz que não há comentários.
ServicoDeComentarios? criarComentarios(
  Map<String, String> ambiente,
  Relogio relogio,
  Registrar registrar,
  http.Client cliente,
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
    autores: AutoresDeTodaParte(
      aparelhos: aparelhos,
      vinculos: guardados,
      contas: criarContas(ambiente, relogio, registrar, cliente),
    ),
    aparelhos: aparelhos,
    vincular: VincularAparelho(
      armazem: guardados,
      aparelhos: aparelhos,
      relogio: relogio,
    ),
    excluir: ExcluirConta(armazem: guardados, relogio: relogio),
    segredoDaModeracao: segredo.length < tamanhoMinimoDoSegredo
        ? null
        : segredo,
  );
}

/// Nulo sem as duas variáveis: quem não usa conta comenta do mesmo jeito.
Autores? criarContas(
  Map<String, String> ambiente,
  Relogio relogio,
  Registrar registrar,
  http.Client cliente,
) {
  final projeto = ambiente['FIREBASE_PROJECT_ID']?.trim() ?? '';
  final segredo = ambiente['SEGREDO_DE_CONTA']?.trim() ?? '';
  if (projeto.isEmpty && segredo.isEmpty) return null;
  if (projeto.isEmpty || segredo.length < tamanhoMinimoDoSegredo) {
    registrar(
      'Contas desligadas: defina FIREBASE_PROJECT_ID e um SEGREDO_DE_CONTA '
      'de ao menos $tamanhoMinimoDoSegredo caracteres',
    );
    return null;
  }
  return ContasDoFirebase(
    projeto: projeto,
    segredo: segredo,
    chaves: ChavesDoGoogle(cliente, relogio, registrar),
    relogio: relogio,
  );
}

const tamanhoMinimoDoSegredo = 32;
