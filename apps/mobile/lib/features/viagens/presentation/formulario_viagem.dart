import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minhas_viagens.dart';
import '../domain/viagem.dart';
import 'escolha_destino.dart';
import 'tela_viagens.dart';
import 'textos_viagem.dart';

/// Cria uma viagem ou edita a de [id]. Ao salvar, fecha devolvendo o id.
class TelaFormularioViagem extends StatelessWidget {
  const TelaFormularioViagem({this.id, super.key});

  final String? id;

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: id == null ? 'Nova viagem' : 'Editar viagem',
    child: ComViagens(
      construir: (viagens) {
        final atual = [
          for (final v in viagens)
            if (v.id == id) v,
        ].firstOrNull;
        return id != null && atual == null
            ? const ViagemNaoEncontrada()
            : _Formulario(atual);
      },
    ),
  );
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario(this.atual);

  final Viagem? atual;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  late final _nome = TextEditingController(text: widget.atual?.nome);
  late Cidade? _destino = widget.atual?.destino;
  late Dia? _inicio = widget.atual?.inicio;
  late Dia? _fim = widget.atual?.fim;
  String? _erro;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<Dia?> _escolherDia(String titulo, Dia? atual) async {
    final hoje = ref.read(relogioProvider).agora().toLocal();
    final inicial = atual ?? _inicio;
    final primeiro = DateTime(hoje.year - 1);
    final escolhido = await showDatePicker(
      context: context,
      helpText: titulo,
      initialDate: inicial == null
          ? hoje
          : DateTime(inicial.ano, inicial.mes, inicial.dia),
      firstDate: inicial != null && inicial.ano < primeiro.year
          ? DateTime(inicial.ano)
          : primeiro,
      lastDate: DateTime(hoje.year + 10, 12, 31),
    );
    return escolhido == null
        ? atual
        : (ano: escolhido.year, mes: escolhido.month, dia: escolhido.day);
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    final viagens = ref.read(minhasViagensProvider.notifier);
    final atual = widget.atual;
    final viagem = Viagem.criar(
      id: atual?.id ?? viagens.novoId(),
      nome: _nome.text,
      destino: _destino,
      inicio: _inicio,
      fim: _fim,
    );
    switch (viagem) {
      case Erro(:final falha):
        setState(() => _erro = falha.mensagem);
      case Ok(:final valor):
        _salvando = true;
        final gravou = await viagens.salvar(valor);
        _salvando = false;
        if (!mounted) return;
        if (gravou case Erro(:final falha)) {
          setState(() => _erro = falha.mensagem);
        } else {
          context.pop(valor.id);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    String escrever(Dia? d) => d == null ? 'Escolher data' : diaEscrito(d);
    return ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        TextField(
          controller: _nome,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Nome da viagem',
            filled: true,
            fillColor: cores.painelItem,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Cantos.campo),
            ),
          ),
        ),
        const SizedBox(height: Espacos.xs),
        LinhaToque(
          icone: Icones.pin,
          titulo: 'Destino',
          detalhe: _destino?.nomeCompleto ?? 'Escolher cidade',
          aoTocar: () async {
            final cidade = await escolherDestino(context);
            if (cidade != null && mounted) setState(() => _destino = cidade);
          },
        ),
        const SizedBox(height: Espacos.xs),
        LinhaToque(
          icone: Icones.relogio,
          titulo: 'Ida',
          detalhe: escrever(_inicio),
          aoTocar: () async {
            final dia = await _escolherDia('Dia da ida', _inicio);
            if (mounted) setState(() => _inicio = dia);
          },
        ),
        const SizedBox(height: Espacos.xs),
        LinhaToque(
          icone: Icones.relogio,
          titulo: 'Volta',
          detalhe: escrever(_fim),
          aoTocar: () async {
            final dia = await _escolherDia('Dia da volta', _fim);
            if (mounted) setState(() => _fim = dia);
          },
        ),
        if (_erro case final erro?)
          Padding(
            padding: const EdgeInsets.only(top: Espacos.md),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Text(erro, style: textos.titleMedium),
            ),
          ),
        const SizedBox(height: Espacos.lg),
        FilledButton(onPressed: _salvar, child: const Text('Salvar viagem')),
      ],
    );
  }
}
