import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

/// Parâmetros de `/v1/pontos`, já validados.
final class ConsultaPontos {
  const ConsultaPontos(this.area, this.categorias, {this.alemDe = 0});

  final Area area;
  final Set<Categoria> categorias;

  /// Em metros: só interessam os lugares mais longe que isto.
  final int alemDe;

  static const raioPadrao = 3000;
  static const raioMinimo = 100;
  static const raioMaximo = 20000;

  static Result<ConsultaPontos> ler(Map<String, String> q) {
    final lat = _grau(q['lat'], 90);
    if (lat == null) {
      return const Erro(PedidoInvalido('lat deve ser um número de -90 a 90'));
    }
    final lng = _grau(q['lng'], 180);
    if (lng == null) {
      return const Erro(PedidoInvalido('lng deve ser um número de -180 a 180'));
    }
    final raio = int.tryParse(q['raio'] ?? '$raioPadrao');
    if (raio == null || raio < raioMinimo || raio > raioMaximo) {
      return const Erro(
        PedidoInvalido(
          'raio deve ser um número inteiro de $raioMinimo a $raioMaximo metros',
        ),
      );
    }
    final alemDe = int.tryParse(q['alemDe'] ?? '0');
    if (alemDe == null || alemDe < 0 || alemDe >= raio) {
      return const Erro(
        PedidoInvalido('alemDe deve ser um número inteiro menor que o raio'),
      );
    }
    final categorias = _categorias(q['categorias']);
    if (categorias == null) {
      final nomes = Categoria.values.map((c) => c.name).join(', ');
      return Erro(PedidoInvalido('categorias aceita: $nomes'));
    }
    return Ok(
      ConsultaPontos(
        Area(centro: Coordenada(lat, lng), raioMetros: raio),
        categorias,
        alemDe: alemDe,
      ),
    );
  }

  static double? _grau(String? texto, int limite) {
    final v = double.tryParse(texto ?? '');
    return v != null && v.isFinite && v.abs() <= limite ? v : null;
  }

  /// Nulo quando há um nome desconhecido.
  static Set<Categoria>? _categorias(String? texto) {
    if (texto == null || texto.isEmpty) return Categoria.values.toSet();
    final porNome = Categoria.values.asNameMap();
    final lidas = [for (final n in texto.split(',')) porNome[n.trim()]];
    return lidas.contains(null) ? null : lidas.nonNulls.toSet();
  }
}
