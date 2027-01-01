import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ponto_interesse.dart';

/// Recebe também se o lugar é de demonstração.
typedef AcaoExtra = Widget Function(
  PontoInteresse lugar, {
  required bool ficticio,
});

/// O que outra funcionalidade acrescenta ao painel do lugar. Ligado em `app/`.
final acaoExtraProvider = Provider<AcaoExtra?>((ref) => null);

/// O que outra funcionalidade mostra no fim do painel, antes da hora da
/// atualização. Ligado em `app/`.
final secaoExtraProvider = Provider<AcaoExtra?>((ref) => null);

/// Botão de outra funcionalidade sobre a foto do painel. Ligado em `app/`.
final acaoNaFotoProvider = Provider<AcaoExtra?>((ref) => null);
