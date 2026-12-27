import 'dart:io';

/// Recebe uma linha pronta. Nunca inclua coordenadas, consultas ou chaves.
typedef Registrar = void Function(String linha);

void registrarNaSaida(String linha) => stdout.writeln(linha);
