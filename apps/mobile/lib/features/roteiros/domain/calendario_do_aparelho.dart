import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

import 'roteiro_agendado.dart';
import 'textos_roteiro.dart';

/// Uma parada, como vai para o calendário do aparelho.
final class EventoDeCalendario {
  const EventoDeCalendario({
    required this.titulo,
    required this.descricao,
    required this.endereco,
    required this.inicio,
    required this.fim,
  });

  factory EventoDeCalendario.daParada(RoteiroAgendado r, ParadaAgendada p) {
    final nome = tituloDoRoteiro(r, permitido: true);
    final selo = tr('Demo', 'Demonstração');
    return EventoDeCalendario(
      // Fora do app não há selo na tela, e o lugar fictício pareceria real
      titulo: r.ficticio ? '$selo: ${p.lugar.nome}' : p.lugar.nome,
      descricao: tr('Kairos itinerary: $nome', 'Roteiro do Kairos: $nome'),
      endereco: p.lugar.endereco,
      inicio: p.chegada,
      fim: p.saida,
    );
  }

  final String titulo;
  final String descricao;
  final String? endereco;
  final DateTime inicio;
  final DateTime fim;
}

final class FalhaCalendario extends Falha {
  const FalhaCalendario(super.mensagem);
}

/// Abre a tela do calendário do sistema, já preenchida. Não lê a agenda.
abstract interface class CalendarioDoAparelho {
  /// Falso quando se sabe que a pessoa cancelou. Verdadeiro não garante que o
  /// evento foi criado: o Android não conta.
  Future<Result<bool>> abrir(EventoDeCalendario evento);
}
