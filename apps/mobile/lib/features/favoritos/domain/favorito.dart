import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/texto.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

/// O que impede de abrir ou guardar os favoritos.
final class FalhaFavoritos extends Falha {
  const FalhaFavoritos(super.mensagem);
}

/// Lugar de que a pessoa gosta, com o bastante para mostrá-lo sem conexão.
final class Favorito {
  Favorito(PontoInteresse lugar, {required bool ficticio})
    : this.comChave(chaveDoLugar(lugar, ficticio: ficticio), lugar);

  /// Horário, programação e contatos envelheceriam; o mapa mostra os atuais.
  /// O crédito fica porque a licença da foto o exige.
  Favorito.comChave(this.chave, PontoInteresse lugar)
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

  final ChaveLugar chave;
  final PontoInteresse ponto;

  bool get ficticio => chave.fonte == fonteDemonstracao;

  /// Onde o mapa fica para mostrar o lugar, mesmo que seja em outra cidade.
  ///
  /// O nome continua no mapa depois de a pessoa esconder os lugares adultos, e
  /// por isso o de um deles não vai junto.
  Cidade get centro => Cidade(
    ponto.adulto ? tr('Saved place', 'Lugar guardado') : ponto.nome,
    tr('favorite', 'favorito'),
    ponto.local,
  );

  @override
  bool operator ==(Object other) =>
      other is Favorito && other.chave == chave && other.ponto == ponto;

  @override
  int get hashCode => Object.hash(chave, ponto);
}

/// Os que podem aparecer agora: sem os adultos que a pessoa escondeu e sem
/// misturar os de demonstração com os reais. Do mais perto ao mais longe de
/// [centro] ou, sem ele, por nome.
List<Favorito> favoritosVisiveis(
  List<Favorito> favoritos, {
  required FiltroLugares filtro,
  required bool demonstracao,
  required Coordenada? centro,
}) {
  final porNome = favoritos
      .where((f) => filtro.permite(f.ponto) && f.ficticio == demonstracao)
      .sortedBy((f) => simplificar(f.ponto.nome));
  if (centro == null) return porNome;
  // Estável: à mesma distância, continua por nome
  mergeSort(
    porNome,
    compare: (a, b) => centro
        .distanciaAte(a.ponto.local)
        .compareTo(centro.distanciaAte(b.ponto.local)),
  );
  return porNome;
}

/// Os favoritos ficam guardados só no aparelho. Um pedido de roteiro leva ao
/// servidor os ids dos visíveis, e ele não os guarda.
abstract interface class RepositorioFavoritos {
  Future<Result<List<Favorito>>> ler();
  Future<Result<void>> gravar(List<Favorito> favoritos);
}
