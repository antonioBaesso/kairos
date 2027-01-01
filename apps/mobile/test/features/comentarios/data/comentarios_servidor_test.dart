import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/data/comentarios_servidor.dart';
import 'package:kairos/features/comentarios/data/credencial.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/comentarios/domain/conta_de_quem_comenta.dart';

import '../../../apoio/falsos.dart';

final class _Cofre implements CofreDaCredencial {
  String? dentro;
  bool quebrado = false;
  bool cheio = false;

  @override
  Future<Result<String?>> ler() async => quebrado
      ? const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr))
      : Ok(dentro);

  @override
  Future<bool> guardar(String credencial) async {
    if (cheio) return false;
    dentro = credencial;
    return true;
  }

  @override
  Future<void> apagar() async => dentro = null;
}

/// Cada pedido de token renovado traz outro.
final class _Conta implements ContaDeQuemComenta {
  MotivoSemComentario? motivo;
  bool dentro = true;
  int renovados = 0;

  @override
  Future<Result<String>?> token({bool novo = false}) async {
    if (!dentro) return null;
    if (motivo case final motivo?) return Erro(FalhaComentarios(motivo));
    if (novo) renovados++;
    return Ok('conta$renovados');
  }

  @override
  Future<void> recusada() async => dentro = false;
}

final _json = {
  'id': 'c1',
  'apelido': 'Ana',
  'texto': 'Ótimo 🌙',
  'criadoEm': '2026-12-27T20:00:00.000Z',
  'editadoEm': null,
  'meu': true,
  'oculto': false,
};
const _publico = (apelido: 'Ana', texto: 'Ótimo 🌙');

void main() {
  late _Cofre cofre;
  late List<http.Request> pedidos;
  var novas = 0;

  setUp(() {
    cofre = _Cofre();
    pedidos = [];
    novas = 0;
  });

  ComentariosServidor abrir(
    http.Response Function(http.Request) responder, {
    String api = 'https://api.exemplo.com/kairos',
    ContaDeQuemComenta conta = const NinguemNaConta(),
  }) => ComentariosServidor(
    MockClient((p) async {
      pedidos.add(p);
      return p.url.path.endsWith('/aparelhos')
          ? http.Response(jsonEncode({'credencial': 'segredo${++novas}'}), 201)
          : responder(p);
    }),
    Uri.parse(api),
    cofre,
    RelogioParado(noiteDeDomingo),
    conta,
  );

  http.Response resposta(Object? corpo, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);

  MotivoSemComentario motivo(Result<Object?> r) =>
      ((r as Erro).falha as FalhaComentarios).motivo;

  test('ler não cria identidade; com uma, a pessoa vê qual é o dela', () async {
    final s = abrir(
      (_) => resposta({
        'total': 2,
        'comentarios': [_json],
        'proximo': 'c1',
        'meu': _json,
      }),
    );
    final r = await s.ler('osm-n123');
    final pagina = (r as Ok<PaginaDeComentarios>).valor;
    expect(pagina.total, 2);
    expect(pagina.comentarios.single.texto, 'Ótimo 🌙');
    expect(pagina.meu!.meu, isTrue);
    expect(pagina.proximo, 'c1');
    expect(pagina.lidaEm, noiteDeDomingo);
    expect(
      pedidos.single.url.toString(),
      'https://api.exemplo.com/kairos/v1/lugares/osm/n123/comentarios',
    );
    expect(pedidos.single.headers.containsKey('authorization'), isFalse);

    cofre.dentro = 'segredo';
    await s.ler('tm-a b/c', depoisDe: 'c1');
    expect(
      pedidos.last.url.toString(),
      'https://api.exemplo.com/kairos/v1/lugares/tm/a%20b%2Fc/comentarios'
      '?depois=c1',
    );
    expect(pedidos.last.headers['authorization'], 'Bearer segredo');
    cofre.quebrado = true;
    expect(await s.ler('osm-n123'), isA<Ok<PaginaDeComentarios>>());
  });

  test('publicar cria uma identidade só, e leva a chave do envio', () async {
    final s = abrir((_) => resposta(_json, 201));
    await Future.wait([
      s.publicar('osm-n1', _publico, chave: 'chave1'),
      s.publicar('osm-n2', _publico, chave: 'chave2'),
    ]);
    expect(novas, 1);
    expect(cofre.dentro, 'segredo1');
    final envio = pedidos.last;
    expect(envio.method, 'POST');
    expect(envio.headers['authorization'], 'Bearer segredo1');
    expect(envio.headers['idempotency-key'], 'chave2');
    expect(jsonDecode(envio.body), {'apelido': 'Ana', 'texto': 'Ótimo 🌙'});
  });

  test('editar, apagar e denunciar usam os caminhos da API', () async {
    cofre.dentro = 'segredo';
    final s = abrir(
      (p) => p.method == 'PUT' ? resposta(_json) : http.Response('', 204),
    );
    expect(await s.editar('c1', _publico), isA<Ok<Comentario>>());
    expect(await s.apagar('c1'), isA<Ok<void>>());
    expect(await s.denunciar('c2', MotivoDaDenuncia.spam), isA<Ok<void>>());
    expect(
      [for (final p in pedidos) '${p.method} ${p.url.path}'],
      [
        'PUT /kairos/v1/comentarios/c1',
        'DELETE /kairos/v1/comentarios/c1',
        'POST /kairos/v1/comentarios/c2/denuncias',
      ],
    );
    expect(jsonDecode(pedidos.last.body), {'motivo': 'spam'});
  });

  test('identidade que o servidor não conhece é trocada uma vez', () async {
    cofre.dentro = 'velho';
    final s = abrir(
      (p) => p.headers['authorization'] == 'Bearer velho'
          ? http.Response('', 401)
          : resposta(_json, 201),
    );
    expect(
      await s.publicar('osm-n1', _publico, chave: 'k'),
      isA<Ok<Comentario>>(),
    );
    expect(cofre.dentro, 'segredo1');

    final nunca = abrir((_) => http.Response('', 401));
    final r = await nunca.publicar('osm-n1', _publico, chave: 'k');
    expect(motivo(r), MotivoSemComentario.foraDoAr);
    expect(novas, 2);
  });

  test('sem a identidade de quem escreveu, não edita nem apaga', () async {
    for (final guardada in [null, 'velho']) {
      cofre.dentro = guardada;
      final s = abrir((_) => http.Response('', 401));
      expect(motivo(await s.apagar('c1')), MotivoSemComentario.semDireito);
      expect(
        motivo(await s.editar('c1', _publico)),
        MotivoSemComentario.semDireito,
      );
      expect(cofre.dentro, guardada);
      expect(novas, 0);
    }
  });

  test('cofre que não abre ou não guarda não troca a identidade', () async {
    cofre
      ..dentro = 'segredo'
      ..quebrado = true;
    final s = abrir((_) => resposta(_json, 201));
    final r = await s.publicar('osm-n1', _publico, chave: 'k');
    expect(motivo(r), MotivoSemComentario.foraDoAr);
    expect(pedidos, isEmpty);
    expect(cofre.dentro, 'segredo');

    cofre = _Cofre()..cheio = true;
    final outro = abrir((_) => resposta(_json, 201));
    expect(
      motivo(await outro.publicar('osm-n1', _publico, chave: 'k')),
      MotivoSemComentario.foraDoAr,
    );
    expect(pedidos.single.url.path, endsWith('/aparelhos'));
  });

  test('cada recusa vira um motivo que a pessoa entende', () async {
    cofre.dentro = 'segredo';
    for (final (status, esperado) in const [
      (400, MotivoSemComentario.recusado),
      (401, MotivoSemComentario.semDireito),
      (403, MotivoSemComentario.semDireito),
      (404, MotivoSemComentario.naoExiste),
      (409, MotivoSemComentario.jaComentou),
      (429, MotivoSemComentario.demais),
      (500, MotivoSemComentario.foraDoAr),
      (503, MotivoSemComentario.foraDoAr),
    ]) {
      final s = abrir((_) => http.Response('{}', status));
      expect(motivo(await s.editar('c1', _publico)), esperado);
    }
    final torto = abrir((_) => http.Response('{"total": 1}', 200));
    expect(motivo(await torto.ler('osm-n1')), MotivoSemComentario.foraDoAr);
    final caiu = abrir((_) => throw http.ClientException('sem rede'));
    expect(motivo(await caiu.ler('osm-n1')), MotivoSemComentario.semConexao);
  });

  test('o segredo fica no cofre do sistema', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    const aparelho = CofreDoAparelho();
    expect(await aparelho.ler(), const Ok<String?>(null));
    expect(await aparelho.guardar('segredo'), isTrue);
    expect(await aparelho.ler(), const Ok<String?>('segredo'));
    await aparelho.apagar();
    expect(await aparelho.ler(), const Ok<String?>(null));
  });

  test('uma falha do cofre no Android não apaga o segredo', () async {
    final chamadas = <MethodCall>[];
    const canal = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    final mensageiro =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    FlutterSecureStoragePlatform.instance = MethodChannelFlutterSecureStorage();
    mensageiro.setMockMethodCallHandler(canal, (c) async {
      chamadas.add(c);
      return null;
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(canal, null));
    await const CofreDoAparelho().ler();
    final opcoes = (chamadas.single.arguments as Map)['options'] as Map;
    expect(opcoes['resetOnError'], 'false');
  });

  test('cofre com defeito não derruba o app', () async {
    const aparelho = CofreDoAparelho(_Quebrado());
    expect(await aparelho.ler(), isA<Erro<String?>>());
    expect(await aparelho.guardar('segredo'), isFalse);
    await expectLater(aparelho.apagar(), completes);
  });

  group('com conta', () {
    late _Conta conta;
    setUp(() {
      conta = _Conta();
      cofre.dentro = 'do-aparelho';
    });
    List<String?> provas() => [
      for (final p in pedidos) p.headers['authorization'],
    ];
    final pagina = {
      'total': 0,
      'comentarios': <Object>[],
      'proximo': null,
      'meu': null,
    };

    test('tudo vai pela conta, e o segredo do aparelho fica', () async {
      final s = abrir(
        (p) => p.method == 'GET' ? resposta(pagina) : resposta(_json),
        conta: conta,
      );
      await s.ler('osm-n1');
      await s.publicar('osm-n1', _publico, chave: 'k');
      await s.editar('c1', _publico);
      await s.apagar('c1');
      await s.denunciar('c1', MotivoDaDenuncia.spam);
      expect(provas(), List.filled(5, 'Bearer conta0'));
      expect(cofre.dentro, 'do-aparelho');
      expect(
        pedidos
            .map((p) => '${p.url}${p.body}')
            .where((t) => t.contains('conta')),
        isEmpty,
      );
    });

    test('token recusado é renovado uma vez, e o pedido segue', () async {
      final s = abrir(
        (p) => p.headers['authorization'] == 'Bearer conta1'
            ? resposta(_json)
            : resposta({}, 401),
        conta: conta,
      );
      expect(await s.publicar('osm-n1', _publico, chave: 'k'), isA<Ok>());
      expect(provas(), ['Bearer conta0', 'Bearer conta1']);
      expect({for (final p in pedidos) p.headers['idempotency-key']}, {'k'});
      expect(conta.dentro, isTrue);
    });

    test('recusado de novo, sai da conta e para', () async {
      final s = abrir((_) => resposta({}, 401), conta: conta);
      expect(
        motivo(await s.publicar('osm-n1', _publico, chave: 'k')),
        MotivoSemComentario.sessaoTerminou,
      );
      expect(pedidos, hasLength(2));
      expect(conta.dentro, isFalse);
      // Não escreve pelo aparelho sem a pessoa saber
      expect(cofre.dentro, 'do-aparelho');
    });

    test('ao ler, a sessão vencida não esconde os comentários', () async {
      final s = abrir(
        (p) => p.headers['authorization'] == null
            ? resposta(pagina)
            : resposta({}, 401),
        conta: conta,
      );
      expect(await s.ler('osm-n1'), isA<Ok>());
      expect(provas(), ['Bearer conta0', 'Bearer conta1', null]);
    });

    test('contas desligadas no servidor: lê, mas não escreve', () async {
      final s = abrir(
        (p) => p.headers['authorization'] == null
            ? resposta(pagina)
            : resposta({}, 503),
        conta: conta,
      );
      expect(await s.ler('osm-n1'), isA<Ok>());
      expect(motivo(await s.apagar('c1')), MotivoSemComentario.foraDoAr);
      expect(conta.dentro, isTrue);
    });

    test('sem conexão para o token, nada sai em nome do aparelho', () async {
      conta.motivo = MotivoSemComentario.semConexao;
      final s = abrir((_) => resposta(_json), conta: conta);
      expect(
        motivo(await s.publicar('osm-n1', _publico, chave: 'k')),
        MotivoSemComentario.semConexao,
      );
      expect(motivo(await s.ler('osm-n1')), MotivoSemComentario.semConexao);
      expect(pedidos, isEmpty);
      expect(conta.dentro, isTrue);
    });
  });
}

final class _Quebrado implements FlutterSecureStorage {
  const _Quebrado();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'cofre');
}
