import '../domain/detalhes.dart';

/// Contato e comodidades que o OpenStreetMap informa.
Detalhes detalhesOsm(Map<String, Object?> marcas) => Detalhes(
  telefone: lerTelefone(marcas['phone'] ?? marcas['contact:phone']),
  instagram: lerInstagram(marcas['contact:instagram']),
  comodidades: [
    for (final MapEntry(key: codigo, value: (marca, valores))
        in _comodidades.entries)
      if (valores.contains(marcas[marca])) codigo,
  ],
);

const _comodidades = {
  'gratis': ('fee', ['no']),
  'acessivel': ('wheelchair', ['yes', 'designated']),
  'ar_livre': ('outdoor_seating', ['yes']),
  'wifi': ('internet_access', ['wlan', 'yes']),
  'vegetariano': ('diet:vegetarian', ['yes', 'only']),
  'vegano': ('diet:vegan', ['yes', 'only']),
  'reserva': ('reservation', ['yes', 'required', 'recommended']),
  'para_viagem': ('takeaway', ['yes', 'only']),
  'entrega': ('delivery', ['yes', 'only']),
};

/// O primeiro número, se houver mais de um. Nulo se não parecer um telefone.
String? lerTelefone(Object? valor) {
  if (valor is! String) return null;
  final numero = valor.split(RegExp('[;,/]')).first.trim();
  final digitos = numero.replaceAll(RegExp(r'\D'), '').length;
  return RegExp(r'^\+?[\d\s().-]+$').hasMatch(numero) &&
          digitos >= 7 &&
          digitos <= 15
      ? numero.replaceAll(RegExp(r'\s+'), ' ')
      : null;
}

/// O perfil, venha como "nome", "@nome" ou endereço. Nulo se não for um.
String? lerInstagram(Object? valor) {
  if (valor is! String) return null;
  final perfil = RegExp(
    r'^(?:(?:https?://)?(?:www\.)?instagram\.com/|@)?([\w.]{1,30})/?(?:\?.*)?$',
    caseSensitive: false,
  ).firstMatch(valor.split(';').first.trim())?[1];
  // Sem isto, "instagram.com" sozinho passaria por um perfil
  return perfil == null || perfil.toLowerCase() == 'instagram.com'
      ? null
      : perfil;
}
