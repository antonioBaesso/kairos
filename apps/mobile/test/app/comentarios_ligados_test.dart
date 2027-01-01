import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/aparelho.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/data/comentarios_demonstracao.dart';
import 'package:kairos/features/comentarios/data/comentarios_servidor.dart';
import 'package:kairos/features/comentarios/presentation/secao_comentarios.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../apoio/abrir_app.dart';
import '../apoio/comentarios.dart';
import '../apoio/falsos.dart';
import '../apoio/preferencias.dart';

void main() {
  for (final (demo, ficticio, servidor) in const [
    (true, true, false),
    (true, false, false),
    (false, true, false),
    (false, false, true),
  ]) {
    test('demonstração $demo, lugar fictício $ficticio: '
        '${servidor ? 'servidor' : 'só no aparelho'}', () {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final configuracao = Configuracao.validar(
        demo: demo,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: Configuracao.tileUrlPadrao,
      );
      final container = ProviderContainer.test(
        overrides: aparelhoReal((configuracao as Ok<Configuracao>).valor),
      );
      expect(
        container.read(repositorioComentariosProvider(ficticio)),
        servidor ? isA<ComentariosServidor>() : isA<ComentariosDemonstracao>(),
      );
    });
  }

  testWidgets('o filtro de adultos do app vale para os comentários', (
    tester,
  ) async {
    const clube = PontoInteresse(
      id: 'osm-n9',
      nome: 'Clube',
      categoria: Categoria.balada,
      local: ondeEstou,
      adulto: true,
    );
    final comentarios = ComentariosFalsos([comentario('a')]);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([clube]),
      preferencias: PreferenciasFalsas(const FiltroLugares(adultos: true)),
      comentarios: comentarios,
    );
    await tester.tap(find.text('Clube'));
    await tester.pumpAndSettle();
    expect(find.byType(SecaoComentarios), findsOneWidget);
    expect(find.text('Comentários (1)'), findsOneWidget);
  });
}
