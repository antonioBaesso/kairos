import 'package:flutter/painting.dart';

/// Abre a foto informada pela fonte. `demo:<nome>` é um exemplo que vem no app.
ImageProvider abrirFoto(Uri foto) => foto.isScheme('demo')
    ? AssetImage('assets/fotos/${foto.path}.jpg')
    : NetworkImage('$foto');
