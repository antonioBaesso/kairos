import 'package:flutter/painting.dart';

/// Abre a foto informada pela fonte. `demo:<nome>` é um exemplo que vem no app.
ImageProvider abrirFoto(Uri foto) => foto.isScheme('demo')
    ? AssetImage('assets/exemplos/${foto.path}.jpg')
    // A foto de um site pode ter 4000 pontos de largura e encher a memória
    : ResizeImage(
        NetworkImage('$foto'),
        width: _maiorLado,
        height: _maiorLado,
        policy: ResizeImagePolicy.fit,
      );

const _maiorLado = 1200;
