import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ponto_interesse.dart';

/// O que outra funcionalidade acrescenta ao painel do lugar. Ligado em `app/`.
final acaoExtraProvider = Provider<Widget Function(PontoInteresse)?>(
  (ref) => null,
);
