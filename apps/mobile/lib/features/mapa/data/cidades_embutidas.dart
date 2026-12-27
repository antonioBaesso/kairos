import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';

import '../domain/cidade.dart';
import '../domain/coordenada.dart';

/// Lista que vem no app: funciona sem rede e sem enviar o que foi digitado.
final class CidadesEmbutidas implements RepositorioCidades {
  const CidadesEmbutidas();

  @override
  List<Cidade> buscar(String texto) {
    final busca = simplificar(texto);
    return [
      for (final c in _cidades)
        // Quem usa o app numa língua pode digitar na outra
        if ([
          c,
          _traduzida(c),
        ].any((n) => simplificar(n.nomeCompleto).contains(busca)))
          tr(_traduzida(c), c),
    ];
  }
}

const _cidades = [
  Cidade('São Paulo', 'SP', Coordenada(-23.5614, -46.6559)),
  Cidade('Rio de Janeiro', 'RJ', Coordenada(-22.9511, -43.1809)),
  Cidade('Belo Horizonte', 'MG', Coordenada(-19.9245, -43.9352)),
  Cidade('Brasília', 'DF', Coordenada(-15.7939, -47.8828)),
  Cidade('Salvador', 'BA', Coordenada(-12.9777, -38.5016)),
  Cidade('Curitiba', 'PR', Coordenada(-25.4296, -49.2713)),
  Cidade('Porto Alegre', 'RS', Coordenada(-30.0346, -51.2177)),
  Cidade('Recife', 'PE', Coordenada(-8.0631, -34.8711)),
  Cidade('Fortaleza', 'CE', Coordenada(-3.7319, -38.5267)),
  Cidade('Florianópolis', 'SC', Coordenada(-27.5954, -48.5480)),
  Cidade('Aracaju', 'SE', Coordenada(-10.9472, -37.0731)),
  Cidade('Belém', 'PA', Coordenada(-1.4558, -48.4902)),
  Cidade('Boa Vista', 'RR', Coordenada(2.8235, -60.6758)),
  Cidade('Búzios', 'RJ', Coordenada(-22.7469, -41.8817)),
  Cidade('Campinas', 'SP', Coordenada(-22.9056, -47.0608)),
  Cidade('Campo Grande', 'MS', Coordenada(-20.4697, -54.6201)),
  Cidade('Cuiabá', 'MT', Coordenada(-15.6014, -56.0979)),
  Cidade('Foz do Iguaçu', 'PR', Coordenada(-25.5469, -54.5882)),
  Cidade('Goiânia', 'GO', Coordenada(-16.6869, -49.2648)),
  Cidade('Gramado', 'RS', Coordenada(-29.3746, -50.8764)),
  Cidade('João Pessoa', 'PB', Coordenada(-7.1195, -34.8450)),
  Cidade('Londrina', 'PR', Coordenada(-23.3045, -51.1696)),
  Cidade('Macapá', 'AP', Coordenada(0.0349, -51.0694)),
  Cidade('Maceió', 'AL', Coordenada(-9.6658, -35.7353)),
  Cidade('Manaus', 'AM', Coordenada(-3.1190, -60.0217)),
  Cidade('Natal', 'RN', Coordenada(-5.7945, -35.2110)),
  Cidade('Niterói', 'RJ', Coordenada(-22.8832, -43.1034)),
  Cidade('Olinda', 'PE', Coordenada(-8.0089, -34.8553)),
  Cidade('Ouro Preto', 'MG', Coordenada(-20.3856, -43.5035)),
  Cidade('Palmas', 'TO', Coordenada(-10.1844, -48.3336)),
  Cidade('Paraty', 'RJ', Coordenada(-23.2178, -44.7131)),
  Cidade('Porto Velho', 'RO', Coordenada(-8.7612, -63.9004)),
  Cidade('Ribeirão Preto', 'SP', Coordenada(-21.1775, -47.8103)),
  Cidade('Rio Branco', 'AC', Coordenada(-9.9754, -67.8249)),
  Cidade('Santos', 'SP', Coordenada(-23.9608, -46.3336)),
  Cidade('São Luís', 'MA', Coordenada(-2.5307, -44.3068)),
  Cidade('Teresina', 'PI', Coordenada(-5.0892, -42.8019)),
  Cidade('Uberlândia', 'MG', Coordenada(-18.9186, -48.2772)),
  Cidade('Vitória', 'ES', Coordenada(-20.3155, -40.3128)),
  Cidade('Amsterdã', 'Países Baixos', Coordenada(52.3702, 4.8952)),
  Cidade('Barcelona', 'Espanha', Coordenada(41.3874, 2.1686)),
  Cidade('Berlim', 'Alemanha', Coordenada(52.5200, 13.4050)),
  Cidade('Bogotá', 'Colômbia', Coordenada(4.7110, -74.0721)),
  Cidade('Buenos Aires', 'Argentina', Coordenada(-34.6037, -58.3816)),
  Cidade('Cidade do México', 'México', Coordenada(19.4326, -99.1332)),
  Cidade('Lima', 'Peru', Coordenada(-12.0464, -77.0428)),
  Cidade('Lisboa', 'Portugal', Coordenada(38.7139, -9.1394)),
  Cidade('Londres', 'Reino Unido', Coordenada(51.5074, -0.1278)),
  Cidade('Madri', 'Espanha', Coordenada(40.4168, -3.7038)),
  Cidade('Miami', 'Estados Unidos', Coordenada(25.7617, -80.1918)),
  Cidade('Montevidéu', 'Uruguai', Coordenada(-34.9055, -56.1851)),
  Cidade('Nova York', 'Estados Unidos', Coordenada(40.7580, -73.9855)),
  Cidade('Paris', 'França', Coordenada(48.8566, 2.3522)),
  Cidade('Porto', 'Portugal', Coordenada(41.1496, -8.6110)),
  Cidade('Roma', 'Itália', Coordenada(41.9028, 12.4964)),
  Cidade('Santiago', 'Chile', Coordenada(-33.4489, -70.6693)),
  Cidade('Tóquio', 'Japão', Coordenada(35.6762, 139.6503)),
];

/// Só as que mudam de nome, ou cujo país muda, em inglês.
const _emIngles = {
  'Lisboa': ('Lisbon', 'Portugal'),
  'Amsterdã': ('Amsterdam', 'Netherlands'),
  'Barcelona': ('Barcelona', 'Spain'),
  'Berlim': ('Berlin', 'Germany'),
  'Bogotá': ('Bogotá', 'Colombia'),
  'Cidade do México': ('Mexico City', 'Mexico'),
  'Lima': ('Lima', 'Peru'),
  'Londres': ('London', 'United Kingdom'),
  'Madri': ('Madrid', 'Spain'),
  'Miami': ('Miami', 'United States'),
  'Montevidéu': ('Montevideo', 'Uruguay'),
  'Nova York': ('New York', 'United States'),
  'Paris': ('Paris', 'France'),
  'Roma': ('Rome', 'Italy'),
  'Tóquio': ('Tokyo', 'Japan'),
};

Cidade _traduzida(Cidade c) => switch (_emIngles[c.nome]) {
  (final nome, final regiao) => Cidade(nome, regiao, c.centro),
  null => c,
};
