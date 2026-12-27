import 'dart:math';

import 'package:riverpod/riverpod.dart';

/// Acaso por injeção, para que os testes saibam o que esperar.
final aleatorioProvider = Provider<Random>((ref) => Random());
