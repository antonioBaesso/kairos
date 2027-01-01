import 'package:collection/collection.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

/// O que impede de abrir ou guardar o histórico.
final class FalhaVisitados extends Falha {
  const FalhaVisitados(super.mensagem);
}

/// Lugar a que a pessoa disse que já foi. O app não deduz isso da localização.
final class Visita {
  /// Horário, programação e contatos envelheceriam; o mapa mostra os atuais.
  Visita(PontoInteresse lugar, {required this.ficticio, required this.marcada})
    : ponto = PontoInteresse(
        id: lugar.id,
        nome: lugar.nome,
        categoria: lugar.categoria,
        local: lugar.local,
        endereco: lugar.endereco,
        foto: lugar.foto,
        creditoFoto: lugar.creditoFoto,
        adulto: lugar.adulto,
      );

  final PontoInteresse ponto;
  final bool ficticio;

  /// Quando ela marcou, que pode ser depois de ter ido.
  final DateTime marcada;

  ChaveLugar get chave => chaveDoLugar(ponto, ficticio: ficticio);

  @override
  bool operator ==(Object other) =>
      other is Visita &&
      other.ficticio == ficticio &&
      other.marcada == marcada &&
      other.ponto == ponto;

  @override
  int get hashCode => Object.hash(ponto, ficticio, marcada);
}

/// Os que podem aparecer agora, do marcado por último ao primeiro: sem os
/// adultos escondidos e sem misturar demonstração e real.
List<Visita> visitasVisiveis(
  List<Visita> visitas, {
  required FiltroLugares filtro,
  required bool demonstracao,
}) => visitas
    .where((v) => filtro.permite(v.ponto) && v.ficticio == demonstracao)
    .sorted((a, b) => b.marcada.compareTo(a.marcada));

/// O histórico fica só no aparelho.
abstract interface class RepositorioVisitados {
  Future<Result<List<Visita>>> ler();
  Future<Result<void>> gravar(List<Visita> visitas);
}
