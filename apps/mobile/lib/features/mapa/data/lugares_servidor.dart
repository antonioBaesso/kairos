import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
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

  static const _espera = Duration(seconds: 10);

  /// O servidor dá sinal a cada 15 s; sem três deles, a conexão morreu.
  static const _silencio = Duration(seconds: 45);

  @override
  Future<Result<LugaresProximos>> buscar(Coordenada centro) async {
    try {
      final r = await _cliente
          .get(_endereco('pontos', centro))
          .timeout(_espera);
      return r.statusCode == 200
          ? Ok(lerLugares(jsonDecode(utf8.decode(r.bodyBytes))))
          : Erro(_falhaDoStatus(r.statusCode));
    } on Exception catch (e) {
      return Erro(_falhaDe(e));
    }
  }

  @override
  Stream<Result<NovidadeLugares>> acompanhar(Coordenada centro) => Stream.multi(
    (saida) {
      StreamSubscription<EventoSse>? escuta;
      void falhar(Object erro) {
        if (erro is! Exception) throw erro;
        escuta?.cancel();
        saida
          ..add(Erro(_falhaDe(erro)))
          ..close();
      }

      Future<void> abrir() async {
        try {
          final pedido = http.Request('GET', _endereco('pontos/stream', centro))
            ..headers['accept'] = 'text/event-stream';
          final r = await _cliente.send(pedido).timeout(_espera);
          if (!saida.hasListener) {
            await r.stream.listen(null).cancel();
            return;
          }
          if (r.statusCode != 200) {
            await r.stream.listen(null).cancel();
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

      saida.onCancel = () {
        // Sem devolver o Future: o fim não espera o soquete fechar
        escuta?.cancel();
      };
      abrir();
    },
  );

  Uri _endereco(String recurso, Coordenada centro) {
    final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
    return _api.replace(
      path: '${base}v1/$recurso',
      queryParameters: {'lat': '${centro.lat}', 'lng': '${centro.lng}'},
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
        ? 'Muitos pedidos seguidos. Espere um pouco.'
        : 'O serviço de lugares está fora do ar agora.',
  );

  static FalhaLugares _falhaDe(Exception erro) => FalhaLugares(switch (erro) {
    TimeoutException() => 'A conexão demorou demais.',
    FormatException() => 'O serviço de lugares respondeu algo inesperado.',
    // Sem rede ou certificado recusado, como num Wi-Fi com página de entrada
    _ => 'Sem conexão com a internet.',
  });
}
