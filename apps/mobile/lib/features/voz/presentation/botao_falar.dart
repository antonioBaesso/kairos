import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/servico_de_voz.dart';
import 'folha_de_voz.dart';

/// Microfone que abre a folha de voz.
class BotaoFalar extends StatefulWidget {
  const BotaoFalar({required this.uso, required this.aoOuvir, super.key});

  final UsoDaVoz uso;

  /// Só com o texto final. Cancelar ou falhar não chama.
  final ValueChanged<String> aoOuvir;

  @override
  State<BotaoFalar> createState() => _BotaoFalarState();
}

class _BotaoFalarState extends State<BotaoFalar> {
  bool _aberta = false;

  String get _nome => switch (widget.uso) {
    UsoDaVoz.busca => tr('Search by voice', 'Buscar por voz'),
    UsoDaVoz.mensagem => tr('Dictate message', 'Ditar mensagem'),
  };

  Future<void> _abrir() async {
    // Nem duas folhas, nem uma nova com a captura da que ainda está fechando
    if (_aberta) return;
    _aberta = true;
    FocusManager.instance.primaryFocus?.unfocus();
    String? ouvido;
    await abrirFolha(
      context,
      nome: _nome,
      mostrarNome: true,
      child: FolhaDeVoz(
        widget.uso,
        aoOuvir: (texto) => ouvido = texto,
        aoSair: () => _aberta = false,
      ),
    );
    if (ouvido case final texto? when mounted) widget.aoOuvir(texto);
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _nome,
    style: IconButton.styleFrom(minimumSize: const Size.square(alvoDeToque)),
    icon: Icone(Icones.microfone, cor: CoresApp.of(context).acao),
    onPressed: _abrir,
  );
}
