import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/campo_busca.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/pesquisa.dart';
import '../../domain/ponto_interesse.dart';
import '../painel/lista_lugares.dart';
import 'cartao_destaque.dart';

/// Barra de pesquisa embaixo do mapa. Sobe com o teclado; os resultados ficam
/// logo acima do campo.
class PainelPesquisa extends ConsumerStatefulWidget {
  const PainelPesquisa({super.key});

  @override
  ConsumerState<PainelPesquisa> createState() => _PainelPesquisaState();
}

class _PainelPesquisaState extends ConsumerState<PainelPesquisa> {
  /// Em altura menor que esta, com texto a 100%, o destaque não cabe.
  static const _alturaDoDestaque = 640;

  final _campo = TextEditingController();
  final _foco = FocusNode();

  Pesquisa get _pesquisa => ref.read(pesquisaProvider.notifier);

  @override
  void dispose() {
    _campo.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _atalho(String texto) {
    _campo.text = texto;
    _foco.unfocus();
    _pesquisa.buscar(texto);
  }

  void _sair() {
    _campo.clear();
    _foco.unfocus();
    _pesquisa.limpar();
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final encontrados = ref.watch(encontradosProvider);
    // O do campo pode já ser outro, ainda não buscado
    final buscado = ref.watch(pesquisaProvider)?.texto ?? '';
    final tela = MediaQuery.sizeOf(context).height;
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final escala = MediaQuery.textScalerOf(context).scale(1);
    return ListenableBuilder(
      listenable: Listenable.merge([_foco, _campo]),
      builder: (context, _) {
        final buscando = _foco.hasFocus || _campo.text.isNotEmpty;
        return PopScope(
          canPop: !buscando,
          onPopInvokedWithResult: (saiu, _) {
            if (!saiu) _sair();
          },
          child: Material(
            color: cores.painel,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Cantos.painel),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Espacos.md,
                Espacos.sm,
                Espacos.md,
                Espacos.sm +
                    (teclado > 0 ? 0 : MediaQuery.paddingOf(context).bottom),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (encontrados != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: (tela - teclado) * 0.4,
                      ),
                      child: _Resultados(
                        encontrados,
                        busca: buscado,
                        aoLimpar: _sair,
                      ),
                    )
                  else if (buscando)
                    _Atalhos(_atalho)
                  else if (tela / escala >= _alturaDoDestaque)
                    const CartaoDestaque(),
                  CampoBusca(
                    controle: _campo,
                    foco: _foco,
                    rotulo: 'Buscar lugares',
                    aoDigitar: _pesquisa.digitar,
                    aoConfirmar: _pesquisa.buscar,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Atalhos extends StatelessWidget {
  const _Atalhos(this.aoEscolher);

  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.xs),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (icone, texto) in const [
              (Icones.relogio, 'Aberto agora'),
              (Icones.cinema, 'Cinema'),
              (Icones.bar, 'Bares'),
              (Icones.comida, 'Restaurantes'),
              (Icones.musica, 'Baladas'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: Espacos.xs),
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: cores.painelCartao,
                    foregroundColor: cores.acao,
                    minimumSize: const Size(alvoDeToque, alvoDeToque),
                    shape: const StadiumBorder(),
                  ),
                  icon: Icone(
                    icone,
                    cor: cores.acao,
                    tamanho: Tamanhos.iconePequeno,
                  ),
                  label: Text(texto),
                  onPressed: () => aoEscolher(texto),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Resultados extends StatelessWidget {
  const _Resultados(
    this.lugares, {
    required this.busca,
    required this.aoLimpar,
  });

  final List<PontoInteresse> lugares;
  final String busca;
  final VoidCallback aoLimpar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final titulo = switch (lugares.length) {
      0 => 'Nenhum lugar encontrado com "$busca".',
      1 => '1 resultado',
      final n => '$n resultados',
    };
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: Espacos.xs),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Espacos.xs),
          child: Semantics(
            container: true,
            liveRegion: true,
            header: lugares.isNotEmpty,
            child: Text(
              titulo,
              style: lugares.isEmpty ? textos.bodyMedium : textos.titleLarge,
            ),
          ),
        ),
        if (lugares.isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: aoLimpar,
              child: const Text('Ver todos os lugares'),
            ),
          ),
        for (final l in lugares) ItemLugar(l, key: ValueKey(l.id)),
      ],
    );
  }
}
