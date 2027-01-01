import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../application/comentarios_do_lugar.dart';
import '../domain/comentario.dart';
import 'denunciar_comentario.dart';
import 'escrever_comentario.dart';

class ItemComentario extends ConsumerStatefulWidget {
  const ItemComentario(
    this.comentario, {
    required this.lugar,
    this.denunciado = false,
    super.key,
  });

  final Comentario comentario;
  final LugarComentado lugar;
  final bool denunciado;

  @override
  ConsumerState<ItemComentario> createState() => _ItemComentarioState();
}

class _ItemComentarioState extends ConsumerState<ItemComentario> {
  Falha? _falha;
  bool _apagando = false;

  Comentario get _c => widget.comentario;

  Future<void> _apagar() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete your comment?', 'Apagar o seu comentário?')),
        content: Text(
          tr(
            'It will be gone for everyone, and it cannot be undone.',
            'Ele some para todo mundo, e não dá para desfazer.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete', 'Apagar')),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    setState(() {
      _apagando = true;
      _falha = null;
    });
    final falha = await ref
        .read(comentariosDoLugarProvider(widget.lugar).notifier)
        .apagar(_c);
    if (!mounted) return;
    setState(() {
      _apagando = false;
      _falha = falha;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    final dia = diaEscrito(diaDe(_c.criadoEm.toLocal()));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cores.painelItem,
        borderRadius: BorderRadius.circular(Cantos.campo),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Espacos.sm,
          Espacos.sm,
          Espacos.sm,
          Espacos.xxs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _c.meu
                        ? tr('${_c.apelido} (you)', '${_c.apelido} (você)')
                        : _c.apelido,
                    style: textos.titleMedium,
                  ),
                  Text(
                    _c.editadoEm == null
                        ? dia
                        : tr('$dia, edited', '$dia, editado'),
                    style: secundario,
                  ),
                  const SizedBox(height: Espacos.xs),
                  Text(_c.texto, style: textos.bodyMedium),
                ],
              ),
            ),
            if (_c.oculto)
              Padding(
                padding: const EdgeInsets.only(top: Espacos.xs),
                child: Text(
                  tr(
                    'Hidden after reports. Only you can see it.',
                    'Ocultado depois de denúncias. Só você o vê.',
                  ),
                  style: secundario,
                ),
              ),
            if (_falha case final falha?)
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(falha.mensagem, style: textos.bodyMedium),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (_c.meu) ...[
                  TextButton(
                    onPressed: _apagando
                        ? null
                        : () => escreverComentario(
                            context,
                            widget.lugar,
                            comentario: _c,
                          ),
                    child: Text(tr('Edit', 'Editar')),
                  ),
                  TextButton(
                    onPressed: _apagando ? null : _apagar,
                    child: Text(tr('Delete', 'Apagar')),
                  ),
                ] else if (widget.denunciado)
                  Padding(
                    padding: const EdgeInsets.all(Espacos.sm),
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(
                        tr('Reported. Thank you.', 'Denunciado. Obrigado.'),
                        style: secundario,
                      ),
                    ),
                  )
                else
                  TextButton(
                    onPressed: () =>
                        denunciarComentario(context, widget.lugar, _c),
                    child: Text(
                      tr('Report', 'Denunciar'),
                      semanticsLabel: tr(
                        'Report the comment by ${_c.apelido}',
                        'Denunciar o comentário de ${_c.apelido}',
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
