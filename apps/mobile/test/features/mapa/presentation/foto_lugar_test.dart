import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/tema/tema.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/falsos.dart';

/// Chega só quando o teste manda.
class _FotoLenta extends ImageProvider<_FotoLenta> {
  final chegou = Completer<ImageInfo>();

  @override
  Future<_FotoLenta> obtainKey(ImageConfiguration c) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_FotoLenta key, ImageDecoderCallback d) =>
      OneFrameImageStreamCompleter(chegou.future);
}

void main() {
  testWidgets('o ícone fica até a foto surgir por cima, aos poucos', (
    tester,
  ) async {
    final foto = _FotoLenta();
    final imagem = (await tester.runAsync(createTestImage))!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fotosProvider.overrideWithValue((_) => foto)],
        child: MaterialApp(
          theme: temaClaro,
          home: FotoLugar(
            PontoInteresse(
              id: 'a',
              nome: 'A',
              categoria: Categoria.bar,
              local: ondeEstou,
              foto: Uri.parse('https://exemplo.com/a.jpg'),
            ),
            tamanhoIcone: 20,
          ),
        ),
      ),
    );
    double opacidade() => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(AnimatedOpacity),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    expect(find.byType(Icone), findsOneWidget);
    expect(opacidade(), 0);

    foto.chegou.complete(ImageInfo(image: imagem));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(opacidade(), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(opacidade(), 1);
  });

  test('foto da internet é reduzida ao abrir', () {
    final foto = abrirFoto(Uri.parse('https://exemplo.com/a.jpg'));
    expect(foto, isA<ResizeImage>());
    expect(
      ((foto as ResizeImage).imageProvider as NetworkImage).url,
      'https://exemplo.com/a.jpg',
    );
    expect(abrirFoto(Uri.parse('demo:bar')), isA<AssetImage>());
  });
}
