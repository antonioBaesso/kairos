import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/botao_de_voz.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../domain/rascunho.dart';

/// Onde a pessoa escreve. Com [livre] falso, dá para escrever, não enviar.
class CampoPergunta extends ConsumerStatefulWidget {
  const CampoPergunta({required this.aoEnviar, required this.livre, super.key});

  final ValueChanged<String> aoEnviar;
  final bool livre;

  @override
  ConsumerState<CampoPergunta> createState() => _CampoPerguntaState();
}

class _CampoPerguntaState extends ConsumerState<CampoPergunta> {
  final _campo = TextEditingController();

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  /// `maxLength` conta um emoji como 1, e o servidor conta mais.
  static final _cabeNoServidor = TextInputFormatter.withFunction(
    (antes, depois) =>
        depois.text.length <= Conversa.tamanhoDaMensagem ? depois : antes,
  );

  bool get _pode => widget.livre && _campo.text.trim().isNotEmpty;

  void _enviar() {
    if (!_pode) return;
    widget.aoEnviar(_campo.text);
    _campo.clear();
  }

  /// Entra no rascunho; quem envia é a pessoa, depois de conferir.
  void _ouviu(String ditado) {
    final texto = juntarDitado(
      _campo.text,
      ditado,
      limite: Conversa.tamanhoDaMensagem,
    );
    _campo.value = TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    OutlineInputBorder borda([double largura = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Cantos.campo),
      borderSide: BorderSide(color: cores.acao, width: largura),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.xs,
        Espacos.sm,
      ),
      child: ListenableBuilder(
        listenable: _campo,
        builder: (context, _) => Row(
          children: [
            Expanded(
              child: Semantics(
                label: tr('Your question', 'Sua pergunta'),
                child: TextField(
                  controller: _campo,
                  maxLength: Conversa.tamanhoDaMensagem,
                  inputFormatters: [
                    // Antes do outro, para um texto colado ser cortado
                    LengthLimitingTextInputFormatter(
                      Conversa.tamanhoDaMensagem,
                    ),
                    _cabeNoServidor,
                  ],
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  // Enviar não fecha o teclado: a conversa continua
                  onEditingComplete: _enviar,
                  decoration: InputDecoration(
                    hint: ExcludeSemantics(
                      child: Text(
                        tr('Ask something', 'Pergunte algo'),
                        maxLines: _campo.text.isEmpty ? null : 1,
                        style: TextStyle(color: cores.textoSecundario),
                      ),
                    ),
                    counterText: '',
                    filled: true,
                    suffixIcon: ref.watch(vozNaMensagemProvider)?.call(_ouviu),
                    fillColor: cores.superficie,
                    enabledBorder: borda(),
                    focusedBorder: borda(2),
                  ),
                ),
              ),
            ),
            // Tocar em enviar não conta como tocar fora do campo
            TextFieldTapRegion(
              child: IconButton(
                tooltip: tr('Send', 'Enviar'),
                style: IconButton.styleFrom(
                  foregroundColor: cores.acao,
                  minimumSize: const Size.square(alvoDeToque),
                ),
                icon: const Icon(Icons.send),
                onPressed: _pode ? _enviar : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
