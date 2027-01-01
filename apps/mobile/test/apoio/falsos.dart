import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/navegador.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/rotas_externas.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';

const ondeEstou = Coordenada(-23.5614, -46.6559);

/// Domingo, 27/12/2026, 20h30 em São Paulo.
final noiteDeDomingo = DateTime.utc(2026, 12, 27, 23, 30);

final class RelogioParado implements Relogio {
  RelogioParado(this.hora);

  DateTime hora;

  @override
  DateTime agora() => hora;
}

final class LugaresFalsos implements RepositorioLugares {
  LugaresFalsos([List<PontoInteresse> lugares = const []])
    : resposta = Ok(
        LugaresProximos(lugares: lugares, atualizadoEm: noiteDeDomingo),
      );

  Result<LugaresProximos> resposta;

  /// O que a conexão ao vivo responde, quando difere da consulta.
  Result<LugaresProximos>? aoVivo;

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final pedidos = <Coordenada>[];

  /// O que só aparece quando se procura mais longe que o padrão.
  List<PontoInteresse> longe = const [];
  final raios = <int?>[];

  /// Conexões abertas agora, e onde cada uma começou.
  final conexoes = <MultiStreamController<Result<NovidadeLugares>>>[];
  final conectadosEm = <Coordenada>[];

  void emitir(NovidadeLugares novidade) => conexoes.last.add(Ok(novidade));

  /// Derruba a conexão, por uma falha ou porque o servidor encerrou.
  void derrubar([FalhaLugares? falha]) {
    final conexao = conexoes.last;
    if (falha != null) conexao.add(Erro(falha));
    conexao.close();
  }

  /// A lista completa ao conectar; em caso de erro, cai em seguida.
  @override
  Stream<Result<NovidadeLugares>> acompanhar(Coordenada centro) =>
      Stream.multi((conexao) async {
        conectadosEm.add(centro);
        conexoes.add(conexao);
        conexao.onCancel = () => conexoes.remove(conexao);
        final agora = aoVivo ?? resposta;
        await espera?.future;
        if (!conexao.hasListener) return;
        switch (agora) {
          case Ok(:final valor):
            conexao.add(Ok(ListaCompleta(valor)));
          case Erro(:final falha):
            conexao.add(Erro(falha));
            await conexao.close();
        }
      });

  @override
  Future<Result<LugaresProximos>> buscar(
    Coordenada centro, {
    int? metros,
    int? alemDe,
  }) async {
    pedidos.add(centro);
    raios.add(metros);
    final agora = resposta;
    await espera?.future;
    return switch (agora) {
      Ok(:final valor) when metros != null => Ok(
        LugaresProximos(
          lugares: [...valor.lugares, ...longe],
          atualizadoEm: valor.atualizadoEm,
          demonstracao: valor.demonstracao,
        ),
      ),
      _ => agora,
    };
  }
}

/// Hora que anda com o tempo falso do teste.
final class RelogioDoTeste implements Relogio {
  RelogioDoTeste(this.inicio, this.passou);

  final DateTime inicio;
  final Duration Function() passou;

  @override
  DateTime agora() => inicio.add(passou());
}

/// Sorteia sempre [valor], de 0 a 1.
final class AcasoFixo implements Random {
  const AcasoFixo(this.valor);

  final double valor;

  @override
  double nextDouble() => valor;

  @override
  bool nextBool() => valor >= 0.5;

  @override
  int nextInt(int max) => (valor * max).floor();
}

final class NavegadorFalso implements Navegador {
  Result<void> resposta = const Ok(null);
  final pedidos = <Uri>[];

  @override
  Future<Result<void>> abrir(Uri pagina) async {
    pedidos.add(pagina);
    return resposta;
  }
}

final class AppDeMapasFalso implements AppDeMapas {
  Result<void> resposta = const Ok(null);

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final pedidos = <String>[];

  @override
  Future<Result<void>> comoChegar(PontoInteresse lugar) async {
    pedidos.add(lugar.id);
    await espera?.future;
    return resposta;
  }
}

final class LocalizacaoFalsa implements ServicoLocalizacao {
  LocalizacaoFalsa({
    this.ligado = true,
    this.atual = PermissaoLocalizacao.concedida,
    this.resposta = PermissaoLocalizacao.concedida,
    this.posicao = const Ok(ondeEstou),
  });

  bool ligado;
  PermissaoLocalizacao atual;

  /// O que a pessoa responde ao pedido do sistema.
  PermissaoLocalizacao resposta;
  Result<Coordenada> posicao;

  /// Quando existe, a posição só chega depois de completado.
  Completer<void>? espera;
  final chamadas = <String>[];

  @override
  Future<bool> gpsLigado() async => ligado;

  @override
  Future<PermissaoLocalizacao> permissao() async => atual;

  @override
  Future<PermissaoLocalizacao> pedirPermissao() async {
    chamadas.add('pedido');
    return atual = resposta;
  }

  @override
  Future<Result<Coordenada>> posicaoAtual() async {
    chamadas.add('posição');
    await espera?.future;
    return posicao;
  }

  /// Posições enquanto a pessoa anda.
  final passos = StreamController<Result<Coordenada>>.broadcast();

  /// Enquanto existir, acompanhar falha assim.
  FalhaLocalizacao? falhaAoSeguir;

  @override
  Stream<Result<Coordenada>> acompanhar() => falhaAoSeguir == null
      ? passos.stream
      : Stream.value(Erro(falhaAoSeguir!));

  @override
  Future<void> abrirAjustesDoApp() async => chamadas.add('ajustes do app');

  @override
  Future<void> abrirAjustesDeLocalizacao() async =>
      chamadas.add('ajustes de localização');
}

/// Imagens do mapa sem rede.
final class ImagensFalsas extends TileProvider {
  final enderecos = <String>{};

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    enderecos.add(getTileUrl(coordinates, options));
    return imagemFalsa;
  }
}

final imagemFalsa = MemoryImage(_pixel);

final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

/// Os lugares de demonstração em volta de [ondeEstou].
Future<List<PontoInteresse>> exemplos() async {
  final r = await LugaresDemonstracao(RelogioParado(noiteDeDomingo))
      .buscar(ondeEstou);
  return (r as Ok<LugaresProximos>).valor.lugares;
}

final class ViagensFalsas implements RepositorioViagens {
  ViagensFalsas([this.guardadas = const []]);

  List<Viagem> guardadas;

  /// Presente quando o aparelho não consegue ler nem gravar.
  Falha? falha;

  /// Segura as gravações até completar.
  Completer<void>? espera;

  @override
  Future<Result<List<Viagem>>> ler() async =>
      falha == null ? Ok(guardadas) : Erro(falha!);

  @override
  Future<Result<void>> gravar(List<Viagem> viagens) async {
    await espera?.future;
    if (falha case final falha?) return Erro(falha);
    guardadas = viagens;
    return const Ok(null);
  }
}
