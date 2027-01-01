import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/roteiros/domain/textos_roteiro.dart';

/// Um aviso marcado no aparelho. Tocar nele abre [caminho].
typedef Lembrete = ({
  int id,
  DateTime quando,
  String titulo,
  String texto,
  String caminho,
});

/// Com quanto tempo antes do roteiro o aparelho avisa. O Android pode atrasar
/// até [atrasoDoAparelho]: uma hora antes, o aviso chegaria em cima da hora.
enum Antecedencia {
  umDia(Duration(days: 1)),
  duasHoras(Duration(hours: 2));

  const Antecedencia(this.tempo);

  final Duration tempo;
}

const atrasoDoAparelho = Duration(hours: 1);

/// O iOS guarda no máximo 64 avisos; os mais próximos têm preferência.
const maximoDeLembretes = 60;

/// Os que ainda vão acontecer para [r].
List<Antecedencia> avisosDe(RoteiroAgendado r, DateTime agora) => [
  for (final a in Antecedencia.values)
    if (r.inicio.subtract(a.tempo).isAfter(agora)) a,
];

/// Inclui os que venceram há pouco: o aparelho pode ainda não os ter mostrado.
///
/// Um roteiro com lugar escondido não avisa: a notificação aparece para
/// qualquer um que olhe a tela.
List<Lembrete> lembretesDe(
  List<RoteiroAgendado> roteiros, {
  required FiltroLugares filtro,
  required DateTime agora,
}) {
  final todos = [
    for (final r in roteiros)
      if (r.permitidoPor(filtro))
        for (final a in avisosDe(r, agora.subtract(atrasoDoAparelho)))
          _lembrete(r, a),
  ]..sort((a, b) => a.quando.compareTo(b.quando));
  return [...todos.take(maximoDeLembretes)];
}

Lembrete _lembrete(RoteiroAgendado r, Antecedencia a) {
  final quando = r.inicio.subtract(a.tempo);
  final titulo = tituloDoRoteiro(r, permitido: true);
  final primeira = r.paradas.first.lugar.nome;
  return (
    id: _id(r, a),
    quando: quando,
    titulo: '${_comMaiuscula(_comeca(r, quando))}: $titulo',
    texto: [
      if (r.ficticio) tr('Demo.', 'Demonstração.'),
      tr('Starts at $primeira.', 'Começa em $primeira.'),
    ].join(' '),
    caminho: Caminhos.roteiro(r.id),
  );
}

/// "amanhã às 19:00". Se o atraso do aparelho puder passar da meia-noite, diz o
/// dia da semana, que continua certo.
String _comeca(RoteiroAgendado r, DateTime aviso) {
  String visto(DateTime agora) => quandoComeca(r.inicio, agora, r.fusoMinutos);
  final naHora = visto(aviso);
  return naHora == visto(aviso.add(atrasoDoAparelho))
      ? naHora
      : visto(r.inicio.subtract(const Duration(days: 3)));
}

String _comMaiuscula(String s) => s[0].toUpperCase() + s.substring(1);

/// O aparelho pede um número de 32 bits, e o mesmo a cada vez.
int _id(RoteiroAgendado r, Antecedencia a) =>
    (int.tryParse(r.id) ?? r.id.hashCode) % (1 << 29) * 2 + a.index;

final class FalhaLembretes extends Falha {
  FalhaLembretes()
    : super(
        tr(
          "Couldn't save your choice on this device. Try again.",
          'Não foi possível guardar a escolha no aparelho. Tente de novo.',
        ),
      );
}

final class SemPermissao extends Falha {
  SemPermissao()
    : super(
        tr(
          "Notifications for Kairos are off on this phone. Turn them on in the phone's settings.",
          'As notificações do Kairos estão desligadas neste aparelho. Ligue-as '
              'nos ajustes dele.',
        ),
      );
}

/// As notificações do sistema. Tudo fica no aparelho: nenhum servidor sabe.
abstract interface class Notificador {
  Future<bool> permitido();

  /// Mostra o pedido do sistema, se ele ainda puder aparecer.
  Future<bool> pedirPermissao();
  Future<void> abrirAjustes();

  /// Estes passam a ser os únicos marcados. O que já venceu e ainda não
  /// apareceu é mostrado agora. Falso se não deu para marcar.
  Future<bool> trocar(List<Lembrete> lembretes);

  /// O endereço do aviso que abriu o app, uma vez só.
  Future<String?> abertura();

  /// Os toques nos avisos com o app já aberto.
  Stream<String> get toques;
}

abstract interface class RepositorioLembretes {
  /// Ligados, se a pessoa nunca escolheu ou não der para ler.
  Future<bool> ligados();
  Future<Result<void>> gravar({required bool ligados});
}
