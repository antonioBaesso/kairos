import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Ícones do Figma e, no mesmo traço, o globo, o telefone, a câmera, a
/// pessoa e as bolhas do assistente; em `assets/icones/`.
enum Icones {
  aviao,
  bar,
  bolhas,
  busca,
  camera,
  cinema,
  comida,
  globo,
  microfone,
  musica,
  pessoa,
  pin,
  relogio,
  seta,
  telefone,
  voltar,
}

/// Decorativo: quem usa dá o rótulo para o leitor de tela.
class Icone extends StatelessWidget {
  const Icone(this.icone, {required this.cor, this.tamanho = 20, super.key});

  final Icones icone;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icones/${icone.name}.svg',
    width: tamanho,
    height: tamanho,
    colorFilter: ColorFilter.mode(cor, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
