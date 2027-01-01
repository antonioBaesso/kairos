import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/apoio/percurso.dart';
import '../test/apoio/percurso_novidades.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('abrir, bolha, pesquisa, cidade, viagem e assistente', (
    tester,
  ) async {
    final viagem = await percorrerApp(tester);
    expect(viagem.nome, 'Verão no Rio');
    expect(viagem.lugares.single.ponto.nome, 'Bar da Enseada');
  });

  testWidgets(
    'favorito, roteiro, calendário, widget, surpresa, voz e comentários',
    percorrerNovidades,
  );
}
