import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/voz/data/voz_do_aparelho.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:speech_to_text/speech_to_text.dart';

const _canal = MethodChannel('plugin.csdcorp.com/speech_to_text');

void main() {
  final mensageiro =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late List<MethodCall> chamadas;
  late bool permitida;
  late Object pronto;
  late VozDoAparelho voz;
  late List<Result<String>> recebidos;
  late bool acabou;

  List<String> nomes() => [for (final c in chamadas) c.method];

  Future<void> avisar(String metodo, String valor) =>
      mensageiro.handlePlatformMessage(
        _canal.name,
        _canal.codec.encodeMethodCall(MethodCall(metodo, valor)),
        null,
      );
  Future<void> texto(String t, {bool fim = false}) => avisar(
    'textRecognition',
    jsonEncode({
      'alternates': [
        {'recognizedWords': t, 'confidence': 0.9},
      ],
      'resultType': fim ? 2 : 0,
    }),
  );
  Future<void> erro(String codigo) => avisar(
    'notifyError',
    jsonEncode({'errorMsg': codigo, 'permanent': true}),
  );

  setUp(() {
    chamadas = [];
    permitida = true;
    pronto = true;
    recebidos = [];
    acabou = false;
    voz = VozDoAparelho(SpeechToText.withMethodChannel());
    mensageiro.setMockMethodCallHandler(_canal, (c) async {
      chamadas.add(c);
      return switch (c.method) {
        'has_permission' => permitida,
        'initialize' =>
          pronto is PlatformException ? throw pronto : pronto as bool,
        _ => true,
      };
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(_canal, null));
  });

  StreamSubscription<Result<String>> ouvir([
    Idioma idioma = Idioma.portugues,
    UsoDaVoz uso = UsoDaVoz.busca,
  ]) =>
      voz.ouvir(idioma, uso).listen(recebidos.add, onDone: () => acabou = true);

  /// Com a captura já ligada.
  void ligada(void Function(FakeAsync) teste) => fakeAsync((async) {
    unawaited(voz.preparar());
    async.flushMicrotasks();
    ouvir();
    async.flushMicrotasks();
    unawaited(avisar('notifyStatus', 'listening'));
    async.flushMicrotasks();
    teste(async);
    async.flushTimers();
  });

  test('prepara sem registro no log e sem pedir Bluetooth', () async {
    expect(await voz.preparar(), isA<Ok<void>>());
    final args = chamadas.first.arguments as Map;
    expect(args['debugLogging'], isFalse);
    expect(args['noBluetooth'], isTrue);
  });

  test('separa falta de permissão de aparelho sem voz', () async {
    // O pacote guarda a primeira preparação que deu certo
    Future<MotivoSemVoz> motivo() async {
      final novo = VozDoAparelho(SpeechToText.withMethodChannel());
      return ((await novo.preparar() as Erro<void>).falha as FalhaVoz).motivo;
    }

    pronto = false;
    permitida = false;
    expect(await motivo(), MotivoSemVoz.semPermissao);
    // O iOS diz que está pronto com a fala liberada e o microfone negado
    pronto = true;
    expect(await motivo(), MotivoSemVoz.semPermissao);
    pronto = false;
    permitida = true;
    expect(await motivo(), MotivoSemVoz.indisponivel);
    pronto = PlatformException(code: 'recognizerNotAvailable');
    expect(await motivo(), MotivoSemVoz.indisponivel);
  });

  test('a língua da fala acompanha o app', () async {
    await voz.preparar();
    for (final (idioma, local) in [
      (Idioma.portugues, 'pt-BR'),
      (Idioma.ingles, 'en-US'),
    ]) {
      final escuta = ouvir(idioma);
      await pumpEventQueue();
      final args =
          chamadas.lastWhere((c) => c.method == 'listen').arguments as Map;
      expect(args['localeId'], local);
      await escuta.cancel();
    }
  });

  test('manda o texto a cada novidade e termina no final', () {
    ligada((async) {
      unawaited(texto('bar'));
      unawaited(texto('bares', fim: true));
      async.flushMicrotasks();
      expect(
        [for (final r in recebidos) (r as Ok<String>).valor],
        ['bar', 'bares'],
      );
      expect(acabou, isTrue);
    });
  });

  test('ao parar, espera o texto que ainda vem', () {
    ligada((async) {
      unawaited(voz.parar());
      async.flushMicrotasks();
      // O Android avisa que acabou antes de mandar o resultado
      unawaited(avisar('notifyStatus', 'notListening'));
      unawaited(avisar('notifyStatus', 'doneNoResult'));
      async.elapse(const Duration(seconds: 1));
      expect(acabou, isFalse);
      unawaited(texto('cinema', fim: true));
      async.flushMicrotasks();
      expect((recebidos.single as Ok<String>).valor, 'cinema');
      expect(acabou, isTrue);
    });
  });

  test('sem resposta do sistema, não fica gravando para sempre', () {
    ligada((async) {
      unawaited(voz.parar());
      async.elapse(const Duration(seconds: 3));
      expect(acabou, isFalse, reason: 'nada ouvido ainda: vale esperar mais');
      async.elapse(const Duration(seconds: 2));
      expect(recebidos, isEmpty);
      expect(acabou, isTrue);
    });
    ligada((async) {
      unawaited(texto('bar'));
      unawaited(voz.parar());
      async.elapse(const Duration(seconds: 3));
      expect(acabou, isTrue);
    });
    recebidos = [];
    fakeAsync((async) {
      unawaited(voz.preparar());
      ouvir();
      async.elapse(const Duration(seconds: 7));
      expect(
        ((recebidos.single as Erro<String>).falha as FalhaVoz).motivo,
        MotivoSemVoz.erro,
      );
    });
  });

  test('deixar de escutar cancela a gravação', () async {
    await voz.preparar();
    final escuta = ouvir();
    await pumpEventQueue();
    await escuta.cancel();
    expect(nomes(), contains('cancel'));
    expect(nomes(), isNot(contains('stop')));
  });

  test('cada erro do sistema tem um motivo', () {
    for (final (codigo, motivo) in [
      ('error_no_match', MotivoSemVoz.nadaOuvido),
      ('error_speech_timeout', MotivoSemVoz.nadaOuvido),
      ('error_network', MotivoSemVoz.semRede),
      ('error_permission', MotivoSemVoz.semPermissao),
      ('error_language_unavailable', MotivoSemVoz.indisponivel),
      ('error_busy', MotivoSemVoz.erro),
    ]) {
      recebidos = [];
      ligada((async) {
        unawaited(erro(codigo));
        async.flushMicrotasks();
      });
      expect(
        ((recebidos.single as Erro<String>).falha as FalhaVoz).motivo,
        motivo,
        reason: codigo,
      );
    }
  });
}
