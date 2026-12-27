import 'package:server/application/ganchos.dart';
import 'package:server/core/idioma.dart';
import 'package:server/http/intermediarios.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  test('a primeira língua conhecida vale; sem nenhuma, inglês', () {
    for (final (aceitas, esperada) in [
      (null, Idioma.ingles),
      ('ja', Idioma.ingles),
      ('en-US,pt;q=0.8', Idioma.ingles),
      ('pt-BR', Idioma.portugues),
      ('fr, PT;q=0.9, en;q=0.5', Idioma.portugues),
    ]) {
      expect(Idioma.ler(aceitas), esperada, reason: aceitas);
    }
  });

  test('pedidos ao mesmo tempo não misturam as línguas', () async {
    Future<String> responder() async {
      await Future<void>.delayed(Duration.zero);
      return tr('Hi', 'Oi');
    }

    expect(
      await Future.wait([
        for (final i in [Idioma.portugues, Idioma.ingles])
          comIdioma(i, responder),
      ]),
      ['Oi', 'Hi'],
    );
  });

  test('a resposta segue o cabeçalho do pedido', () async {
    final handler = naLinguaDoPedido((_) async => Response.ok(tr('Hi', 'Oi')));
    Future<String> pedir(String lingua) async => (await handler(
      Request(
        'GET',
        Uri.parse('http://teste/'),
        headers: {'accept-language': lingua},
      ),
    )).readAsString();
    expect(await pedir('pt-BR'), 'Oi');
    expect(await pedir('en'), 'Hi');
  });

  test('o que é sensível em inglês também pede o sim da pessoa', () {
    for (final (texto, sensivel) in [
      ('likes gay bars', true),
      ('goes to church', true),
      ('is allergic to nuts', true),
      ('uses a wheelchair', true),
      ('likes sushi', false),
      ('loves live samba', false),
    ]) {
      final guardado = antesDeGuardar([
        (texto: texto, sensivel: false),
      ], const []).single;
      expect(guardado.sensivel, sensivel, reason: texto);
    }
  });
}
