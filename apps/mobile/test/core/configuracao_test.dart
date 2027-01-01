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

  test('aceita chave e subdomínio no endereço do mapa', () {
    const mapa = 'https://{s}.m.com:8443/{z}/{x}/{y}{r}.png?key=abc';

    final c = _ok(Configuracao.validar(demo: true, apiUrl: '', tileUrl: mapa));

    expect(c.tileUrl, mapa);
  });

  for (final (nome, demo, api, tile, trecho) in [
    ('servidor ausente fora da demonstração', false, '', null, 'API_URL'),
    ('servidor sem http', true, 'ftp://exemplo.com', null, 'API_URL'),
    ('servidor com espaço', true, 'https://a b', null, 'API_URL'),
    ('servidor com espaço no fim', true, 'https://a.com ', null, 'API_URL'),
    ('servidor sem host', true, 'exemplo', null, 'API_URL'),
    (
      'servidor com porta inválida',
      true,
      'https://a.com:99999',
      null,
      'API_URL',
    ),
    ('servidor com porta zero', true, 'https://a.com:0', null, 'API_URL'),
    ('servidor com consulta', true, 'https://a.com?x=1', null, 'API_URL'),
    ('servidor com fragmento', true, 'https://a.com#x', null, 'API_URL'),
    (
      'mapa com marcador desconhecido',
      true,
      '',
      'https://m.com/{z}/{x}/{y}?key={k}',
      'TILE_URL',
    ),
    (
      'mapa com porta inválida',
      true,
      '',
      'https://m.com:99999/{z}/{x}/{y}',
      'TILE_URL',
    ),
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

  group('contas', () {
    const firebase = ContaNoFirebase(
      projeto: 'kairos-teste',
      chave: 'chave',
      app: '1:456:android:abc123',
    );
    Result<Configuracao> ler(
      String provedor, {
      bool demo = false,
      ContaNoFirebase? valores = firebase,
    }) => Configuracao.validar(
      demo: demo,
      apiUrl: 'https://api.exemplo.com',
      tileUrl: Configuracao.tileUrlPadrao,
      provedorDaConta: provedor,
      firebase: valores,
    );

    test('sem provedor, o app vale sem contas', () {
      expect(_ok(ler('', valores: null)).conta, isNull);
      expect(_ok(ler('')).conta, isNull);
    });

    test('com o Firebase inteiro, as contas ligam', () {
      expect(_ok(ler('firebase')).conta, firebase);
    });

    test('a demonstração não exige nem usa o provedor', () {
      for (final provedor in ['', 'firebase', 'outro']) {
        expect(_ok(ler(provedor, demo: true, valores: null)).conta, isNull);
      }
    });

    test('provedor desconhecido ou pela metade é recusado', () {
      for (final (r, trecho) in [
        (ler('outro'), 'AUTH_PROVEDOR'),
        (ler('firebase', valores: null), 'FIREBASE_PROJECT_ID'),
        for (final (projeto, chave, app) in [
          ('', 'c', '1:2:ios:a'),
          ('p', '', '1:2:ios:a'),
          ('p', 'c', ''),
          ('p', 'c', 'abc'),
        ])
          (
            ler(
              'firebase',
              valores: ContaNoFirebase(
                projeto: projeto,
                chave: chave,
                app: app,
              ),
            ),
            'FIREBASE_APP_ID',
          ),
      ]) {
        expect(
          r,
          isA<Erro<Configuracao>>().having(
            (e) => e.falha.mensagem,
            'mensagem',
            contains(trecho),
          ),
        );
      }
    });
  });
}
