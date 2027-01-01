import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/data/credencial.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/servidor_de_comentarios.dart';

void main() {
  late ServidorDeComentarios servidor;
  setUp(() => servidor = ServidorDeComentarios());

  test('ler não cria identidade; com uma, a pessoa vê qual é o dela', () async {
    final s = servidor.abrir(
      (_) => resposta({
        'total': 2,
        'comentarios': [comentarioNoJson],
        'proximo': 'c1',
        'meu': comentarioNoJson,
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
      servidor.pedidos.single.url.toString(),
      'https://api.exemplo.com/kairos/v1/lugares/osm/n123/comentarios',
    );
    expect(
      servidor.pedidos.single.headers.containsKey('authorization'),
      isFalse,
    );

    servidor.cofre.dentro = 'segredo';
    await s.ler('tm-a b/c', depoisDe: 'c1');
    expect(
      servidor.pedidos.last.url.toString(),
      'https://api.exemplo.com/kairos/v1/lugares/tm/a%20b%2Fc/comentarios'
      '?depois=c1',
    );
    expect(servidor.pedidos.last.headers['authorization'], 'Bearer segredo');
    servidor.cofre.quebrado = true;
    expect(await s.ler('osm-n123'), isA<Ok<PaginaDeComentarios>>());
  });

  test('publicar cria uma identidade só, e leva a chave do envio', () async {
    final s = servidor.abrir((_) => resposta(comentarioNoJson, 201));
    await Future.wait([
      s.publicar('osm-n1', textoPublico, chave: 'chave1'),
      s.publicar('osm-n2', textoPublico, chave: 'chave2'),
    ]);
    expect(servidor.novas, 1);
    expect(servidor.cofre.dentro, 'segredo1');
    final envio = servidor.pedidos.last;
    expect(envio.method, 'POST');
    expect(envio.headers['authorization'], 'Bearer segredo1');
    expect(envio.headers['idempotency-key'], 'chave2');
    expect(jsonDecode(envio.body), {'apelido': 'Ana', 'texto': 'Ótimo 🌙'});
  });

  test('editar, apagar e denunciar usam os caminhos da API', () async {
    servidor.cofre.dentro = 'segredo';
    final s = servidor.abrir(
      (p) => p.method == 'PUT'
          ? resposta(comentarioNoJson)
          : http.Response('', 204),
    );
    expect(await s.editar('c1', textoPublico), isA<Ok<Comentario>>());
    expect(await s.apagar('c1'), isA<Ok<void>>());
    expect(await s.denunciar('c2', MotivoDaDenuncia.spam), isA<Ok<void>>());
    expect(
      [for (final p in servidor.pedidos) '${p.method} ${p.url.path}'],
      [
        'PUT /kairos/v1/comentarios/c1',
        'DELETE /kairos/v1/comentarios/c1',
        'POST /kairos/v1/comentarios/c2/denuncias',
      ],
    );
    expect(jsonDecode(servidor.pedidos.last.body), {'motivo': 'spam'});
  });

  test('identidade que o servidor não conhece é trocada uma vez', () async {
    servidor.cofre.dentro = 'velho';
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == 'Bearer velho'
          ? http.Response('', 401)
          : resposta(comentarioNoJson, 201),
    );
    expect(
      await s.publicar('osm-n1', textoPublico, chave: 'k'),
      isA<Ok<Comentario>>(),
    );
    expect(servidor.cofre.dentro, 'segredo1');

    final nunca = servidor.abrir((_) => http.Response('', 401));
    final r = await nunca.publicar('osm-n1', textoPublico, chave: 'k');
    expect(motivo(r), MotivoSemComentario.foraDoAr);
    expect(servidor.novas, 2);
  });

  test('sem a identidade de quem escreveu, não edita nem apaga', () async {
    for (final guardada in [null, 'velho']) {
      servidor.cofre.dentro = guardada;
      final s = servidor.abrir((_) => http.Response('', 401));
      expect(motivo(await s.apagar('c1')), MotivoSemComentario.semDireito);
      expect(
        motivo(await s.editar('c1', textoPublico)),
        MotivoSemComentario.semDireito,
      );
      expect(servidor.cofre.dentro, guardada);
      expect(servidor.novas, 0);
    }
  });

  test('cofre que não abre ou não guarda não troca a identidade', () async {
    servidor.cofre
      ..dentro = 'segredo'
      ..quebrado = true;
    final s = servidor.abrir((_) => resposta(comentarioNoJson, 201));
    final r = await s.publicar('osm-n1', textoPublico, chave: 'k');
    expect(motivo(r), MotivoSemComentario.foraDoAr);
    expect(servidor.pedidos, isEmpty);
    expect(servidor.cofre.dentro, 'segredo');

    servidor.cofre = CofreFalso()..cheio = true;
    final outro = servidor.abrir((_) => resposta(comentarioNoJson, 201));
    expect(
      motivo(await outro.publicar('osm-n1', textoPublico, chave: 'k')),
      MotivoSemComentario.foraDoAr,
    );
    expect(servidor.pedidos.single.url.path, endsWith('/aparelhos'));
  });

  test('cada recusa vira um motivo que a pessoa entende', () async {
    servidor.cofre.dentro = 'segredo';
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
      final s = servidor.abrir((_) => http.Response('{}', status));
      expect(motivo(await s.editar('c1', textoPublico)), esperado);
    }
    final torto = servidor.abrir((_) => http.Response('{"total": 1}', 200));
    expect(motivo(await torto.ler('osm-n1')), MotivoSemComentario.foraDoAr);
    final caiu = servidor.abrir((_) => throw http.ClientException('sem rede'));
    expect(motivo(await caiu.ler('osm-n1')), MotivoSemComentario.semConexao);
  });

  test('o segredo fica no servidor.cofre do sistema', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    const aparelho = CofreDoAparelho();
    expect(await aparelho.ler(), const Ok<String?>(null));
    expect(await aparelho.guardar('segredo'), isTrue);
    expect(await aparelho.ler(), const Ok<String?>('segredo'));
    await aparelho.apagar();
    expect(await aparelho.ler(), const Ok<String?>(null));
  });

  test('uma falha do servidor.cofre no Android não apaga o segredo', () async {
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
}

final class _Quebrado implements FlutterSecureStorage {
  const _Quebrado();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'cofre');
}
