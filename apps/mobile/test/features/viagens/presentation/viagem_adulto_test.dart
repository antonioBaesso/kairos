import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/preferencias.dart';
import '../../../apoio/viagens.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('com +18 proibido, o lugar adulto some, mas continua guardado', (
    tester,
  ) async {
    final clube = (
      ponto: PontoInteresse(
        id: 'clube',
        nome: 'Clube secreto',
        categoria: Categoria.balada,
        local: enseada.local,
        adulto: true,
      ),
      ficticio: true,
    );
    final comum = (ponto: enseada, ficticio: true);
    final guardada = criarViagem('Rio', lugares: [comum, clube]);
    for (final adultos in [false, true]) {
      final aparelho = ViagensFalsas([guardada]);
      await tester.pumpWidget(const SizedBox());
      await abrirApp(
        tester,
        viagens: aparelho,
        preferencias: PreferenciasFalsas(FiltroLugares(adultos: adultos)),
      );
      await tocar(tester, find.byTooltip('Explorar outro lugar'));
      await tocar(tester, find.text('Minhas viagens'));
      expect(
        find.textContaining(adultos ? '2 lugares' : '1 lugar guardado'),
        findsOneWidget,
      );
      await tocar(tester, find.text('Rio'));
      expect(find.text('Bar da Enseada'), findsOneWidget);
      expect(
        find.textContaining('Clube secreto'),
        adultos ? findsOneWidget : findsNothing,
      );
      // Editar a viagem também não o perde
      await tocar(tester, find.byTooltip('Editar viagem'));
      await tocar(tester, find.text('Salvar viagem'));
      expect(aparelho.guardadas.single.lugares, hasLength(2));
    }
  });
}
