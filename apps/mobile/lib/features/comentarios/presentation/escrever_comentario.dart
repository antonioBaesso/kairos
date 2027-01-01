import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/comentarios_do_lugar.dart';
import '../domain/comentario.dart';

/// Para quem ainda não confirmou o e-mail da conta. Ligado em `app/`.
final ajudaDoEmailProvider = Provider<Widget>((ref) => const SizedBox.shrink());

/// Com [comentario], edita-o.
Future<void> escreverComentario(
  BuildContext context,
  LugarComentado lugar, {
  Comentario? comentario,
}) => abrirFolha(
  context,
  nome: comentario == null
      ? tr('Write a comment', 'Escrever um comentário')
      : tr('Edit comment', 'Editar comentário'),
  mostrarNome: true,
  child: _Escrever(lugar, comentario),
);

class _Escrever extends ConsumerStatefulWidget {
  const _Escrever(this.lugar, this.antes);

  final LugarComentado lugar;
  final Comentario? antes;

  @override
  ConsumerState<_Escrever> createState() => _EscreverState();
}

class _EscreverState extends ConsumerState<_Escrever> {
  late final _texto = TextEditingController(
    text:
        widget.antes?.texto ?? ref.read(rascunhosProvider)[widget.lugar] ?? '',
  );
  late final _apelido = TextEditingController(text: widget.antes?.apelido);

  /// Já escolheu um apelido e aceitou as regras. Nulo enquanto não se sabe.
  late bool? _conhecido = widget.antes != null ? true : null;
  bool _aceitou = false;
  bool _enviando = false;
  Falha? _falha;

  @override
  void initState() {
    super.initState();
    final rascunhos = ref.read(rascunhosProvider);
    if (widget.antes == null) {
      _texto.addListener(() => rascunhos[widget.lugar] = _texto.text);
      _lerApelido();
    }
  }

  Future<void> _lerApelido() async {
    final apelido = await ref.read(comentariosGuardadosProvider).apelido();
    if (!mounted) return;
    setState(() {
      _conhecido = apelido != null;
      _apelido.text = apelido ?? '';
    });
  }

  @override
  void dispose() {
    _texto.dispose();
    _apelido.dispose();
    super.dispose();
  }

  bool get _pode =>
      !_enviando &&
      ((_conhecido ?? false) || _aceitou) &&
      textoCabe(_texto.text) &&
      apelidoCabe(_apelido.text);

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _falha = null;
    });
    final publico = (apelido: _apelido.text.trim(), texto: _texto.text.trim());
    final controle = ref.read(
      comentariosDoLugarProvider(widget.lugar).notifier,
    );
    final guardados = ref.read(comentariosGuardadosProvider);
    final antes = widget.antes;
    final falha = antes == null
        ? await controle.publicar(publico)
        : await controle.editar(antes, publico);
    if (falha == null && antes == null) {
      await guardados.guardarApelido(publico.apelido);
    }
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _falha = falha;
    });
    if (falha == null && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    InputDecoration campo(String rotulo, {String? ajuda, String? contagem}) =>
        InputDecoration(
          labelText: rotulo,
          helperText: ajuda,
          helperMaxLines: 3,
          counterText: contagem,
          filled: true,
          fillColor: cores.painelItem,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Cantos.campo),
          ),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Espacos.md),
              child: ListenableBuilder(
                listenable: Listenable.merge([_texto, _apelido]),
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Espacos.sm,
                  children: [
                    Text(
                      widget.lugar.ficticio
                          ? tr(
                              'This is a demo: your comment stays only on this device.',
                              'Isto é uma demonstração: o seu comentário fica '
                                  'só neste aparelho.',
                            )
                          : tr(
                              'Your comment and nickname will be public: anyone with the app can read them.',
                              'O seu comentário e o apelido serão públicos: '
                                  'qualquer pessoa com o app pode ler.',
                            ),
                      style: textos.bodyMedium,
                    ),
                    if (!(_conhecido ?? true) || widget.antes != null)
                      TextField(
                        controller: _apelido,
                        readOnly: _enviando,
                        textCapitalization: TextCapitalization.words,
                        decoration: campo(
                          tr('Nickname', 'Apelido'),
                          ajuda: tr(
                            '$minimoDoApelido to $maximoDoApelido characters',
                            'De $minimoDoApelido a $maximoDoApelido caracteres',
                          ),
                        ),
                      )
                    else if (_conhecido ?? false)
                      Text(
                        tr(
                          'Signed as ${_apelido.text}',
                          'Assinado como ${_apelido.text}',
                        ),
                        style: textos.bodyMedium,
                      ),
                    TextField(
                      controller: _texto,
                      readOnly: _enviando,
                      minLines: 3,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: campo(
                        tr('Comment', 'Comentário'),
                        contagem: '${tamanhoDe(_texto.text)}/$maximoDoTexto',
                      ),
                    ),
                    if (!textoCabe(_texto.text) &&
                        tamanhoDe(_texto.text) > maximoDoTexto)
                      Text(
                        tr(
                          'The comment is too long.',
                          'O comentário está longo demais.',
                        ),
                        style: textos.bodyMedium,
                      ),
                    if (!(_conhecido ?? true))
                      CheckboxListTile(
                        value: _aceitou,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr(
                            "I'll be respectful, write only what I know to be true, and leave out links and personal details.",
                            'Vou respeitar as pessoas, escrever só o que sei '
                                'que é verdade e não pôr links nem dados '
                                'pessoais.',
                          ),
                          style: textos.bodyMedium,
                        ),
                        onChanged: (v) => setState(() => _aceitou = v ?? false),
                      ),
                    if (_falha case FalhaComentarios(
                      motivo: MotivoSemComentario.emailNaoConfirmado,
                    ))
                      ref.watch(ajudaDoEmailProvider),
                    FilledButton(
                      onPressed: _pode ? _enviar : null,
                      child: Text(
                        _enviando
                            ? tr('Sending…', 'Enviando…')
                            : widget.antes == null
                            ? tr('Publish', 'Publicar')
                            : tr('Save', 'Salvar'),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(tr('Cancel', 'Cancelar')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          RecadoErro(_falha?.mensagem),
        ],
      ),
    );
  }
}
