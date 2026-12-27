import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/idioma_do_aparelho.dart';
import 'core/configuracao.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Um erro de configuração já sai na língua certa
  adotarIdiomaDoAparelho();
  runApp(raizDoApp(Configuracao.doAmbiente()));
}
