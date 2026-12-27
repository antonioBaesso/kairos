import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';

Configuracao _ok(Result<Configuracao> r) => switch (r) {
  Ok(:final valor) => valor,
  Erro(:final falha) => fail('não deveria falhar: ${falha.mensagem}'),
};

void main() {
  test('sem --dart-define usa demonstração e o mapa padrão', () {
    final c = _ok(Configuracao.doAmbiente());

    expect(c.demo, isTrue);
    expect(c.apiUrl, isNull);
    expect(c.tileUrl, Configuracao.tileUrlPadrao);
  });

  test('aceita servidor e mapa próprios', () {
    final c = _ok(
      Configuracao.validar(
        demo: false,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: 'https://mapa.exemplo.com/{z}/{x}/{y}.png',
      ),
    );

    expect(c.demo, isFalse);
    expect(c.apiUrl, Uri.parse('https://api.exemplo.com'));
    expect(c.tileUrl, 'https://mapa.exemplo.com/{z}/{x}/{y}.png');
  });

  for (final (nome, demo, api, tile, trecho) in [
    ('servidor ausente fora da demonstração', false, '', null, 'API_URL'),
    ('servidor sem http', true, 'ftp://exemplo.com', null, 'API_URL'),
    ('servidor com espaço', true, 'https://a b', null, 'API_URL'),
    ('servidor com espaço no fim', true, 'https://a.com ', null, 'API_URL'),
    ('servidor sem host', true, 'exemplo', null, 'API_URL'),
    ('mapa sem coordenadas', true, '', 'https://m.com/mapa.png', 'TILE_URL'),
    ('mapa sem http', true, '', 'm/{z}/{x}/{y}', 'TILE_URL'),
  ]) {
    test('recusa $nome e diz qual valor corrigir', () {
      final r = Configuracao.validar(
        demo: demo,
        apiUrl: api,
        tileUrl: tile ?? Configuracao.tileUrlPadrao,
      );

      expect(
        r,
        isA<Erro<Configuracao>>().having(
          (e) => e.falha.mensagem,
          'mensagem',
          contains(trecho),
        ),
      );
    });
  }
}
