import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// [soIcone] onde o texto não cabe.
typedef AtalhoExtra = Widget Function({required bool soIcone});

/// O que outra funcionalidade acrescenta aos atalhos da pesquisa. Ligado em
/// `app/`.
final atalhoExtraProvider = Provider<AtalhoExtra?>((ref) => null);
