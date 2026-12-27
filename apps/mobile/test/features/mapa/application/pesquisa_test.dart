import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/application/pesquisa.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';

PontoInteresse _lugar(String nome, double metros) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: Categoria.bar,
  local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
);

void main() {
  late LugaresFalsos lugares;
  late ProviderContainer container;
  late List<List<String>?> vistos;

  Pesquisa pesquisa() => container.read(pesquisaProvider.notifier);

  void comTempoFalso(void Function(FakeAsync async) corpo) {
    fakeAsync((async) {
      lugares = LugaresFalsos([
        _lugar('Casa Longe', 900),
        _lugar('Casa Perto', 100),
        _lugar('Pátio', 300),
      ]);
      vistos = [];
      container =
          ProviderContainer(
            overrides: [
              servicoLocalizacaoProvider.overrideWithValue(LocalizacaoFalsa()),
              repositorioLugaresProvider.overrideWithValue(lugares),
              relogioProvider.overrideWithValue(
                RelogioDoTeste(noiteDeDomingo, () => async.elapsed),
              ),
            ],
          )..listen(
            encontradosProvider,
            (_, l) => vistos.add(l?.map((p) => p.nome).toList()),
          );
      container.listen(lugaresNoMapaProvider, (_, _) {});
      async.elapse(Duration.zero);
      vistos.clear();
      corpo(async);
      container.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  }

  test('espera 300 ms sem teclas; o que veio antes é descartado', () {
    comTempoFalso((async) {
      pesquisa().digitar('patio');
      async.elapse(const Duration(milliseconds: 299));
      expect(vistos, isEmpty);
      pesquisa().digitar('casa');
      async.elapse(const Duration(milliseconds: 299));
      expect(vistos, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(vistos, [
        ['Casa Perto', 'Casa Longe'],
      ]);
    });
  });

  test('confirmar busca na hora; limpar restaura e cancela a espera', () {
    comTempoFalso((async) {
      pesquisa().buscar('patio');
      async.elapse(Duration.zero);
      expect(vistos.last, ['Pátio']);
      pesquisa()
        ..digitar('casa')
        ..limpar();
      async.elapse(const Duration(seconds: 1));
      expect(vistos.last, isNull);
      pesquisa()
        ..digitar('casa')
        ..digitar('  ');
      async.elapse(const Duration(seconds: 1));
      expect(vistos.last, isNull);
    });
  });

  test('lista antiga que chega depois não troca a busca atual', () {
    comTempoFalso((async) {
      pesquisa().buscar('casa');
      async.elapse(Duration.zero);
      pesquisa().buscar('patio');
      lugares.emitir(
        LugaresMudaram(
          alterados: [_lugar('Casa Nova', 50), _lugar('Pátio Novo', 50)],
          removidos: const {},
          atualizadoEm: noiteDeDomingo,
        ),
      );
      async.elapse(Duration.zero);
      expect(vistos.last, ['Pátio Novo', 'Pátio']);
    });
  });
}
