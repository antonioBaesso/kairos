import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

/// O que impede de criar ou guardar uma viagem.
final class FalhaViagem extends Falha {
  const FalhaViagem(super.mensagem);
}

/// Dia do calendário, sem hora nem fuso.
typedef Dia = ({int ano, int mes, int dia});

int compararDias(Dia a, Dia b) => _numero(a).compareTo(_numero(b));

int _numero(Dia d) => d.ano * 10000 + d.mes * 100 + d.dia;

/// Lugar que a pessoa guardou. [ficticio] vai junto porque a viagem pode ser
/// aberta depois, com outra fonte de lugares.
typedef LugarGuardado = ({PontoInteresse ponto, bool ficticio});

final class Viagem {
  const Viagem._({
    required this.id,
    required this.nome,
    required this.destino,
    required this.inicio,
    required this.fim,
    required this.lugares,
  });

  /// Recusa o que a pessoa preencheu errado, com o motivo.
  static Result<Viagem> criar({
    required String id,
    required String nome,
    required Cidade? destino,
    required Dia? inicio,
    required Dia? fim,
    List<LugarGuardado> lugares = const [],
  }) {
    final limpo = nome.trim();
    if (limpo.isEmpty) {
      return Erro(
        FalhaViagem(tr('Give the trip a name.', 'Dê um nome à viagem.')),
      );
    }
    if (destino == null) {
      return Erro(
        FalhaViagem(tr('Choose a destination.', 'Escolha o destino.')),
      );
    }
    if (inicio == null || fim == null) {
      return Erro(
        FalhaViagem(
          tr(
            'Choose the start and end dates.',
            'Escolha as datas de ida e de volta.',
          ),
        ),
      );
    }
    if (compararDias(fim, inicio) < 0) {
      return Erro(
        FalhaViagem(
          tr(
            "The end can't be before the start. Check the dates.",
            'A volta não pode ser antes da ida. Confira as datas.',
          ),
        ),
      );
    }
    return Ok(
      Viagem._(
        id: id,
        nome: limpo,
        destino: destino,
        inicio: inicio,
        fim: fim,
        lugares: List.unmodifiable(lugares.map(_semHora)),
      ),
    );
  }

  final String id;
  final String nome;
  final Cidade destino;
  final Dia inicio;
  final Dia fim;

  /// Só o que não muda de um dia para o outro: sem horário nem programação.
  final List<LugarGuardado> lugares;

  bool tem(PontoInteresse lugar) => lugares.any((l) => l.ponto.id == lugar.id);

  /// Só os lugares até uns 3 km do centro do mapa são carregados.
  static const _metrosDoCentro = 2000;

  /// Onde o mapa fica para mostrar [lugar]: no destino ou, se ele estiver longe
  /// demais para ser carregado de lá, em volta do próprio lugar.
  Cidade centroPara(LugarGuardado lugar) {
    final p = lugar.ponto;
    return destino.centro.distanciaAte(p.local) < _metrosDoCentro
        ? destino
        : Cidade(p.nome, tr('saved place', 'lugar guardado'), p.local);
  }

  Viagem comLugar(LugarGuardado lugar) =>
      tem(lugar.ponto) ? this : comLugares([...lugares, _semHora(lugar)]);

  Viagem semLugar(PontoInteresse lugar) => comLugares([
    for (final l in lugares)
      if (l.ponto.id != lugar.id) l,
  ]);

  Viagem comLugares(List<LugarGuardado> novos) => Viagem._(
    id: id,
    nome: nome,
    destino: destino,
    inicio: inicio,
    fim: fim,
    lugares: List.unmodifiable(novos),
  );

  /// O horário guardado envelheceria; o mapa mostra o atual.
  static LugarGuardado _semHora(LugarGuardado lugar) {
    final l = lugar.ponto;
    return (
      ponto: PontoInteresse(
        id: l.id,
        nome: l.nome,
        categoria: l.categoria,
        local: l.local,
        endereco: l.endereco,
        foto: l.foto,
        creditoFoto: l.creditoFoto,
        site: l.site,
      ),
      ficticio: lugar.ficticio,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Viagem &&
      other.id == id &&
      other.nome == nome &&
      other.destino == destino &&
      other.inicio == inicio &&
      other.fim == fim &&
      const ListEquality<LugarGuardado>().equals(other.lugares, lugares);

  @override
  int get hashCode =>
      Object.hash(id, nome, destino, inicio, fim, Object.hashAll(lugares));
}

/// As viagens ficam só no aparelho.
abstract interface class RepositorioViagens {
  Future<Result<List<Viagem>>> ler();
  Future<Result<void>> gravar(List<Viagem> viagens);
}
