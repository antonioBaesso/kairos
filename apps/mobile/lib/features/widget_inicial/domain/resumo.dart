import 'dart:convert';

import 'package:kairos/core/caminhos.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/roteiros/domain/textos_roteiro.dart';

/// Tudo o que o widget da tela inicial sabe. Ele escolhe, na hora de desenhar,
/// o primeiro roteiro que ainda não terminou.
///
/// O formato é lido em `WidgetKairos.kt`: mudar aqui pede mudar lá, e subir
/// [versao], para um widget velho mostrar os atalhos em vez de errar.
final class ResumoDoWidget {
  const ResumoDoWidget._(this.roteiros, {required this.demonstracao});

  /// Um roteiro com lugar escondido nem entra: o widget aparece para qualquer
  /// um que olhe a tela.
  factory ResumoDoWidget.de(
    List<RoteiroAgendado> roteiros, {
    required FiltroLugares filtro,
    required DateTime agora,
    required bool demonstracao,
  }) => ResumoDoWidget._([
    ...(roteiros
            .where((r) => r.permitidoPor(filtro) && r.fim.isAfter(agora))
            .toList()
          ..sort((a, b) => a.inicio.compareTo(b.inicio)))
        .take(_maximo),
  ], demonstracao: demonstracao);

  static const versao = 1;
  static const _maximo = 20;

  final List<RoteiroAgendado> roteiros;
  final bool demonstracao;

  /// Com a data escrita por extenso: continua certa se o widget demorar a
  /// atualizar.
  String paraJson() => jsonEncode({
    'versao': versao,
    'demonstracao': demonstracao,
    'roteiros': [
      for (final r in roteiros)
        {
          'id': r.id,
          'titulo': tituloDoRoteiro(r, permitido: true),
          'quando': quandoAcontece(r),
          'parada': r.paradas.first.lugar.nome,
          'fim': r.fim.millisecondsSinceEpoch,
        },
    ],
  });
}

/// Aonde o widget pode levar. Nulo para qualquer outra coisa: outro app também
/// consegue mandar um endereço.
String? destinoDoWidget(String? caminho) => switch (caminho) {
  Caminhos.mapa || Caminhos.favoritos => caminho,
  final c? when RegExp(r'^/roteiros/\d{1,20}$').hasMatch(c) => c,
  _ => null,
};
