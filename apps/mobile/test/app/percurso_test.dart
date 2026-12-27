import 'package:flutter_test/flutter_test.dart';

import '../apoio/percurso.dart';

void main() {
  testWidgets('abrir, bolha, pesquisa, cidade, viagem e assistente', (
    tester,
  ) async {
    final viagem = await percorrerApp(tester);
    expect(viagem.nome, 'Verão no Rio');
    expect(viagem.lugares.single.ponto.nome, 'Bar da Enseada');
  });
}
