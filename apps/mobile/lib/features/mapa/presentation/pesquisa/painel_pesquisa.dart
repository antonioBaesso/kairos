import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/campo_busca.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';
import '../../application/pesquisa.dart';
import '../../domain/ponto_interesse.dart';
import '../painel/lista_lugares.dart';
import '../widgets/recado_lugares.dart';
import 'cartao_destaque.dart';

/// Barra de pesquisa embaixo do mapa. Sobe com o teclado; os resultados ficam
/// logo acima do campo ou, com a tela deitada e o teclado aberto, ao lado.
class PainelPesquisa extends ConsumerStatefulWidget {
  const PainelPesquisa({
    required this.alturaMaxima,
    this.lista = Axis.vertical,
    super.key,
  });

  /// O que sobra entre o cabeçalho e o teclado.
  final double alturaMaxima;

  /// Onde ficam os resultados: acima do campo ou ao lado dele.
  final Axis lista;

  @override
  ConsumerState<PainelPesquisa> createState() => _PainelPesquisaState();
}

class _PainelPesquisaState extends ConsumerState<PainelPesquisa> {
  /// Em altura menor que esta, com texto a 100%, o destaque não cabe.
  static const _alturaDoDestaque = 640;

  /// Em altura menor que esta, os atalhos dão lugar aos resultados.
  static const _alturaDosAtalhos = 300;

  /// Em altura menor que esta, só cabe o campo.
  static const _alturaSoDosAtalhos = 120;

  final _campo = TextEditingController();
  final _foco = FocusNode();

  /// Mantém o campo, e com ele o teclado, quando a lista muda de lado.
  final _chaveDoCampo = GlobalKey();

  Pesquisa get _pesquisa => ref.read(pesquisaProvider.notifier);

  @override
  void dispose() {
    _campo.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _atalho(String texto) {
    if (texto == _campo.text) return _sair();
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
    final emOutraCidade = ref.watch(
      localAtualProvider.select((l) => l is LocalPronto && l.cidade != null),
    );
    // O do campo pode já ser outro, ainda não buscado
    final buscado = ref.watch(pesquisaProvider)?.texto ?? '';
    final tela = MediaQuery.sizeOf(context).height;
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final escala = MediaQuery.textScalerOf(context).scale(1);
    final aoLado = widget.lista == Axis.horizontal;
    final recortes = MediaQuery.paddingOf(context);
    final livre = widget.alturaMaxima - (teclado > 0 ? 0 : recortes.bottom);
    final campo = CampoBusca(
      key: _chaveDoCampo,
      controle: _campo,
      foco: _foco,
      rotulo: 'Buscar lugares',
      aoDigitar: _pesquisa.digitar,
      aoConfirmar: _pesquisa.buscar,
    );
    return ListenableBuilder(
      listenable: Listenable.merge([_foco, _campo]),
      builder: (context, _) {
        final buscando = _foco.hasFocus || _campo.text.isNotEmpty;
        final atalhos = _Atalhos(_atalho, escolhido: _campo.text);
        final resultados = encontrados == null
            ? null
            : _Resultados(encontrados, busca: buscado, aoLimpar: _sair);
        return PopScope(
          canPop: !buscando,
          onPopInvokedWithResult: (saiu, _) {
            if (!saiu) _sair();
          },
          // Tocar no painel não é tocar fora do campo: o teclado continua
          child: TextFieldTapRegion(
            child: Material(
              color: cores.painel,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(Cantos.painel),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: widget.alturaMaxima),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    Espacos.md + recortes.left,
                    aoLado ? Espacos.xs : Espacos.sm,
                    Espacos.md + recortes.right,
                    aoLado
                        ? Espacos.xs
                        : Espacos.sm + (teclado > 0 ? 0 : recortes.bottom),
                  ),
                  child: MediaQuery.removePadding(
                    context: context,
                    removeLeft: true,
                    removeRight: true,
                    child: aoLado
                        ? Row(
                            children: [
                              Expanded(flex: 2, child: campo),
                              const SizedBox(width: Espacos.md),
                              Expanded(
                                flex: 3,
                                child:
                                    resultados ??
                                    (_campo.text.isEmpty
                                        ? atalhos
                                        : const SingleChildScrollView(
                                            child: RecadoLugares(),
                                          )),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!buscando && emOutraCidade)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(
                                        alvoDeToque,
                                        alvoDeToque,
                                      ),
                                    ),
                                    icon: Icone(Icones.voltar, cor: cores.acao),
                                    label: const Text('Voltar para onde estou'),
                                    onPressed: ref
                                        .read(localAtualProvider.notifier)
                                        .irParaOndeEstou,
                                  ),
                                ),
                              if (resultados != null)
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: (tela - teclado) * 0.4,
                                    ),
                                    child: resultados,
                                  ),
                                )
                              else if (!buscando &&
                                  tela / escala >= _alturaDoDestaque)
                                const CartaoDestaque(),
                              if (buscando &&
                                  livre / escala >=
                                      (resultados == null
                                          ? _alturaSoDosAtalhos
                                          : _alturaDosAtalhos))
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: Espacos.xs,
                                  ),
                                  child: atalhos,
                                )
                              else if (resultados != null)
                                const SizedBox(height: Espacos.xs),
                              campo,
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Atalhos extends StatelessWidget {
  const _Atalhos(this.aoEscolher, {required this.escolhido});

  final ValueChanged<String> aoEscolher;
  final String escolhido;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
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
            child: _Atalho(
              icone: icone,
              texto: texto,
              ativo: texto == escolhido,
              aoTocar: () => aoEscolher(texto),
            ),
          ),
      ],
    ),
  );
}

class _Atalho extends StatelessWidget {
  const _Atalho({
    required this.icone,
    required this.texto,
    required this.ativo,
    required this.aoTocar,
  });

  final Icones icone;
  final String texto;
  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final frente = ativo ? cores.sobreAcao : cores.acao;
    return MergeSemantics(
      child: Semantics(
        selected: ativo,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            backgroundColor: ativo ? cores.acao : cores.painelCartao,
            foregroundColor: frente,
            minimumSize: const Size(alvoDeToque, alvoDeToque),
            padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
            shape: const StadiumBorder(),
          ),
          icon: ativo
              ? Icon(Icons.check, color: frente, size: Tamanhos.iconePequeno)
              : Icone(icone, cor: frente, tamanho: Tamanhos.iconePequeno),
          label: Text(texto),
          onPressed: aoTocar,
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
      padding: EdgeInsets.zero,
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
