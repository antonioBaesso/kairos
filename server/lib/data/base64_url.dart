import 'dart:convert';
import 'dart:typed_data';

/// Base64 de endereços, sem o preenchimento. Lança [FormatException].
Uint8List lerBase64Url(String texto) =>
    base64Url.decode(base64Url.normalize(texto));
