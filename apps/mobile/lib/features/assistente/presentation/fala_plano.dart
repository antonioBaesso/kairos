import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../application/memoria.dart';
import '../domain/plano.dart';
import 'falas.dart';

/// Resposta da inteligência artificial: roteiro, pergunta com opções ou texto.
class BalaoDoPlano extends ConsumerWidget {
  const BalaoDoPlano(this.plano, {this.aoEscolher, super.key});

  final Plano plano;

  /// Nulo quando já houve outra fala depois desta.
  final ValueChanged<String>? aoEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final item = ref.watch(itemDoLugarProvider);
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    final paradas = plano.paradas;
    final lembrados = [
      for (final a in plano.aprendidos)
        if (!a.sensivel) a.texto,
      if (plano.transporte case final t?) 'prefere ${t.nome.toLowerCase()}',
    ];
    return Balao(
      cor: cores.superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(plano.texto, style: textos.bodyMedium),
          ),
          for (final (i, p) in paradas.indexed) ...[
            const SizedBox(height: Espacos.md),
            // Lido logo antes do lugar, e não junto com as outras paradas
            Semantics(
              container: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${trajetoEscrito(p.trajeto, _fuso(p))}\n',
                      style: secundario,
                    ),
                    TextSpan(
                      text:
                          '${i + 1}. ${_chegada(p, i, ref)} até '
                          '${horaEscrita(p.saida, _fuso(p))}',
                      style: textos.titleMedium,
                    ),
                    TextSpan(text: '\n${p.motivo}', style: secundario),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Espacos.xxs),
            item(p.lugar),
          ],
          if (paradas.isNotEmpty) ...[
            const SizedBox(height: Espacos.md),
            Semantics(
              container: true,
              child: Text(switch (plano.volta) {
                null =>
                  'Volta: não achei como voltar nesse horário com esse '
                      'transporte. Combine um táxi ou carro de aplicativo.',
                final v => 'Volta: ${trajetoEscrito(v, _fuso(paradas.last))}',
              }, style: textos.bodyMedium),
            ),
          ],
          if (aoEscolher case final escolher? when plano.opcoes.isNotEmpty) ...[
            const SizedBox(height: Espacos.sm),
            Wrap(
              spacing: Espacos.xs,
              runSpacing: Espacos.xs,
              children: [
                for (final o in plano.opcoes)
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: cores.superficie,
                      foregroundColor: cores.acao,
                      minimumSize: const Size.square(alvoDeToque),
                    ),
                    onPressed: () => escolher(o),
                    child: Text(o),
                  ),
              ],
            ),
          ],
          for (final a in plano.aprendidos)
            if (a.sensivel) _PedirParaLembrar(a.texto),
          if (lembrados.isNotEmpty) ...[
            const SizedBox(height: Espacos.sm),
            Semantics(
              container: true,
              child: Text(
                'Vou lembrar: ${lembrados.join('; ')}. '
                'Dá para apagar nas Configurações.',
                style: secundario,
              ),
            ),
          ],
          const SizedBox(height: Espacos.sm),
          Semantics(
            container: true,
            child: Text(
              'Feito por inteligência artificial. Confira antes de ir.',
              style: secundario,
            ),
          ),
        ],
      ),
    );
  }

  static int? _fuso(ParadaDoPlano p) => p.lugar.fusoMinutos;

  /// O dia só na primeira parada: "amanhã às 15:00".
  static String _chegada(ParadaDoPlano p, int i, WidgetRef ref) => i == 0
      ? quandoComeca(p.chegada, ref.watch(agoraDaConversaProvider), _fuso(p))
      : horaEscrita(p.chegada, _fuso(p));
}

/// "Saia às 14:11 de transporte público, 49 min · Ônibus 6358-10".
String trajetoEscrito(Trajeto t, int? fuso) {
  final minutos = t.chegada.difference(t.saida).inMinutes;
  final como = switch (t.modo) {
    Transporte.publico => 'de transporte público',
    Transporte.carro => 'de carro',
    Transporte.aPe => 'a pé',
  };
  return [
    'Saia às ${horaEscrita(t.saida, fuso)} $como, '
        '${t.estimado ? 'cerca de ' : ''}$minutos min',
    if (t.linhas.isNotEmpty) t.linhas.join(' → '),
  ].join(' · ');
}

/// Dado sensível só é guardado com o sim da pessoa.
class _PedirParaLembrar extends ConsumerWidget {
  const _PedirParaLembrar(this.gosto);

  final String gosto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guardado = ref.watch(
      memoriaProvider.select((m) => m.gostos.contains(gosto)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Espacos.sm),
      child: Wrap(
        spacing: Espacos.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            container: true,
            liveRegion: guardado,
            child: Text(
              guardado
                  ? 'Guardado só neste aparelho: $gosto.'
                  : 'É um dado pessoal: "$gosto". Quer que eu lembre? '
                        'Fica só neste aparelho e vai para a inteligência '
                        'artificial quando você pedir um roteiro.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (!guardado)
            TextButton(
              onPressed: () =>
                  ref.read(memoriaProvider.notifier).aprender([gosto]),
              child: const Text('Lembrar'),
            ),
        ],
      ),
    );
  }
}
