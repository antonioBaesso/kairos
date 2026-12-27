/// O site que o OpenStreetMap informa para o lugar. Nulo se não houver ou se
/// não for um endereço web comum.
String? siteOsm(Map<String, Object?> marcas) {
  for (final marca in const ['website', 'contact:website', 'url']) {
    if (marcas[marca] case final String valor) {
      // Pode haver mais de um, separados por ";"
      final texto = valor.split(';').first.trim();
      final uri = Uri.tryParse(
        texto.contains('://') ? texto : 'https://$texto',
      );
      if (uri != null &&
          (uri.isScheme('https') || uri.isScheme('http')) &&
          uri.host.contains('.') &&
          uri.userInfo.isEmpty &&
          !texto.contains(RegExp(r'\s')) &&
          texto.length <= 500) {
        return '$uri';
      }
    }
  }
  return null;
}
