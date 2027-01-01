import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/comentarios/domain/repositorio_comentarios.dart';

import 'falsos.dart';

Comentario comentario(
  String id, {
  String? apelido,
  String? texto,
  bool meu = false,
  bool oculto = false,
  DateTime? editadoEm,
}) => Comentario(
  id: id,
  apelido: apelido ?? 'Pessoa $id',
  texto: texto ?? 'Texto $id',
  criadoEm: noiteDeDomingo,
  editadoEm: editadoEm,
  meu: meu,
  oculto: oculto,
);

/// Faz o que o servidor faz, na memória.
final class ComentariosFalsos implements RepositorioComentarios {
  ComentariosFalsos([List<Comentario> todos = const []]) : todos = [...todos];

  /// De um lugar só, do mais novo ao mais antigo.
  List<Comentario> todos;
  int porPagina = 20;

  /// Presente quando nada funciona.
  MotivoSemComentario? motivo;

  /// O próximo envio chega, mas a resposta se perde.
  bool perderResposta = false;

  /// Segura as respostas até completar.
  Completer<void>? espera;

  /// Escritos sem conta. Nulo depois de levados.
  int? semConta;

  @override
  Future<Result<int>> noAparelho() => _responder(() => Ok(semConta ?? 0));

  @override
  Future<Result<int>> levarParaConta() => _responder(() {
    final quantos = semConta ?? 0;
    semConta = null;
    return Ok(quantos);
  });

  @override
  Future<Result<void>> apagarOsDaConta() => _responder(() {
    todos.removeWhere((c) => c.meu);
    return const Ok(null);
  });

  final leituras = <(String, String?)>[];
  final chaves = <String>[];
  final denuncias = <(String, MotivoDaDenuncia)>[];
  final _porChave = <String, Comentario>{};

  Future<Result<T>> _responder<T>(Result<T> Function() fazer) async {
    final motivo = this.motivo;
    await espera?.future;
    return motivo == null ? fazer() : Erro(FalhaComentarios(motivo));
  }

  @override
  Future<Result<PaginaDeComentarios>> ler(String lugar, {String? depoisDe}) {
    leituras.add((lugar, depoisDe));
    return _responder(() {
      final visiveis = todos.where((c) => !c.oculto).toList();
      final inicio = depoisDe == null
          ? 0
          : visiveis.indexWhere((c) => c.id == depoisDe) + 1;
      final resto = visiveis.skip(inicio).toList();
      final pagina = resto.take(porPagina).toList();
      return Ok(
        PaginaDeComentarios(
          total: visiveis.length,
          comentarios: pagina,
          lidaEm: noiteDeDomingo,
          proximo: resto.length > porPagina ? pagina.last.id : null,
          meus: todos.where((c) => c.meu).toList(),
        ),
      );
    });
  }

  @override
  Future<Result<Comentario>> publicar(
    String lugar,
    TextoPublico publico, {
    required String chave,
  }) {
    chaves.add(chave);
    return _responder(() {
      final repetido = _porChave[chave];
      if (repetido == null && todos.any((c) => c.meu)) {
        return const Erro(FalhaComentarios(MotivoSemComentario.jaComentou));
      }
      final novo =
          repetido ??
          comentario(
            'meu',
            apelido: publico.apelido,
            texto: publico.texto,
            meu: true,
          );
      if (repetido == null) todos.insert(0, _porChave[chave] = novo);
      if (perderResposta) {
        perderResposta = false;
        return const Erro(FalhaComentarios(MotivoSemComentario.semConexao));
      }
      return Ok(novo);
    });
  }

  @override
  Future<Result<Comentario>> editar(String id, TextoPublico publico) =>
      _responder(() {
        final i = todos.indexWhere((c) => c.id == id);
        if (i < 0) {
          return const Erro(FalhaComentarios(MotivoSemComentario.naoExiste));
        }
        return Ok(
          todos[i] = comentario(
            id,
            apelido: publico.apelido,
            texto: publico.texto,
            meu: true,
            oculto: todos[i].oculto,
            editadoEm: noiteDeDomingo,
          ),
        );
      });

  @override
  Future<Result<void>> apagar(String id) => _responder(() {
    todos.removeWhere((c) => c.id == id);
    return const Ok(null);
  });

  @override
  Future<Result<void>> denunciar(String id, MotivoDaDenuncia motivo) =>
      _responder(() {
        denuncias.add((id, motivo));
        return const Ok(null);
      });
}

final class GuardadosFalsos implements ComentariosGuardados {
  GuardadosFalsos({this.nome});

  String? nome;
  bool depois = false;
  final paginas = <String, PaginaDeComentarios>{};

  @override
  Future<String?> apelido() async => nome;

  @override
  Future<void> guardarApelido(String apelido) async => nome = apelido;

  @override
  Future<bool> deixouParaDepois() async => depois;

  @override
  Future<void> deixarParaDepois() async => depois = true;

  @override
  Future<void> esquecer() async {
    nome = null;
    depois = false;
    paginas.clear();
  }

  @override
  Future<PaginaDeComentarios?> ler(String lugar) async => paginas[lugar];

  @override
  Future<void> guardar(String lugar, PaginaDeComentarios pagina) async =>
      paginas[lugar] = pagina;
}
