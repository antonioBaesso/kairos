import 'cidade.dart';
import 'ponto_interesse.dart';

/// Até esta distância do centro, o lugar é tratado como da cidade.
const _alcance = 40000.0;

/// A busca do Google Maps que leva às avaliações do [lugar].
///
/// O nome sozinho não basta: "Trackers" traz lojas de rastreador, e "Vermont",
/// o estado americano. Coordenadas junto do nome fazem a busca não achar nada.
Uri paginaDeAvaliacoes(PontoInteresse lugar, List<Cidade> cidades) {
  final tipo = lugar.categoria == Categoria.turismo
      ? ''
      : ' ${lugar.categoria.nome.toLowerCase()}';
  final nome = '${lugar.nome}$tipo';
  final cidade = _cidadeDe(lugar, cidades)?.nome;
  final endereco = lugar.endereco;
  if (cidade == null && endereco == null) {
    // Longe das cidades conhecidas, resta centrar o mapa no lugar
    return Uri(
      scheme: 'https',
      host: 'www.google.com',
      pathSegments: [
        'maps',
        'search',
        nome,
        '@${lugar.local.lat},${lugar.local.lng},17z',
      ],
    );
  }
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': [
      nome,
      ?endereco,
      if (cidade != null && !(endereco ?? '').contains(cidade)) cidade,
    ].join(', '),
  });
}

Cidade? _cidadeDe(PontoInteresse lugar, List<Cidade> cidades) {
  Cidade? perto;
  var menor = _alcance;
  for (final c in cidades) {
    final metros = c.centro.distanciaAte(lugar.local);
    if (metros <= menor) (perto, menor) = (c, metros);
  }
  return perto;
}
