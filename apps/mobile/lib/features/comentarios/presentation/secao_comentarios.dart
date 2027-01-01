import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/comentarios_do_lugar.dart';
import '../domain/comentario.dart';
import 'escrever_comentario.dart';
import 'item_comentario.dart';

/// Ligado em `app/`.
final filtroDosComentariosProvider = Provider<FiltroLugares>(
  (ref) => const FiltroLugares(),
);

/// Os comentários do lugar, no painel dele. Um lugar adulto escondido não os
/// mostra nem consulta.
class SecaoComentarios extends ConsumerWidget {
  const SecaoComentarios(this.lugar, {required this.ficticio, super.key});

  final PontoInteresse lugar;
  final bool ficticio;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(filtroDosComentariosProvider).permite(lugar)
      ? _Comentarios((id: lugar.id, ficticio: ficticio))
      : const SizedBox.shrink();
}

class _Comentarios extends ConsumerWidget {
  const _Comentarios(this.lugar);

  final LugarComentado lugar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final estado = ref.watch(comentariosDoLugarProvider(lugar));
    final controle = ref.read(comentariosDoLugarProvider(lugar).notifier);
    final pagina = estado.pagina;
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Espacos.sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              pagina == null
                  ? tr('Comments', 'Comentários')
                  : tr(
                      'Comments (${pagina.total})',
                      'Comentários (${pagina.total})',
                    ),
              style: textos.titleMedium,
            ),
          ),
          if (lugar.ficticio) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: SeloDemonstracao(dadosFicticios: true),
            ),
            Text(
              tr(
                'Comments here stay only on this device.',
                'Os comentários daqui ficam só neste aparelho.',
              ),
              style: _secundario(context),
            ),
          ],
          if (estado.falha case final falha?) ...[
            _Recado(falha.mensagem),
            if (pagina != null)
              Text(
                tr(
                  'Showing what was saved on ${_quando(pagina.lidaEm)}.',
                  'Mostrando o que foi guardado em ${_quando(pagina.lidaEm)}.',
                ),
                style: _secundario(context),
              ),
            _Botao(
              tr('Try again', 'Tentar de novo'),
              estado.carregando ? null : controle.carregar,
            ),
          ],
          if (pagina == null && estado.carregando)
            Text(
              tr('Loading comments…', 'Carregando comentários…'),
              style: _secundario(context),
            ),
          if (pagina != null) ...[
            if (pagina.meus.isEmpty)
              _Botao(
                tr('Write a comment', 'Escrever um comentário'),
                () => escreverComentario(context, lugar),
              )
            else
              for (final c in pagina.meus)
                ItemComentario(c, lugar: lugar, key: ValueKey(c.id)),
            if (pagina.total == 0 && pagina.meus.isEmpty)
              Text(
                tr(
                  'No comments yet. Yours can be the first.',
                  'Ainda não há comentários. O seu pode ser o primeiro.',
                ),
                style: _secundario(context),
              ),
            for (final c in pagina.comentarios)
              if (!c.meu)
                ItemComentario(
                  c,
                  lugar: lugar,
                  denunciado: estado.denunciados.contains(c.id),
                  key: ValueKey(c.id),
                ),
            if (estado.falhaNoResto case final falha?) _Recado(falha.mensagem),
            if (pagina.proximo != null)
              _Botao(
                estado.carregandoMais
                    ? tr('Loading…', 'Carregando…')
                    : tr('Show more comments', 'Mostrar mais comentários'),
                estado.carregandoMais ? null : controle.carregarMais,
              )
            else if (estado.varias)
              Text(
                tr(
                  "You've seen all the comments.",
                  'Você viu todos os comentários.',
                ),
                style: _secundario(context),
              ),
          ],
        ],
      ),
    );
  }

  static TextStyle? _secundario(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: CoresApp.of(context).textoSecundario);

  static String _quando(DateTime instante) {
    final dia = diaEscrito(diaDe(instante.toLocal()));
    final hora = horaEscrita(instante);
    return tr('$dia at $hora', '$dia às $hora');
  }
}

class _Recado extends StatelessWidget {
  const _Recado(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Text(texto, style: Theme.of(context).textTheme.bodyMedium),
  );
}

class _Botao extends StatelessWidget {
  const _Botao(this.texto, this.aoTocar);

  final String texto;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: aoTocar,
    child: Text(texto, textAlign: TextAlign.center),
  );
}
