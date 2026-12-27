import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ponto_interesse.dart';

/// Cor e ícone andam juntos: a categoria nunca é indicada só pela cor.
extension AparenciaCategoria on Categoria {
  Color cor(CoresApp cores) => switch (this) {
    Categoria.balada => cores.balada,
    Categoria.bar => cores.bar,
    Categoria.restaurante => cores.restaurante,
    Categoria.cinema => cores.cinema,
    Categoria.turismo => cores.turismo,
  };

  Icones get icone => switch (this) {
    Categoria.balada => Icones.musica,
    Categoria.bar => Icones.bar,
    Categoria.restaurante => Icones.comida,
    Categoria.cinema => Icones.cinema,
    Categoria.turismo => Icones.pin,
  };
}
