import 'package:collection/collection.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/perfil.dart';
import '../domain/sugestao_do_perfil.dart';
import 'conversa.dart';
import 'memoria.dart';

final sugestaoDoMapaProvider = NotifierProvider<SugestaoDoMapa, EstadoSugestao>(
  SugestaoDoMapa.new,
);

sealed class EstadoSugestao {
  const EstadoSugestao();
}

/// Ainda sem lugares ou sem a memória.
final class SugestaoEsperando extends EstadoSugestao {
  const SugestaoEsperando();
}

/// O app ainda não sabe do que a pessoa gosta.
final class SugestaoSemGostos extends EstadoSugestao {
  const SugestaoSemGostos();
}

/// Nada por perto é do perfil dela.
final class SugestaoNenhuma extends EstadoSugestao {
  const SugestaoNenhuma();
}

final class SugestaoPronta extends EstadoSugestao {
  const SugestaoPronta(this.sugestao, {required this.temOutra});

  final Sugestao sugestao;

  /// Há mais algum lugar do perfil para mostrar no lugar deste.
  final bool temOutra;
}

/// Uma sugestão pelo perfil da pessoa, nova a cada vez que o app abre ou a
/// cidade muda. Entre uma e outra, só troca se deixar de servir.
final class SugestaoDoMapa extends Notifier<EstadoSugestao> {
  /// Muda a cada recomeço, para uma escolha antiga não valer na nova cidade.
  int _vez = 0;

  @override
  EstadoSugestao build() {
    ref
      ..watch(noMapaProvider.select((m) => m.cidade))
      ..listen(appVisivelProvider, (_, visivel) {
        if (visivel) _escolher();
      })
      ..listen(noMapaProvider, (_, _) => _conferir())
      // Com o tempo, lugares abrem e fecham
      ..listen(agoraProvider, (_, _) => _conferir())
      ..listen(memoriaProvider, (antes, agora) {
        final mudouGosto = !const ListEquality<String>().equals(
          antes?.gostos,
          agora.gostos,
        );
        // Abrir a própria sugestão também é uma escolha, e não pode trocá-la
        mudouGosto ? _escolher() : _conferir();
      });
    _escolher();
    return const SugestaoEsperando();
  }

  /// A pessoa quer ver outra. As já mostradas só voltam depois das demais.
  Future<void> outra() => _escolher();

  static SugestaoPronta _pronta(Sugestao s, Contexto c) => SugestaoPronta(
    s,
    temOutra:
        sugerirPeloPerfil(c, recentes: [s.lugar.id])?.lugar.id != s.lugar.id,
  );

  Contexto? _contexto() {
    final mapa = ref.read(noMapaProvider);
    final centro = mapa.centro;
    if (centro == null || mapa.lugares.isEmpty) return null;
    return Contexto(
      centro: centro,
      agora: ref.read(relogioProvider).agora(),
      lugares: mapa.lugares,
      perfil: Perfil.de(ref.read(memoriaProvider)),
    );
  }

  void _conferir() {
    final contexto = _contexto();
    if (contexto == null) return;
    if (state case SugestaoPronta(:final sugestao, :final temOutra)) {
      final atual = contexto.lugares.firstWhereOrNull(
        (l) => l.id == sugestao.lugar.id,
      );
      final emDia = atual == null ? null : reavaliar(atual, contexto);
      if (emDia != null) {
        final nova = _pronta(emDia, contexto);
        if (emDia.motivo != sugestao.motivo || nova.temOutra != temOutra) {
          state = nova;
        }
        return;
      }
    }
    _escolher();
  }

  Future<void> _escolher() async {
    final vez = ++_vez;
    final memoria = await ref.read(memoriaProvider.notifier).pronta();
    if (!ref.mounted || vez != _vez) return;
    final contexto = _contexto();
    if (contexto == null) {
      state = const SugestaoEsperando();
      return;
    }
    if (contexto.perfil.semGostos) {
      state = const SugestaoSemGostos();
      return;
    }
    final sugestao = sugerirPeloPerfil(contexto, recentes: memoria.sugeridos);
    if (sugestao == null) {
      state = const SugestaoNenhuma();
      return;
    }
    state = _pronta(sugestao, contexto);
    await ref.read(memoriaProvider.notifier).sugeriu(sugestao.lugar.id);
  }
}
