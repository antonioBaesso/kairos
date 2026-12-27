import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ponto_interesse.dart';
import '../bolhas/aparencia_categoria.dart';

/// Foto do lugar. Sem foto, ou se ela não abrir, cor e ícone da categoria.
class FotoLugar extends StatelessWidget {
  const FotoLugar(this.lugar, {required this.tamanhoIcone, super.key});

  final PontoInteresse lugar;
  final double tamanhoIcone;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final semFoto = ColoredBox(
      color: lugar.categoria.cor(cores),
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
      image: foto.isScheme('demo')
          ? AssetImage('assets/fotos/${foto.path}.jpg')
          : NetworkImage('$foto') as ImageProvider,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      frameBuilder: (_, imagem, quadro, imediata) =>
          quadro == null && !imediata ? semFoto : imagem,
      errorBuilder: (_, _, _) => semFoto,
    );
  }
}
