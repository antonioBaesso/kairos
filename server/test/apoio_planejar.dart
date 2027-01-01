import 'package:server/core/result.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/planejador.dart';
import 'package:server/domain/ponto.dart';

const casa = Coordenada(-23.5614, -46.6559);

/// 13:00 de domingo em São Paulo.
final agora = DateTime.utc(2026, 12, 27, 16);
DateTime as(int hora, [int minuto = 0]) =>
    DateTime.utc(2026, 12, 27, hora + 3, minuto);

Candidato lugar(
  String id, {
  double norte = 0.03,
  bool adulto = false,
  bool lgbt = false,
  bool combina = true,
  Horario? horario,
}) => Candidato(
  ponto: Ponto(
    id: id,
    nome: id,
    categoria: Categoria.restaurante,
    local: Coordenada(casa.lat + norte, casa.lng),
    adulto: adulto,
    horario: horario,
  ),
  metros: 3000,
  combina: combina,
  lgbt: lgbt,
);

Horario aberto(int abre, int fecha) => Horario(
  fusoMinutos: -180,
  periodos: [Periodo(dia: 7, abre: abre * 60, fecha: fecha * 60)],
);

final class ModeloFalso implements Planejador {
  Entendido? entendido;
  Montagem? montagem = (texto: 'Bora!', escolhas: []);
  List<List<Candidato>>? vistos;

  /// O que chegou para entender.
  PedidoDePlano? lido;

  @override
  Future<Result<Entendido?>> entender(PedidoDePlano p) async {
    lido = p;
    return Ok(entendido);
  }

  @override
  Future<Result<Montagem?>> montar(
    PedidoDePlano p,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
  ) async {
    vistos = candidatos;
    return Ok(montagem);
  }
}

final class BuscaFalsa implements BuscaDeEtapas {
  List<List<Candidato>> devolve = [];

  /// Para a busca de uma etapa só, longe de [casa].
  List<Candidato>? longe;

  @override
  Future<Result<List<List<Candidato>>>> buscar(
    Coordenada centro,
    List<Etapa> etapas,
  ) async => Ok(centro == casa || longe == null ? devolve : [longe!]);
}

final class SemTrajeto implements Trajetos {
  @override
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  }) async => null;
}
