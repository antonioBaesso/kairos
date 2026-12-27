import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/data/assistente_servidor.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

/// Os exemplos de `docs/API.md`: app e servidor seguem o mesmo contrato.
final _exemplos = [
  for (final m in RegExp(
    r'```json\s*(\{.*?\})\s*```',
    dotAll: true,
  ).allMatches(File('../../docs/API.md').readAsStringSync()))
    jsonDecode(m[1]!) as Map<String, Object?>,
];

PontoInteresse lugar(String id, [double norte = 0]) => PontoInteresse(
  id: id,
  nome: id,
  categoria: Categoria.bar,
  local: Coordenada(ondeEstou.lat + norte, ondeEstou.lng),
);

void main() {
  Future<Result<Resposta>> perguntar(
    MockClientHandler responder, {
    List<PontoInteresse>? lugares,
  }) =>
      AssistenteServidor(
        MockClient(responder),
        Uri.parse('https://api.exemplo.com/kairos'),
      ).responder(
        'O que fazer hoje à noite?',
        Contexto(
          centro: ondeEstou,
          agora: noiteDeDomingo,
          lugares:
              lugares ??
              [lugar('demo-cine-aurora', 0.01), lugar('demo-bar-do-patio')],
        ),
      );
  http.Response json(Object corpo, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);

  test('pede e lê como na documentação', () async {
    late http.Request pedido;
    final r = await perguntar((p) async {
      pedido = p;
      return json(_exemplos[3]);
    });
    expect('${pedido.url}', 'https://api.exemplo.com/kairos/v1/assistente');
    final corpo = jsonDecode(pedido.body) as Map<String, Object?>;
    expect(corpo.keys, _exemplos[2].keys);
    expect(corpo['mensagem'], _exemplos[2]['mensagem']);
    expect(corpo['ids'], _exemplos[2]['ids']);
    expect(corpo['hora'], matches(r'^2026-12-2\dT\d\d:\d\d:00[+-]\d\d:\d\d$'));
    expect(DateTime.parse(corpo['hora']! as String), noiteDeDomingo);

    final resposta = (r as Ok<Resposta>).valor;
    expect(resposta.basica, isFalse);
    expect(resposta.texto, _exemplos[3]['texto']);
    expect(resposta.sugestoes.single.lugar.id, 'demo-bar-do-patio');
    expect(resposta.sugestoes.single.motivo, 'Jazz no pátio até as 22:00.');
  });

  test('manda só os 200 mais próximos', () async {
    late List<Object?> ids;
    await perguntar((p) async {
      ids = (jsonDecode(p.body) as Map)['ids'] as List<Object?>;
      return json({'modo': 'basico'});
    }, lugares: [for (var i = 250; i > 0; i--) lugar('$i', i / 10000)]);
    expect(ids, hasLength(200));
    expect(ids.first, '1');
  });

  test('servidor sem chave: usa as regras locais e diz que é básico', () async {
    final r = await perguntar((_) async => json({'modo': 'basico'}));
    final resposta = (r as Ok<Resposta>).valor;
    expect(resposta.basica, isTrue);
    expect(resposta.sugestoes, isNotEmpty);
  });

  test('sugestão de lugar que não está no mapa é descartada', () async {
    final r = await perguntar(
      (_) async => json({
        'modo': 'ia',
        'texto': 'x',
        'sugestoes': [
          {'id': 'outro', 'motivo': 'm'},
        ],
      }),
    );
    expect((r as Ok<Resposta>).valor.sugestoes, isEmpty);
  });

  for (final (nome, responder, mensagem)
      in <(String, MockClientHandler, String)>[
        ('limite', (_) async => json({}, 429), 'Muitas perguntas'),
        ('fora do ar', (_) async => json({}, 503), 'não conseguiu'),
        ('formato', (_) async => json({'modo': 'novo'}), 'estranho'),
        ('HTML', (_) async => http.Response('<html>', 200), 'estranho'),
        ('rede', (_) async => throw http.ClientException('x'), 'Sem conexão'),
      ]) {
    test('falha de $nome vira mensagem', () async {
      final r = await perguntar(responder);
      expect((r as Erro<Resposta>).falha.mensagem, contains(mensagem));
    });
  }
}
