import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/comentario.dart';
import '../domain/repositorio_comentarios.dart';
import 'json_comentarios.dart';

/// Comentários de demonstração: nunca saem do aparelho. Um bar traz dois de
/// exemplo; os outros lugares começam vazios.
final class ComentariosDemonstracao implements RepositorioComentarios {
  const ComentariosDemonstracao(this._preferencias, this._relogio);

  final SharedPreferencesAsync _preferencias;
  final Relogio _relogio;

  static const _chave = 'comentarios_demonstracao';

  @override
  Future<Result<PaginaDeComentarios>> ler(
    String lugar, {
    String? depoisDe,
  }) async {
    final meu = (await _meus())[lugar];
    final comentarios = [
      ?meu,
      if (lugar == 'demo-bar-do-patio') ..._exemplos(),
    ];
    return Ok(
      PaginaDeComentarios(
        total: comentarios.length,
        comentarios: comentarios,
        lidaEm: _relogio.agora(),
        meus: [?meu],
      ),
    );
  }

  @override
  Future<Result<Comentario>> publicar(
    String lugar,
    TextoPublico publico, {
    required String chave,
  }) async {
    final meus = await _meus();
    final novo = meus[lugar] ??= Comentario(
      id: 'demo:$lugar',
      apelido: publico.apelido.trim(),
      texto: publico.texto.trim(),
      criadoEm: _relogio.agora(),
      meu: true,
    );
    return _gravar(meus, novo);
  }

  @override
  Future<Result<Comentario>> editar(String id, TextoPublico publico) async {
    final meus = await _meus();
    final lugar = _lugarDe(id);
    final antes = meus[lugar];
    if (antes == null) return _naoExiste();
    final depois = meus[lugar] = Comentario(
      id: id,
      apelido: publico.apelido.trim(),
      texto: publico.texto.trim(),
      criadoEm: antes.criadoEm,
      editadoEm: _relogio.agora(),
      meu: true,
    );
    return _gravar(meus, depois);
  }

  @override
  Future<Result<void>> apagar(String id) async {
    final meus = await _meus()
      ..remove(_lugarDe(id));
    return _gravar(meus, null);
  }

  @override
  Future<Result<void>> denunciar(String id, MotivoDaDenuncia motivo) async =>
      const Ok(null);

  /// Os daqui são de mentira, como a conta.
  @override
  Future<Result<int>> noAparelho() async => const Ok(0);

  @override
  Future<Result<int>> levarParaConta() async => const Ok(0);

  @override
  Future<Result<void>> apagarOsDaConta() async => const Ok(null);

  static String _lugarDe(String id) => id.replaceFirst('demo:', '');

  static Erro<Comentario> _naoExiste() =>
      const Erro(FalhaComentarios(MotivoSemComentario.naoExiste));

  List<Comentario> _exemplos() => [
    Comentario(
      id: 'exemplo-1',
      apelido: 'Lia',
      texto: tr(
        'The courtyard is lovely on warm nights. Get there early for a table.',
        'O pátio é ótimo em noite quente. Chegue cedo para pegar mesa.',
      ),
      criadoEm: _relogio.agora().subtract(const Duration(days: 2)),
    ),
    Comentario(
      id: 'exemplo-2',
      apelido: 'Beto',
      texto: tr(
        'Good live music, and the drinks are fairly priced.',
        'Boa música ao vivo, e os drinques têm preço justo.',
      ),
      criadoEm: _relogio.agora().subtract(const Duration(days: 9)),
    ),
  ];

  Future<Map<String, Comentario>> _meus() async {
    try {
      final texto = await _preferencias.getString(_chave);
      if ((texto == null ? null : jsonDecode(texto))
          case final Map<String, Object?> m) {
        return m.map((lugar, c) => MapEntry(lugar, lerComentario(c)));
      }
    } on PlatformException {
      // Como se não houvesse
    } on FormatException {
      // Idem
    }
    return {};
  }

  Future<Result<T>> _gravar<T>(Map<String, Comentario> meus, T valor) async {
    try {
      await _preferencias.setString(
        _chave,
        jsonEncode(meus.map((l, c) => MapEntry(l, escreverComentario(c)))),
      );
      return Ok(valor);
    } on PlatformException {
      return const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr));
    }
  }
}
