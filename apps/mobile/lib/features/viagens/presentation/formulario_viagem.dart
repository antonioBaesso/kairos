import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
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
    titulo: id == null
        ? tr('New trip', 'Nova viagem')
        : tr('Edit trip', 'Editar viagem'),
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

  /// Acima disto, os números não cabem no calendário.
  static const _maiorTexto = 1.3;

  String? _erro;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  /// O erro era do que estava preenchido antes.
  void _mudar(VoidCallback mudanca) {
    if (!mounted) return;
    setState(() {
      mudanca();
      _erro = null;
    });
  }

  Future<Dia?> _escolherDia(String titulo, Dia? atual) async {
    final hoje = ref.read(relogioProvider).agora().toLocal();
    final inicial = atual ?? _inicio;
    final primeiro = DateTime(hoje.year - 1);
    final tela = MediaQuery.sizeOf(context);
    // Deitado, o teclado não deixaria espaço para digitar a data
    final soCalendario = tela.height < 480 && tela.width > tela.height;
    // Senão o teclado voltaria ao fechar
    FocusManager.instance.primaryFocus?.unfocus();
    final escolhido = await showDatePicker(
      context: context,
      helpText: titulo,
      // Com texto grande, os números do calendário não cabem
      initialEntryMode: soCalendario
          ? DatePickerEntryMode.calendarOnly
          : MediaQuery.textScalerOf(context).scale(1) > _maiorTexto
          ? DatePickerEntryMode.input
          : DatePickerEntryMode.calendar,
      builder: (context, janela) => soCalendario
          ? MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maiorTexto,
              child: janela!,
            )
          : janela!,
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
    String escrever(Dia? d) =>
        d == null ? tr('Choose a date', 'Escolher data') : diaEscrito(d);
    return ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        TextField(
          controller: _nome,
          onChanged: (_) => _mudar(() {}),
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: tr('Trip name', 'Nome da viagem'),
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
          titulo: tr('Destination', 'Destino'),
          detalhe:
              _destino?.nomeCompleto ?? tr('Choose a city', 'Escolher cidade'),
          aoTocar: () async {
            FocusManager.instance.primaryFocus?.unfocus();
            final cidade = await escolherDestino(context);
            if (cidade != null) _mudar(() => _destino = cidade);
          },
        ),
        const SizedBox(height: Espacos.xs),
        LinhaToque(
          icone: Icones.relogio,
          titulo: tr('Start', 'Ida'),
          detalhe: escrever(_inicio),
          aoTocar: () async {
            final dia = await _escolherDia(
              tr('Start date', 'Dia da ida'),
              _inicio,
            );
            _mudar(() => _inicio = dia);
          },
        ),
        const SizedBox(height: Espacos.xs),
        LinhaToque(
          icone: Icones.relogio,
          titulo: tr('End', 'Volta'),
          detalhe: escrever(_fim),
          aoTocar: () async {
            final dia = await _escolherDia(
              tr('End date', 'Dia da volta'),
              _fim,
            );
            _mudar(() => _fim = dia);
          },
        ),
        RecadoErro(_erro),
        const SizedBox(height: Espacos.lg),
        FilledButton(
          onPressed: _salvar,
          child: Text(tr('Save trip', 'Salvar viagem')),
        ),
      ],
    );
  }
}
