import 'dart:async';
import 'dart:math';

import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/comentario.dart';
import '../domain/repositorio_comentarios.dart';

/// Com verdadeiro, o de demonstração, que não sai do aparelho.
final repositorioComentariosProvider =
    Provider.family<RepositorioComentarios, bool>(
      (ref, ficticio) => throw StateError(
        'repositorioComentariosProvider precisa ser injetado',
      ),
    );

final comentariosGuardadosProvider = Provider<ComentariosGuardados>(
  (ref) =>
      throw StateError('comentariosGuardadosProvider precisa ser injetado'),
);

/// Se quem entrou numa conta ainda não confirmou o e-mail. Ligado em `app/`.
final faltaConfirmarEmailProvider = Provider<FutureOr<bool> Function()>(
  (ref) =>
      () => false,
);

/// Identifica um envio, para a repetição não duplicar.
final novaChaveProvider = Provider<String Function()>((ref) {
  final acaso = Random.secure();
  return () =>
      [for (var i = 0; i < 32; i++) acaso.nextInt(16).toRadixString(16)].join();
});

/// O que a pessoa escreveu e ainda não publicou, por lugar. Dura enquanto o app
/// está aberto.
final rascunhosProvider = Provider<Map<LugarComentado, String>>((ref) => {});

final comentariosDoLugarProvider = NotifierProvider.autoDispose
    .family<ComentariosDoLugar, EstadoComentarios, LugarComentado>(
      ComentariosDoLugar.new,
    );

final class EstadoComentarios {
  const EstadoComentarios({
    this.pagina,
    this.carregando = false,
    this.carregandoMais = false,
    this.falha,
    this.falhaNoResto,
    this.denunciados = const {},
    this.varias = false,
  });

  /// Nula enquanto nada foi lido.
  final PaginaDeComentarios? pagina;
  final bool carregando;
  final bool carregandoMais;

  /// Com [pagina], ela é a guardada no aparelho.
  final Falha? falha;
  final Falha? falhaNoResto;

  /// Por esta pessoa, desde que o painel abriu.
  final Set<String> denunciados;

  /// Já passou da primeira parte: o fim merece um aviso.
  final bool varias;

  EstadoComentarios com({
    PaginaDeComentarios? pagina,
    bool? carregando,
    bool? carregandoMais,
    Falha? Function()? falha,
    Falha? Function()? falhaNoResto,
    Set<String>? denunciados,
    bool? varias,
  }) => EstadoComentarios(
    pagina: pagina ?? this.pagina,
    carregando: carregando ?? this.carregando,
    carregandoMais: carregandoMais ?? this.carregandoMais,
    falha: falha == null ? this.falha : falha(),
    falhaNoResto: falhaNoResto == null ? this.falhaNoResto : falhaNoResto(),
    denunciados: denunciados ?? this.denunciados,
    varias: varias ?? this.varias,
  );
}

final class ComentariosDoLugar extends Notifier<EstadoComentarios> {
  ComentariosDoLugar(this.lugar);

  final LugarComentado lugar;

  /// Muda quando a lista muda, para uma leitura antiga não desfazer a mudança.
  int _vez = 0;
  ({TextoPublico publico, String chave})? _envio;

  RepositorioComentarios get _repositorio =>
      ref.read(repositorioComentariosProvider(lugar.ficticio));

  @override
  EstadoComentarios build() {
    Future.microtask(carregar);
    return const EstadoComentarios(carregando: true);
  }

  Future<void> carregar() async {
    if (!ref.mounted) return;
    final vez = ++_vez;
    state = state.com(
      carregando: true,
      carregandoMais: false,
      falhaNoResto: () => null,
    );
    final lido = await _repositorio.ler(lugar.id);
    if (!_vale(vez)) return;
    switch (lido) {
      case Ok(valor: final pagina):
        state = EstadoComentarios(
          pagina: pagina,
          denunciados: state.denunciados,
        );
        _esquecerRascunhoPublicado();
        await _guardar();
      case Erro(:final falha):
        final pagina =
            state.pagina ??
            (lugar.ficticio
                ? null
                : await ref.read(comentariosGuardadosProvider).ler(lugar.id));
        if (!_vale(vez)) return;
        state = state.com(
          pagina: pagina,
          carregando: false,
          falha: () => falha,
        );
    }
  }

  Future<void> carregarMais() async {
    final antes = state.pagina;
    if (antes?.proximo == null || state.carregando || state.carregandoMais) {
      return;
    }
    final vez = ++_vez;
    state = state.com(carregandoMais: true, falhaNoResto: () => null);
    final lido = await _repositorio.ler(lugar.id, depoisDe: antes!.proximo);
    if (!_vale(vez)) return;
    switch (lido) {
      case Ok(valor: final resto):
        final ids = {for (final c in antes.comentarios) c.id};
        state = state.com(
          carregandoMais: false,
          varias: true,
          pagina: PaginaDeComentarios(
            total: resto.total,
            comentarios: [
              ...antes.comentarios,
              ...resto.comentarios.where((c) => !ids.contains(c.id)),
            ],
            lidaEm: resto.lidaEm,
            proximo: resto.proximo,
            meus: resto.meus,
          ),
        );
      case Erro(:final falha):
        state = state.com(carregandoMais: false, falhaNoResto: () => falha);
    }
  }

  /// Nulo se deu certo. Repetir o mesmo texto não publica duas vezes.
  Future<Falha?> publicar(TextoPublico publico) =>
      _seConfirmou(() => _publicar(publico));

  Future<Falha?> _publicar(TextoPublico publico) async {
    final anterior = _envio;
    final envio = _envio = anterior != null && anterior.publico == publico
        ? anterior
        : (publico: publico, chave: ref.read(novaChaveProvider)());
    final rascunhos = ref.read(rascunhosProvider);
    final r = await _repositorio.publicar(
      lugar.id,
      publico,
      chave: envio.chave,
    );
    if (r is Ok) rascunhos.remove(lugar);
    if (!ref.mounted) return _falhaDe(r);
    switch (r) {
      case Ok(:final valor):
        _envio = null;
        final tinha = state.pagina?.meus.any((c) => c.id == valor.id) ?? false;
        await _trocarMeu(valor.id, valor, somar: tinha ? 0 : 1);
        return null;
      case Erro(:final falha):
        if (_motivo(falha) != MotivoSemComentario.jaComentou) return falha;
        await carregar();
        if (!ref.mounted) return falha;
        // Um envio anterior chegou sem a resposta voltar
        final chegou = state.pagina?.meus.any(
          (c) =>
              _mesmo(c.apelido, publico.apelido) &&
              _mesmo(c.texto, publico.texto),
        );
        if (chegou != true) return falha;
        _envio = null;
        return null;
    }
  }

  Future<Falha?> editar(Comentario comentario, TextoPublico publico) =>
      _seConfirmou(() => _editar(comentario, publico));

  Future<Falha?> _editar(Comentario comentario, TextoPublico publico) async {
    final r = await _repositorio.editar(comentario.id, publico);
    if (!ref.mounted) return _falhaDe(r);
    switch (r) {
      case Ok(:final valor):
        await _trocarMeu(valor.id, valor);
        return null;
      case Erro(:final falha):
        if (_motivo(falha) == MotivoSemComentario.naoExiste) await carregar();
        return falha;
    }
  }

  Future<Falha?> apagar(Comentario comentario) =>
      _seConfirmou(() => _apagar(comentario));

  Future<Falha?> _apagar(Comentario comentario) async {
    final r = await _repositorio.apagar(comentario.id);
    if (!ref.mounted) return _falhaDe(r);
    if (r case Erro(:final falha)
        when _motivo(falha) != MotivoSemComentario.naoExiste) {
      return falha;
    }
    _envio = null;
    await _trocarMeu(comentario.id, null, somar: comentario.oculto ? 0 : -1);
    return null;
  }

  Future<Falha?> denunciar(Comentario comentario, MotivoDaDenuncia motivo) =>
      _seConfirmou(() => _denunciar(comentario, motivo));

  Future<Falha?> _denunciar(
    Comentario comentario,
    MotivoDaDenuncia motivo,
  ) async {
    final r = await _repositorio.denunciar(comentario.id, motivo);
    if (!ref.mounted) return _falhaDe(r);
    if (r case Erro(:final falha)) {
      if (_motivo(falha) == MotivoSemComentario.naoExiste) await carregar();
      return falha;
    }
    state = state.com(denunciados: {...state.denunciados, comentario.id});
    return null;
  }

  /// O comentário de demonstração não sai do aparelho: não depende de conta.
  Future<Falha?> _seConfirmou(Future<Falha?> Function() pedir) async {
    // Fechar o painel no meio não pode interromper o envio
    final vivo = ref.keepAlive();
    try {
      if (!lugar.ficticio) {
        final falta = ref.read(faltaConfirmarEmailProvider)();
        if (falta is Future<bool> ? await falta : falta) {
          return const FalhaComentarios(MotivoSemComentario.emailNaoConfirmado);
        }
      }
      return await pedir();
    } finally {
      vivo.close();
    }
  }

  /// Com [agora] nulo, o comentário [id] sai.
  Future<void> _trocarMeu(String id, Comentario? agora, {int somar = 0}) async {
    final antes = state.pagina;
    if (antes == null) return carregar();
    _vez++;
    state = state.com(
      carregando: false,
      carregandoMais: false,
      pagina: PaginaDeComentarios(
        total: max(0, antes.total + somar),
        comentarios: [...antes.comentarios.where((c) => !c.meu)],
        lidaEm: antes.lidaEm,
        proximo: antes.proximo,
        meus: [
          if (!antes.meus.any((c) => c.id == id)) ?agora,
          for (final c in antes.meus)
            if (c.id == id) ?agora else c,
        ],
      ),
    );
    await _guardar();
    // A conexão voltou: o resto ainda é o guardado
    if (ref.mounted && state.falha != null) await carregar();
  }

  /// O envio pode ter chegado sem a resposta voltar.
  void _esquecerRascunhoPublicado() {
    final rascunhos = ref.read(rascunhosProvider);
    final texto = rascunhos[lugar];
    if (texto != null &&
        (state.pagina?.meus.any((c) => _mesmo(c.texto, texto)) ?? false)) {
      rascunhos.remove(lugar);
    }
  }

  /// O servidor arruma espaços e quebras de linha.
  static bool _mesmo(String a, String b) => _semEspacos(a) == _semEspacos(b);

  static String _semEspacos(String t) => t.replaceAll(RegExp(r'\s+'), '');

  Future<void> _guardar() async {
    if (state.pagina case final pagina? when !lugar.ficticio) {
      await ref.read(comentariosGuardadosProvider).guardar(lugar.id, pagina);
    }
  }

  bool _vale(int vez) => ref.mounted && vez == _vez;

  static Falha? _falhaDe(Result<Object?> r) => switch (r) {
    Ok() => null,
    Erro(:final falha) => falha,
  };

  static MotivoSemComentario? _motivo(Falha f) =>
      f is FalhaComentarios ? f.motivo : null;
}
