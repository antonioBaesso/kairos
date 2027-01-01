import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/data/comentarios_demonstracao.dart';
import 'package:kairos/features/comentarios/data/comentarios_no_aparelho.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/comentarios.dart';
import '../../../apoio/falsos.dart';

final class _Quebradas extends InMemorySharedPreferencesAsync {
  _Quebradas() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'disco');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'disco');
}

PaginaDeComentarios _pagina(List<Comentario> comentarios) =>
    PaginaDeComentarios(
      total: comentarios.length,
      comentarios: comentarios,
      lidaEm: noiteDeDomingo,
      proximo: 'x',
      meus: [
        comentario('meu', meu: true, oculto: true),
        comentario('outro', meu: true),
      ],
    );

void main() {
  void usar(SharedPreferencesAsyncPlatform p) =>
      SharedPreferencesAsyncPlatform.instance = p;
  ComentariosNoAparelho abrir() =>
      ComentariosNoAparelho(SharedPreferencesAsync());
  ComentariosDemonstracao demonstracao() => ComentariosDemonstracao(
    SharedPreferencesAsync(),
    RelogioParado(noiteDeDomingo),
  );
  T valor<T>(Result<T> r) => (r as Ok<T>).valor;

  setUp(() => usar(InMemorySharedPreferencesAsync.empty()));

  test('ao reabrir, a última leitura e o apelido continuam lá', () async {
    expect(await abrir().ler('osm-n1'), isNull);
    expect(await abrir().apelido(), isNull);
    await abrir().guardar(
      'osm-n1',
      _pagina([comentario('a', texto: 'Bom "demais" 🌳')]),
    );
    await abrir().guardarApelido('Ana');
    final lida = (await abrir().ler('osm-n1'))!;
    expect(lida.comentarios.single.texto, 'Bom "demais" 🌳');
    expect(lida.lidaEm, noiteDeDomingo);
    expect(lida.meu!.oculto, isTrue);
    expect(lida.meus.last.id, 'outro');
    expect(lida.proximo, isNull);
    expect(await abrir().apelido(), 'Ana');
  });

  test('guarda uma parte de cada lugar, e só os últimos', () async {
    final aparelho = abrir();
    await aparelho.guardar(
      'l0',
      _pagina([for (var i = 0; i < 50; i++) comentario('$i')]),
    );
    expect((await aparelho.ler('l0'))!.comentarios, hasLength(20));
    await Future.wait([
      for (var i = 1; i <= 30; i++) aparelho.guardar('l$i', _pagina([])),
    ]);
    expect(await aparelho.ler('l0'), isNull);
    expect(await aparelho.ler('l1'), isNotNull);
    expect(await aparelho.ler('l30'), isNotNull);
  });

  test('dado estragado ou disco com defeito não derruba o app', () async {
    await SharedPreferencesAsync().setString('comentarios_lidos', '{"l":[');
    expect(await abrir().ler('l'), isNull);
    await SharedPreferencesAsync().setString(
      'comentarios_lidos',
      '{"l":{"lidaEm":"ontem"},"m":{"lidaEm":"2026-12-27"}}',
    );
    expect(await abrir().ler('l'), isNull);
    expect(await abrir().ler('m'), isNull);
    usar(_Quebradas());
    await abrir().guardar('l', _pagina([]));
    await abrir().guardarApelido('Ana');
    expect(await abrir().ler('l'), isNull);
    expect(await abrir().apelido(), isNull);
    expect(
      await demonstracao().publicar('l', (apelido: 'A', texto: 'B'), chave: ''),
      isA<Erro<Comentario>>(),
    );
  });

  test('a demonstração guarda só no aparelho, e faz tudo', () async {
    final exemplo = valor(await demonstracao().ler('demo-bar-do-patio'));
    expect(exemplo.total, 2);
    const publico = (apelido: ' Ana ', texto: ' Oi ');
    final meu = valor(
      await demonstracao().publicar('demo-x', publico, chave: 'k'),
    );
    valor(await demonstracao().publicar('demo-x', publico, chave: 'k'));
    var pagina = valor(await demonstracao().ler('demo-x'));
    expect(pagina.total, 1);
    expect((pagina.meu!.apelido, pagina.meu!.texto), ('Ana', 'Oi'));
    valor(
      await demonstracao().editar(meu.id, (apelido: 'Ana', texto: 'Mudei')),
    );
    pagina = valor(await demonstracao().ler('demo-x'));
    expect(pagina.meu!.texto, 'Mudei');
    expect(pagina.meu!.editadoEm, noiteDeDomingo);
    valor(await demonstracao().denunciar('e', MotivoDaDenuncia.outro));
    valor(await demonstracao().apagar(meu.id));
    expect(valor(await demonstracao().ler('demo-x')).total, 0);
    expect(
      await demonstracao().editar(meu.id, publico),
      isA<Erro<Comentario>>(),
    );
  });
}
