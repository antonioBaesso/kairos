import 'package:server/core/result.dart';
import 'package:server/domain/comentario.dart';
import 'package:server/domain/texto_publico.dart';
import 'package:test/test.dart';

import 'apoio/comentarios_na_memoria.dart';
import 'apoio/contrato_comentarios.dart';

void main() {
  group('na memória', () {
    contratoDosComentarios(() async => ComentariosNaMemoria());
  });

  test('só lugares das fontes reais', () {
    for (final (fonte, id) in [
      ('osm', 'n123'),
      ('osm', 'w1'),
      ('tm', 'G5vYZ9sXa'),
    ]) {
      expect(LugarComentado.ler(fonte, id), isA<Ok<LugarComentado>>());
    }
    for (final (fonte, id) in [
      ('demo', 'bar-do-patio'),
      ('osm', 'bar'),
      ('osm', "n1' OR 1=1"),
      ('tm', 'a b'),
      ('', ''),
    ]) {
      expect(falha(LugarComentado.ler(fonte, id)), isA<PedidoInvalido>());
    }
  });

  group('o texto público', () {
    Result<TextoPublico> ler(Object? texto, [Object? apelido = 'Ana']) =>
        lerTextoPublico(apelido, texto);

    test('aceita texto comum', () {
      for (final t in [
        'a',
        'Amei. Voltarei',
        'Amei.Voltarei com certeza',
        'nota 9.5 <3',
        'de 10 < 20 e > 5',
        'R\$ 30,00 p/ 2 pessoas',
        'Abre às 19.00',
        '👨‍👩‍👧 ótimo',
        'a' * 500,
        '🎉' * 500,
      ]) {
        expect(valor(ler(t)).texto, t);
      }
      expect(valor(ler(' oi\r\n\r\n\r\n\r\ntudo ', '  Ana   Lu ')), (
        apelido: 'Ana Lu',
        texto: 'oi\n\ntudo',
      ));
    });

    test('recusa vazio, longo, HTML e endereços, também no apelido', () {
      for (final t in [
        null,
        3,
        '',
        '   ',
        '\u200b\u200b',
        '\u200d',
        'a' * 501,
        '<b>oi</b>',
        '<script>alert(1)',
        '< img src=x onerror=y>',
        '<!-- a -->',
        'veja https://exemplo.com',
        'veja www.exemplo',
        'veja EXEMPLO.COM.BR',
        'exemplo\u200b.com',
        'bit.ly/abc',
        'abre em x.zz/abc',
        'javascript://a',
      ]) {
        expect(falha(ler(t)), isA<PedidoInvalido>(), reason: '$t');
      }
      for (final a in [null, 'a', 'a' * 31, 'ana.com', '<b>Ana']) {
        expect(falha(ler('oi', a)), isA<PedidoInvalido>(), reason: '$a');
      }
    });

    test('tira o que não se vê', () {
      expect(valor(ler('o\u202ei\u0007')).texto, 'oi');
    });
  });
}
