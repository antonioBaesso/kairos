import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:server/core/result.dart';
import 'package:server/data/autores_de_toda_parte.dart';
import 'package:server/data/chaves_do_google.dart';
import 'package:server/data/contas_do_firebase.dart';
import 'package:server/domain/autor.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/comentarios_na_memoria.dart';
import 'apoio/contrato_comentarios.dart';
import 'apoio/google_falso.dart';
import 'apoio/relogio_parado.dart';

class _Ninguem implements Autores {
  @override
  Future<Result<Autor?>> reconhecer(String credencial) async => const Ok(null);
}

void main() {
  late RelogioParado relogio;
  late GoogleFalso google;
  late List<String> log;
  late ContasDoFirebase contas;

  ContasDoFirebase abrir({String segredo = segredoDeConta}) => ContasDoFirebase(
    projeto: projeto,
    segredo: segredo,
    chaves: ChavesDoGoogle(google.cliente, relogio, log.add),
    relogio: relogio,
  );

  setUp(() {
    relogio = RelogioParado();
    google = GoogleFalso(relogio.agora);
    log = [];
    contas = abrir();
  });

  Future<void> recusado(String token, {String? porque}) async => expect(
    falha(await contas.reconhecer(token)),
    isA<NaoReconhecido>(),
    reason: porque,
  );

  test('a mesma pessoa é a mesma conta em todo pedido e servidor', () async {
    final ana = valor(await contas.reconhecer(google.token('uid-ana')))!;
    relogio.hora = relogio.hora.add(const Duration(minutes: 30));
    final outra = valor(await abrir().reconhecer(google.token('uid-ana')))!;
    expect(outra.id, ana.id);
    expect(ana.id, matches(r'^conta-[0-9a-f]{64}$'));
    expect(ana.confirmado, isTrue);
    expect(
      valor(await contas.reconhecer(google.token('uid-bia')))!.id,
      isNot(ana.id),
    );
    // Sem o segredo não dá para descobrir de quem é
    final outroSegredo = abrir(segredo: segredoDeConta.toUpperCase());
    expect(
      valor(await outroSegredo.reconhecer(google.token('uid-ana')))!.id,
      isNot(ana.id),
    );
  });

  test('sabe de quem falta confirmar o e-mail', () async {
    for (final t in [
      google.token('uid', confirmado: false),
      google.token('uid', dados: {'email_verified': null}),
      google.token('uid', dados: {'email_verified': 'true'}),
    ]) {
      expect(valor(await contas.reconhecer(t))!.confirmado, isFalse);
    }
  });

  test('recusa o que não vale, sem buscar chaves à toa', () async {
    final agora = relogio.hora.millisecondsSinceEpoch ~/ 1000;
    for (final (porque, dados) in [
      ('vencido', {'exp': agora}),
      ('emitido no futuro', {'iat': agora + 120}),
      ('entrou no futuro', {'auth_time': agora + 120}),
      ('outro projeto', {'aud': 'outro'}),
      ('outro emissor', {'iss': 'https://securetoken.google.com/outro'}),
      ('sem pessoa', {'sub': ''}),
      ('pessoa enorme', {'sub': 'x' * 129}),
      ('sem vencimento', {'exp': null}),
      ('vencimento em texto', {'exp': '${agora + 9}'}),
    ]) {
      await recusado(google.token('uid', dados: dados), porque: porque);
    }
    await recusado(google.token('uid', cabecalho: {'kid': null}));
    await recusado(google.token('uid', dados: {'x': 'x' * 5000}));
    for (final t in [
      '',
      '..',
      'a.b.c',
      '!.!.!',
      'e30.e30.e30',
      'W10.W10.W10',
    ]) {
      await recusado(t);
    }
    expect(google.buscas, 0);
  });

  test('a folga entre relógios é pequena', () async {
    final logo = relogio.hora.millisecondsSinceEpoch ~/ 1000 + 30;
    final t = google.token('uid', dados: {'iat': logo, 'auth_time': logo});
    expect(valor(await contas.reconhecer(t)), isNotNull);
  });

  test('não aceita token forjado', () async {
    final certo = google.token('uid-ana');
    final [topo, corpo, assinatura] = certo.split('.');
    final deBia = google.token('uid-bia').split('.')[1];
    await recusado('$topo.$deBia.$assinatura', porque: 'corpo trocado');
    await recusado('$topo.$corpo.', porque: 'sem assinatura');
    await recusado('$topo.$corpo.${'A' * 400}', porque: 'assinatura longa');
    await recusado('$topo.$corpo.${'A' * 171}', porque: 'assinatura de zeros');

    // Assinado com outra chave que diz ser a publicada
    google
      ..trocarChave('chave-2')
      ..trocarChave('chave-1');
    await recusado(google.token('uid-ana', chave: 'chave-2'));

    // "none" e HMAC com a chave pública, os ataques de sempre
    String base64(Object o) => base64Url
        .encode(o is List<int> ? o : utf8.encode(jsonEncode(o)))
        .replaceAll('=', '');
    for (final alg in ['none', 'HS256', 'RS512']) {
      final t = '${base64({'alg': alg, 'kid': 'chave-1'})}.$corpo';
      final mac = Hmac(sha256, utf8.encode('chave')).convert(utf8.encode(t));
      await recusado('$t.${base64(mac.bytes)}', porque: alg);
      await recusado('$t.', porque: alg);
    }
    expect(valor(await contas.reconhecer(certo)), isNotNull);
  });

  test('as chaves ficam guardadas pelo prazo do Google', () async {
    await Future.wait([
      for (var i = 0; i < 5; i++) contas.reconhecer(google.token('uid-$i')),
    ]);
    relogio.hora = relogio.hora.add(const Duration(minutes: 59));
    await contas.reconhecer(google.token('uid'));
    expect(google.buscas, 1);
    relogio.hora = relogio.hora.add(const Duration(minutes: 2));
    await contas.reconhecer(google.token('uid'));
    expect(google.buscas, 2);
  });

  test('chave desconhecida busca de novo, mas não sem parar', () async {
    await contas.reconhecer(google.token('uid'));
    google.trocarChave('chave-2');
    relogio.hora = relogio.hora.add(const Duration(minutes: 1));
    expect(valor(await contas.reconhecer(google.token('uid'))), isNotNull);
    expect(google.buscas, 2);
    for (var i = 0; i < 20; i++) {
      await recusado(google.token('uid', cabecalho: {'kid': 'inventada-$i'}));
    }
    expect(google.buscas, 2);
  });

  test('Google fora do ar: indisponível, e não sessão inválida', () async {
    google.foraDoAr = true;
    final t = google.token('uid');
    expect(falha(await contas.reconhecer(t)), isA<ContasIndisponiveis>());
    expect(falha(await contas.reconhecer(t)), isA<ContasIndisponiveis>());
    expect(google.buscas, 1);
    google
      ..foraDoAr = false
      ..resposta = '{}';
    relogio.hora = relogio.hora.add(const Duration(seconds: 10));
    expect(falha(await contas.reconhecer(t)), isA<ContasIndisponiveis>());
    google.resposta = null;
    relogio.hora = relogio.hora.add(const Duration(seconds: 10));
    expect(valor(await contas.reconhecer(t)), isNotNull);

    // Com a chave já guardada, segue sem o Google
    google.foraDoAr = true;
    relogio.hora = relogio.hora.add(const Duration(hours: 2));
    expect(valor(await contas.reconhecer(google.token('uid'))), isNotNull);
    expect(log.join('\n'), isNot(anyOf(contains('uid'), contains(t))));
    expect(log, isNotEmpty);
  });

  test('sem contas ligadas, o token é recusado sem culpar a pessoa', () async {
    final autores = AutoresDeTodaParte(
      aparelhos: _Ninguem(),
      vinculos: ComentariosNaMemoria(),
    );
    expect(
      falha(await autores.reconhecer(google.token('uid'))),
      isA<ContasIndisponiveis>(),
    );
    expect(valor(await autores.reconhecer('id.segredo')), isNull);
  });

  test('só liga com o projeto e um segredo de verdade', () {
    Autores? ligar(Map<String, String> ambiente) =>
        criarContas(ambiente, relogio, log.add, google.cliente);
    expect(ligar({}), isNull);
    expect(log, isEmpty);
    expect(ligar({'FIREBASE_PROJECT_ID': projeto}), isNull);
    expect(ligar({'SEGREDO_DE_CONTA': segredoDeConta}), isNull);
    expect(
      ligar({'FIREBASE_PROJECT_ID': projeto, 'SEGREDO_DE_CONTA': 'curto'}),
      isNull,
    );
    expect(log, hasLength(3));
    expect(log.join(), isNot(contains('curto')));
    expect(
      ligar({
        'FIREBASE_PROJECT_ID': projeto,
        'SEGREDO_DE_CONTA': segredoDeConta,
      }),
      isNotNull,
    );
  });
}
