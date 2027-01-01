import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/calendario_do_aparelho.dart';
import '../domain/roteiro_agendado.dart';
import 'meus_roteiros.dart';

final calendarioDoAparelhoProvider = Provider<CalendarioDoAparelho>(
  (ref) =>
      throw StateError('calendarioDoAparelhoProvider precisa ser injetado'),
);

/// Guarda a falha do último envio.
final enviarAoCalendarioProvider =
    NotifierProvider.autoDispose<EnviarAoCalendario, Falha?>(
      EnviarAoCalendario.new,
    );

final class EnviarAoCalendario extends Notifier<Falha?> {
  bool _abrindo = false;

  @override
  Falha? build() {
    _abrindo = false;
    return null;
  }

  Future<void> enviar(RoteiroAgendado roteiro, ParadaAgendada parada) async {
    // Um toque repetido não abre o calendário duas vezes
    if (_abrindo) return;
    _abrindo = true;
    state = null;
    final falha = await _enviar(roteiro, parada);
    if (!ref.mounted) return;
    _abrindo = false;
    state = falha;
  }

  Future<Falha?> _enviar(RoteiroAgendado r, ParadaAgendada p) async {
    final filtro = ref.read(contextoRoteirosProvider).filtro;
    if (!r.permitidoPor(filtro) ||
        !r.futuroEm(ref.read(relogioProvider).agora())) {
      return FalhaCalendario(
        tr(
          "This itinerary can't be sent to the calendar anymore.",
          'Este roteiro não pode mais ir para o calendário.',
        ),
      );
    }
    final roteiros = ref.read(meusRoteirosProvider.notifier);
    final abriu = await ref
        .read(calendarioDoAparelhoProvider)
        .abrir(EventoDeCalendario.daParada(r, p));
    switch (abriu) {
      case Erro(:final falha):
        return falha;
      case Ok(valor: false):
        return null;
      case Ok():
        return switch (await roteiros.enviou(r.id, p)) {
          Ok() => null,
          // "Tente de novo" criaria outro evento
          Erro() => FalhaCalendario(
            tr(
              "Your calendar was opened, but Kairos couldn't note it down. Check there before sending again.",
              'O calendário foi aberto, mas o Kairos não conseguiu anotar o '
                  'envio. Confira lá antes de enviar de novo.',
            ),
          ),
        };
    }
  }
}
