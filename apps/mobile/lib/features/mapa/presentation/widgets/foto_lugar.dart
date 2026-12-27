import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ponto_interesse.dart';
import '../bolhas/aparencia_categoria.dart';

/// Como abrir a foto de um lugar, qualquer que seja a fonte.
final fotosProvider = Provider<ImageProvider Function(Uri foto)>(
  (ref) => throw StateError('fotosProvider precisa ser injetado'),
);

/// Foto do lugar. Sem foto, ou se ela não abrir, cor e ícone da categoria.
class FotoLugar extends ConsumerWidget {
  const FotoLugar(
    this.lugar, {
    required this.tamanhoIcone,
    this.sobreFoto,
    super.key,
  });

  final PontoInteresse lugar;
  final double tamanhoIcone;

  /// Aparece só com a foto; sem ela, o ícone grande já diz a categoria.
  final Widget? sobreFoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final cor = lugar.categoria.cor(cores);
    final semFoto = ColoredBox(
      color: cor,
      child: Center(
        child: Icone(
          lugar.categoria.icone,
          cor: cores.sobreCategoria,
          tamanho: tamanhoIcone,
        ),
      ),
    );
    final foto = lugar.foto;
    if (foto == null) return semFoto;
    return Image(
      image: ref.watch(fotosProvider)(foto),
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      frameBuilder: (_, imagem, quadro, imediata) => Stack(
        fit: StackFit.expand,
        children: [
          if (quadro == null && !imediata) ColoredBox(color: cor) else imagem,
          ?sobreFoto,
        ],
      ),
      errorBuilder: (_, _, _) => semFoto,
    );
  }
}
