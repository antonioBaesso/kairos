import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/idioma.dart';
import '../core/log.dart';
import '../core/result.dart';
import '../core/texto.dart';
import '../domain/assistente.dart';
import '../domain/planejador.dart';
import 'pedido_externo.dart';
import 'regras_das_etapas.dart';
import 'texto_externo.dart';

/// Instruções do modelo, lidas de `skills/`.
typedef Skills = ({String entender, String ajustar, String montar});

/// Entende pedidos e escolhe lugares com um modelo aberto, na Groq.
///
/// O log recebe só o motivo da falha: nem chave, nem mensagem, nem resposta.
final class PlanejadorGroq implements Planejador {
  const PlanejadorGroq({
    required http.Client cliente,
    required String chave,
    required this.modelo,
    required this.skills,
    required this.registrar,
    this.prazo = const Duration(seconds: 20),
  }) : _cliente = cliente,
       _chave = chave;

  final http.Client _cliente;
  final String _chave;
  final String modelo;
  final Skills skills;
  final Registrar registrar;
  final Duration prazo;

  static final _endereco = Uri.https(
    'api.groq.com',
    '/openai/v1/chat/completions',
  );

  @override
  Future<Result<Entendido?>> entender(PedidoDePlano p) => _pedir(
    [skills.entender, if (p.temRoteiro) skills.ajustar].join('\n\n'),
    {
      'idioma': idiomaAtual.paraOModelo,
      'pedido': p.mensagem,
      'agora': _local(p.momento),
      'diaDaSemana': _dias[_mover(p.momento).weekday - 1],
      'gostos': p.gostos,
      'transporte': p.transporte?.codigo,
      'conversa': _conversa(p),
    },
    'pedido',
    _formatoDoPedido,
    (json) => _lerEntendido(json, p.momento, p.mensagem),
  );

  @override
  Future<Result<Montagem?>> montar(
    PedidoDePlano p,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
  ) => _pedir(
    skills.montar,
    {
      'idioma': idiomaAtual.paraOModelo,
      'pedido': p.mensagem,
      'gostos': p.gostos,
      'conversa': _conversa(p),
      'etapas': [
        for (final (i, e) in etapas.indexed)
          {
            'etapa': i,
            'tipo': e.tipo.name,
            'periodo': _periodo(e.chegada, p.momento.fusoMinutos),
            'procura': [...e.palavras, if (e.lgbt && p.falouDeLgbt) 'LGBT'],
            'lugares': [
              for (final c in candidatos[i])
                {
                  'id': c.ponto.id,
                  'nome': textoExterno(c.ponto.nome, maximo: 60),
                  'km': double.parse((c.metros / 1000).toStringAsFixed(1)),
                  'combina': c.combina,
                  if (detalheVisivel(c.detalhe, lgbt: e.lgbt && p.falouDeLgbt)
                      case final detalhe when detalhe.isNotEmpty)
                    'detalhe': detalhe,
                  'horario': c.ponto.horario == null
                      ? 'não informado'
                      : 'aberto na hora',
                },
            ],
          },
      ],
    },
    'roteiro',
    _formatoDoRoteiro,
    _lerMontagem,
  );

  static List<Map<String, String>> _conversa(PedidoDePlano p) => [
    for (final f in p.conversa)
      {'de': f.daPessoa ? 'pessoa' : 'assistente', 'texto': f.texto},
  ];

  Future<Result<T?>> _pedir<T extends Object>(
    String instrucoes,
    Map<String, Object?> dados,
    String nome,
    Map<String, Object?> formato,
    T Function(Object? json) ler,
  ) async {
    try {
      Future<http.Response> enviar() => pedirForaComPrazo(
        _cliente,
        'POST',
        _endereco,
        prazo: prazo,
        autorizacao: 'Bearer $_chave',
        json: {
          'model': modelo,
          'messages': [
            {'role': 'system', 'content': instrucoes},
            {'role': 'user', 'content': jsonEncode(dados)},
          ],
          // Conta também o raciocínio, e a cota gratuita é por minuto
          'max_completion_tokens': 3000,
          'reasoning_effort': 'low',
          'response_format': {
            'type': 'json_schema',
            'json_schema': {'name': nome, 'strict': true, 'schema': formato},
          },
        },
      );
      var r = await enviar();
      // A resposta saiu fora do formato: costuma dar certo na segunda vez
      if (r.statusCode == 400 && _erro(r) == 'json_validate_failed') {
        registrar('Groq: resposta inválida, nova tentativa');
        r = await enviar();
      }
      if (r.statusCode == 429) {
        // A do dia só volta horas depois; a do minuto, logo
        final doDia = utf8
            .decode(r.bodyBytes, allowMalformed: true)
            .contains('per day');
        registrar('Groq: cota ${doDia ? 'do dia ' : ''}esgotada');
        return const Ok(null);
      }
      if (r.statusCode != 200) {
        return _falhou(['status ${r.statusCode}', ?_erro(r)].join(' '));
      }
      if (jsonDecode(utf8.decode(r.bodyBytes)) case {
        'choices': [
          {
            'finish_reason': 'stop',
            'message': {'content': final String conteudo},
          },
          ...,
        ],
      }) {
        return Ok(ler(jsonDecode(conteudo)));
      }
      return _falhou('resposta incompleta');
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  /// O código do erro ou, se o defeito é do nosso formato, qual é. O resto da
  /// mensagem pode repetir o que a pessoa escreveu e fica fora do log.
  static String? _erro(http.Response r) {
    try {
      if (jsonDecode(utf8.decode(r.bodyBytes)) case {
        'error': final Map<String, Object?> erro,
      }) {
        final mensagem = textoExterno(erro['message'], maximo: 200) ?? '';
        if (mensagem.toLowerCase().startsWith('invalid json schema')) {
          return mensagem;
        }
        final codigo = erro['code'] ?? erro['type'];
        if (codigo is String && RegExp(r'^[a-z_]{1,40}$').hasMatch(codigo)) {
          return codigo;
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static Entendido _lerEntendido(Object? json, Momento agora, String mensagem) {
    if (json case {
      'acao': final String acao,
      'texto': final String texto,
      'opcoes': final List<Object?> opcoes,
      'dia': final String dia,
      'etapas': final List<Object?> etapas,
      'aprendido': final List<Object?> aprendido,
      'transporte': final String transporte,
    }) {
      return Entendido(
        acao:
            Acao.values.asNameMap()[acao] ??
            (throw const FormatException('acao')),
        texto: textoExterno(texto, maximo: 500) ?? '',
        opcoes: [for (final o in opcoes.take(4)) ?textoExterno(o, maximo: 60)],
        etapas: _lerEtapas(etapas, dia, agora, mensagem),
        aprendidos: [
          for (final a in aprendido)
            if (a case {
              'texto': final String texto,
              'sensivel': final bool sensivel,
            })
              (texto: texto, sensivel: sensivel),
        ],
        transporte: Transporte.ler(transporte),
      );
    }
    throw const FormatException('pedido');
  }

  static List<Etapa> _lerEtapas(
    List<Object?> json,
    String dia,
    Momento m,
    String mensagem,
  ) {
    final hoje = _mover(m);
    final meiaNoite = DateTime.utc(hoje.year, hoje.month, hoje.day);
    final pedido = DateTime.tryParse('${dia}T00:00:00Z');
    var dias = pedido?.difference(meiaNoite).inDays ?? 0;
    // De madrugada, o modelo às vezes chama de amanhã o dia que já começou
    if (dias == 0 && _amanha.hasMatch(simplificar(mensagem))) dias = 1;
    var data = meiaNoite.add(Duration(days: dias < 0 || dias > 7 ? 0 : dias));
    DateTime? anterior;
    final etapas = <Etapa>[];
    for (final e in json.take(4)) {
      if (e case {
        'tipo': final String tipo,
        'palavras': final List<Object?> palavras,
        'lgbt': final bool lgbt,
        'chegada': final String chegada,
        'minutos': final int minutos,
        'manter': final String manter,
      }) {
        final hora = RegExp(r'^(\d\d?):(\d\d)$').firstMatch(chegada);
        final conhecido = TipoEtapa.values.asNameMap()[tipo];
        if (hora == null || conhecido == null) continue;
        DateTime em() => data.add(
          Duration(hours: int.parse(hora[1]!), minutes: int.parse(hora[2]!)),
        );
        // "00:30" depois de "22:00" já é o dia seguinte
        if (anterior != null && em().isBefore(anterior)) {
          data = data.add(const Duration(days: 1));
        }
        anterior = em();
        etapas.add(
          Etapa(
            tipo: conhecido,
            chegada: anterior.subtract(Duration(minutes: m.fusoMinutos)),
            minutos: minutos.clamp(30, 300),
            palavras: palavras.whereType<String>().toList(),
            lgbt: lgbt,
            manter: textoExterno(manter),
          ),
        );
      }
    }
    return etapas;
  }

  static Montagem _lerMontagem(Object? json) {
    if (json case {
      'texto': final String texto,
      'escolhas': final List<Object?> escolhas,
    }) {
      return (
        texto: textoExterno(texto, maximo: 500) ?? '',
        escolhas: [
          for (final e in escolhas)
            if (e case {
              'etapa': final int etapa,
              'id': final String id,
              'motivo': final String motivo,
            })
              (
                etapa: etapa,
                id: id,
                motivo: textoExterno(motivo, maximo: 200) ?? '',
              ),
        ],
      );
    }
    throw const FormatException('roteiro');
  }

  Erro<T> _falhou<T>(String motivo) {
    registrar('Groq: $motivo');
    return const Erro(
      AssistenteIndisponivel('o assistente não conseguiu responder agora'),
    );
  }
}

DateTime _mover(Momento m) =>
    m.instante.toUtc().add(Duration(minutes: m.fusoMinutos));

/// "2026-12-27T20:30", na hora da pessoa.
String _local(Momento m) => _mover(m).toIso8601String().substring(0, 16);

final _amanha = RegExp(
  r'(?<!\b(do|depois de) )\bamanha\b|(?<!\bday after )\btomorrow\b',
);

String _periodo(DateTime chegada, int fuso) =>
    switch (chegada.toUtc().add(Duration(minutes: fuso)).hour) {
      < 5 => 'madrugada',
      < 11 => 'manhã',
      < 15 => 'hora do almoço',
      < 18 => 'tarde',
      _ => 'noite',
    };

const _dias = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

const _textoLivre = {'type': 'string'};

/// No modo estrito, todo campo é obrigatório e nenhum outro é aceito.
Map<String, Object?> _objeto(Map<String, Object?> campos) => {
  'type': 'object',
  'additionalProperties': false,
  'required': campos.keys.toList(),
  'properties': campos,
};

Map<String, Object?> _lista(Map<String, Object?> item) => {
  'type': 'array',
  'items': item,
};

final _formatoDoPedido = _objeto({
  'acao': {
    'type': 'string',
    'enum': [for (final a in Acao.values) a.name],
  },
  'texto': _textoLivre,
  'opcoes': _lista(_textoLivre),
  'dia': _textoLivre,
  'etapas': _lista(
    _objeto({
      'tipo': {
        'type': 'string',
        'enum': [for (final t in TipoEtapa.values) t.name],
      },
      'palavras': _lista(_textoLivre),
      'lgbt': {'type': 'boolean'},
      'chegada': _textoLivre,
      'minutos': {'type': 'integer'},
      'manter': _textoLivre,
    }),
  ),
  'aprendido': _lista(
    _objeto({
      'texto': _textoLivre,
      'sensivel': {'type': 'boolean'},
    }),
  ),
  'transporte': {
    'type': 'string',
    // Nulo dentro de `enum` não consta do que o modo estrito aceita
    'enum': [for (final t in Transporte.values) t.codigo, 'nao_disse'],
  },
});

final _formatoDoRoteiro = _objeto({
  'texto': _textoLivre,
  'escolhas': _lista(
    _objeto({
      'etapa': {'type': 'integer'},
      'id': _textoLivre,
      'motivo': _textoLivre,
    }),
  ),
});
