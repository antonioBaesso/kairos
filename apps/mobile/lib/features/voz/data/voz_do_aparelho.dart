import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../domain/servico_de_voz.dart';

/// Usa o serviço de voz do sistema, que pode mandar o áudio ao provedor dele.
/// O registro do pacote fica desligado: o que a pessoa diz não vai para o log.
final class VozDoAparelho implements ServicoDeVoz {
  VozDoAparelho([SpeechToText? fala]) : _fala = fala ?? SpeechToText();

  final SpeechToText _fala;
  _Captura? _atual;

  /// No iOS ninguém avisa que a pessoa parou de falar.
  static const _silencio = Duration(seconds: 4);
  static const _maximo = Duration(seconds: 30);

  @override
  Future<bool> temPermissao() async {
    try {
      return await _fala.hasPermission;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<Result<void>> preparar() async {
    try {
      final pronto = await _fala.initialize(
        onError: (e) => _atual?.falhou(e),
        onStatus: (s) => _atual?.mudou(s),
        // Senão o sistema pediria também a permissão do Bluetooth
        options: [SpeechToText.androidNoBluetooth],
      );
      // O iOS se diz pronto com a fala liberada e o microfone negado
      if (!await temPermissao()) {
        return Erro(FalhaVoz(MotivoSemVoz.semPermissao));
      }
      return pronto
          ? const Ok(null)
          : Erro(FalhaVoz(MotivoSemVoz.indisponivel));
    } on PlatformException {
      return Erro(FalhaVoz(MotivoSemVoz.indisponivel));
    } on MissingPluginException {
      return Erro(FalhaVoz(MotivoSemVoz.indisponivel));
    }
  }

  @override
  Stream<Result<String>> ouvir(Idioma idioma, UsoDaVoz uso) {
    late final _Captura captura;
    captura = _Captura(
      aoEscutar: () async {
        _atual?.fechar();
        _atual = captura;
        try {
          await _fala.listen(
            onResult: (r) =>
                captura.ouviu(r.recognizedWords, fim: r.finalResult),
            listenOptions: SpeechListenOptions(
              localeId: switch (idioma) {
                Idioma.portugues => 'pt-BR',
                Idioma.ingles => 'en-US',
              },
              listenMode: switch (uso) {
                UsoDaVoz.busca => ListenMode.search,
                UsoDaVoz.mensagem => ListenMode.dictation,
              },
              pauseFor: _silencio,
              listenFor: _maximo,
            ),
          );
        } on ListenFailedException {
          captura.falharCom(MotivoSemVoz.indisponivel);
        } on SpeechToTextNotInitializedException {
          captura.falharCom(MotivoSemVoz.indisponivel);
        }
        // Cancelada enquanto o sistema ligava o microfone
        if (captura.cancelada) await _fala.cancel();
      },
      aoCancelar: () async {
        if (!identical(_atual, captura)) return;
        _atual = null;
        await _fala.cancel();
      },
    );
    return captura.stream;
  }

  @override
  Future<void> parar() async {
    _atual?.esperarFim();
    await _fala.stop();
  }

  @override
  Future<void> abrirAjustes() => Geolocator.openAppSettings();
}

final class _Captura {
  _Captura({
    required Future<void> Function() aoEscutar,
    required Future<void> Function() aoCancelar,
  }) {
    _saida
      ..onListen = () {
        _limite = Timer(_paraComecar, () => falharCom(MotivoSemVoz.erro));
        unawaited(aoEscutar());
      }
      ..onCancel = () {
        cancelada = !_saida.isClosed;
        _limite?.cancel();
        return aoCancelar();
      };
  }

  /// O sistema às vezes não diz que não começou.
  static const _paraComecar = Duration(seconds: 6);

  /// Depois do fim da gravação, quanto esperar o texto final.
  static const _paraTerminar = Duration(milliseconds: 2500);

  /// Sem nada ouvido ainda. Desistir cedo perderia a frase, e ela poderia
  /// chegar na captura seguinte.
  static const _paraTerminarSemTexto = Duration(seconds: 4);

  final _saida = StreamController<Result<String>>();
  Timer? _limite;
  bool _terminando = false;
  bool _temTexto = false;
  bool cancelada = false;

  Stream<Result<String>> get stream => _saida.stream;

  void ouviu(String texto, {required bool fim}) {
    if (_saida.isClosed) return;
    if (!_terminando) _limite?.cancel();
    _temTexto = _temTexto || texto.trim().isNotEmpty;
    _saida.add(Ok(texto));
    if (fim) fechar();
  }

  void mudou(String status) => status == SpeechToText.listeningStatus
      ? _terminando
            ? null
            : _limite?.cancel()
      : esperarFim();

  void esperarFim() {
    if (_terminando || _saida.isClosed) return;
    _terminando = true;
    _limite?.cancel();
    _limite = Timer(_temTexto ? _paraTerminar : _paraTerminarSemTexto, fechar);
  }

  void falhou(SpeechRecognitionError e) => falharCom(switch (e.errorMsg) {
    'error_no_match' ||
    'error_speech_timeout' ||
    'error_retry' => MotivoSemVoz.nadaOuvido,
    'error_network' ||
    'error_network_timeout' ||
    'error_server' ||
    'error_server_disconnected' => MotivoSemVoz.semRede,
    'error_permission' || 'error_speech_recognizer_request_not_authorized' =>
      MotivoSemVoz.semPermissao,
    'error_language_not_supported' ||
    'error_language_unavailable' ||
    'error_assets_not_installed' ||
    'error_speech_recognizer_disabled' => MotivoSemVoz.indisponivel,
    _ => MotivoSemVoz.erro,
  });

  void falharCom(MotivoSemVoz motivo) {
    if (_saida.isClosed) return;
    _saida.add(Erro(FalhaVoz(motivo)));
    fechar();
  }

  void fechar() {
    _limite?.cancel();
    if (!_saida.isClosed) unawaited(_saida.close());
  }
}
