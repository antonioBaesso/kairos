import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/pedido_http.dart';
import 'package:kairos/core/result.dart';

import '../domain/coordenada.dart';
import '../domain/lugares_proximos.dart';
import 'lugares_dto.dart';
import 'sse.dart';

/// Busca e acompanha os lugares no servidor do Kairos.
final class LugaresServidor implements RepositorioLugares {
  const LugaresServidor(this._cliente, this._api);

  final http.Client _cliente;
  final Uri _api;

  /// Hospedagem gratuita dorme sem uso e leva cerca de um minuto para acordar.
  static const _esperaAcordar = Duration(seconds: 75);
  static const _espera = Duration(seconds: 10);

  /// O servidor dá sinal a cada 15 s; sem três deles, a conexão morreu.
  static const _silencio = Duration(seconds: 45);

  @override
  Future<Result<LugaresProximos>> buscar(
    Coordenada centro, {
    int? metros,
    int? alemDe,
  }) async {
    try {
      final r = await pedirComPrazo(
        _cliente,
        'GET',
        _endereco('pontos', centro, {
          if (metros != null) 'raio': '$metros',
          if (alemDe != null) 'alemDe': '$alemDe',
        }),
        prazo: _espera,
      );
      return r.statusCode == 200
          ? Ok(lerLugares(jsonDecode(utf8.decode(r.bodyBytes))))
          : Erro(_falhaDoStatus(r.statusCode));
    } on Exception catch (e) {
      return Erro(_falhaDe(e));
    }
  }

  @override
  Stream<Result<NovidadeLugares>> acompanhar(Coordenada centro) =>
      Stream.multi((saida) {
        StreamSubscription<EventoSse>? escuta;
        final desistir = Completer<void>();
        // Fecha o soquete mesmo que a resposta ainda não tenha chegado
        void encerrar() {
          if (!desistir.isCompleted) desistir.complete();
          escuta?.cancel();
        }

        void falhar(Object erro) {
          if (erro is! Exception) throw erro;
          encerrar();
          saida
            ..add(Erro(_falhaDe(erro)))
            ..close();
        }

        Future<void> abrir() async {
          try {
            final pedido = http.AbortableRequest(
              'GET',
              _endereco('pontos/stream', centro),
              abortTrigger: desistir.future,
            );
            pedido.headers['accept'] = 'text/event-stream';
            pedido.headers['accept-language'] = idiomaAtual.codigo;
            final r = await _cliente.send(pedido).timeout(_esperaAcordar);
            if (!saida.hasListener) return;
            if (r.statusCode != 200) {
              encerrar();
              saida.add(Erro(_falhaDoStatus(r.statusCode)));
              await saida.close();
              return;
            }
            escuta = lerSse(r.stream)
                .timeout(_silencio)
                .listen(
                  (evento) {
                    try {
                      if (_ler(evento) case final novidade?) {
                        saida.add(Ok(novidade));
                      }
                    } on FormatException catch (e) {
                      falhar(e);
                    }
                  },
                  onError: falhar,
                  onDone: saida.close,
                );
          } on Exception catch (e) {
            if (saida.hasListener) falhar(e);
          }
        }

        saida.onCancel = encerrar;
        abrir();
      });

  Uri _endereco(
    String recurso,
    Coordenada centro, [
    Map<String, String> mais = const {},
  ]) {
    final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
    return _api.replace(
      path: '${base}v1/$recurso',
      queryParameters: {
        'lat': '${centro.lat}',
        'lng': '${centro.lng}',
        ...mais,
      },
    );
  }

  /// Nulo para eventos que esta versão do app não conhece.
  static NovidadeLugares? _ler(EventoSse evento) => switch (evento.nome) {
    null => const NadaMudou(),
    'completo' => ListaCompleta(lerLugares(jsonDecode(evento.dados))),
    'mudanca' => lerMudanca(jsonDecode(evento.dados)),
    _ => null,
  };

  static FalhaLugares _falhaDoStatus(int status) => FalhaLugares(
    status == 429
        ? tr(
            'Too many requests in a row. Wait a moment.',
            'Muitos pedidos seguidos. Espere um pouco.',
          )
        : tr(
            'The places service is down right now.',
            'O serviço de lugares está fora do ar agora.',
          ),
  );

  static FalhaLugares _falhaDe(Exception erro) => FalhaLugares(switch (erro) {
    TimeoutException() => tr(
      'The connection took too long.',
      'A conexão demorou demais.',
    ),
    FormatException() => tr(
      'The places service sent an unexpected answer.',
      'O serviço de lugares respondeu algo inesperado.',
    ),
    // Sem rede ou certificado recusado, como num Wi-Fi com página de entrada
    _ => tr(
      "Couldn't reach the server. Check your connection.",
      'Sem conexão com o servidor. Confira sua internet.',
    ),
  });
}
