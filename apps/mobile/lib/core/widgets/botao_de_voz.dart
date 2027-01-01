import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

/// Põe o microfone num campo de texto. Ele entrega o que a pessoa disse, e nada
/// se ela cancelar. Nulo onde não há voz. Ligado em `app/`.
typedef BotaoDeVoz = Widget Function(ValueChanged<String> aoOuvir);

final vozNaBuscaProvider = Provider<BotaoDeVoz?>((ref) => null);

final vozNaMensagemProvider = Provider<BotaoDeVoz?>((ref) => null);
