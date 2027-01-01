import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/comentarios_do_lugar.dart';
import '../domain/comentario.dart';

Future<void> denunciarComentario(
  BuildContext context,
  LugarComentado lugar,
  Comentario comentario,
) => abrirFolha(
  context,
  nome: tr('Report comment', 'Denunciar comentário'),
  mostrarNome: true,
  child: _Denunciar(lugar, comentario),
);

class _Denunciar extends ConsumerStatefulWidget {
  const _Denunciar(this.lugar, this.comentario);

  final LugarComentado lugar;
  final Comentario comentario;

  @override
  ConsumerState<_Denunciar> createState() => _DenunciarState();
}

class _DenunciarState extends ConsumerState<_Denunciar> {
  Falha? _falha;
  bool _enviando = false;

  Future<void> _enviar(MotivoDaDenuncia motivo) async {
    setState(() {
      _enviando = true;
      _falha = null;
    });
    final falha = await ref
        .read(comentariosDoLugarProvider(widget.lugar).notifier)
        .denunciar(widget.comentario, motivo);
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _falha = falha;
    });
    if (falha == null && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context);
    }
  }

  static String _nome(MotivoDaDenuncia m) => switch (m) {
    MotivoDaDenuncia.ofensivo => tr('Offensive or hateful', 'Ofensa ou ódio'),
    MotivoDaDenuncia.spam => tr('Spam or advertising', 'Spam ou propaganda'),
    MotivoDaDenuncia.falso => tr('False information', 'Informação falsa'),
    MotivoDaDenuncia.privacidade => tr(
      "Exposes someone's personal details",
      'Expõe dados pessoais de alguém',
    ),
    MotivoDaDenuncia.outro => tr('Something else', 'Outro motivo'),
  };

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      RecadoErro(_falha?.mensagem),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Espacos.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Espacos.xs,
            children: [
              Text(
                tr(
                  "What's wrong with it? The person who wrote it won't know it was you.",
                  'O que há de errado? Quem escreveu não fica sabendo que foi '
                      'você.',
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              for (final m in MotivoDaDenuncia.values)
                OutlinedButton(
                  onPressed: _enviando ? null : () => _enviar(m),
                  child: Text(_nome(m), textAlign: TextAlign.center),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}
