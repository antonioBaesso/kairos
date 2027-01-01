import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

import '../domain/assistente.dart';
import '../domain/plano.dart';
import '../domain/roteiro.dart';

sealed class Fala {
  const Fala();
}

final class FalaDaPessoa extends Fala {
  const FalaDaPessoa(this.texto);

  final String texto;
}

final class FalaDoAssistente extends Fala {
  const FalaDoAssistente(this.resposta, {this.lembrados = const []});

  final Resposta resposta;

  /// Gostos que a pessoa acabou de contar e que o app guardou.
  final List<String> lembrados;
}

final class FalaDoRoteiro extends Fala {
  const FalaDoRoteiro(
    this.paradas, {
    this.pedido = const PreferenciasRoteiro(),
    this.favoritos,
  });

  final PreferenciasRoteiro pedido;

  /// O que a pessoa respondeu sobre usar os favoritos neste roteiro.
  final bool? favoritos;

  /// Vazia quando nada coube no pedido.
  final List<Parada> paradas;
}

/// Feita pela inteligência artificial, com a memória da pessoa.
final class FalaDoPlano extends Fala {
  const FalaDoPlano(this.plano);

  final Plano plano;
}

/// Antes de montar: a pessoa escolhe se os favoritos entram.
final class FalaDosFavoritos extends Fala {
  const FalaDosFavoritos(this.texto, {required this.cabe});

  final String texto;

  /// Falso quando ela quer usá-los, mas nenhum cabe no roteiro.
  final bool cabe;
}

/// A pessoa fechou a pergunta.
final class FalaCancelada extends Fala {
  const FalaCancelada();
}

/// Fica no lugar da resposta que não veio.
final class FalaComFalha extends Fala {
  const FalaComFalha(this.falha, {this.usarFavoritos});

  final Falha falha;

  /// O que a pessoa já tinha respondido, para não perguntar outra vez.
  final bool? usarFavoritos;
}

/// O roteiro por escrito, para a pessoa poder pedir mudanças nele.
FalaAnterior? porEscrito(Fala fala) {
  final (daPessoa, texto) = switch (fala) {
    FalaDaPessoa(:final texto) => (true, texto),
    FalaDoPlano(:final plano) => (
      false,
      [
        plano.texto,
        for (final p in plano.paradas)
          '${horaEscrita(p.chegada, p.lugar.fusoMinutos)} ${p.lugar.nome}',
      ].join('\n'),
    ),
    FalaDoAssistente(:final resposta) => (false, resposta.texto),
    FalaDoRoteiro() ||
    FalaDosFavoritos() ||
    FalaCancelada() ||
    FalaComFalha() => (false, ''),
  };
  if (texto.isEmpty) return null;
  const maximo = 600;
  return (
    daPessoa: daPessoa,
    texto: texto.length <= maximo ? texto : texto.substring(0, maximo),
  );
}
