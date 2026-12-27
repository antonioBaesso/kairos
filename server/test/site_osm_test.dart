import 'package:server/data/site_osm.dart';
import 'package:test/test.dart';

void main() {
  test('aceita só endereço web comum', () {
    for (final (marcas, site) in [
      ({'website': 'https://masp.org.br/'}, 'https://masp.org.br/'),
      ({'website': 'www.bar.com.br'}, 'https://www.bar.com.br'),
      ({'contact:website': 'http://bar.com/a'}, 'http://bar.com/a'),
      ({'url': 'https://a.com ; https://b.com'}, 'https://a.com'),
      ({'website': 'sem site', 'url': 'https://a.com'}, 'https://a.com'),
      ({'website': 'javascript://a.com/%0aalert(1)'}, null),
      ({'website': 'tel:+5511999999999'}, null),
      ({'website': 'https://banco.com@mau.com'}, null),
      ({'website': 'https://localhost'}, null),
      ({'website': 'https://'}, null),
      (<String, String>{}, null),
    ]) {
      expect(siteOsm(marcas), site, reason: '$marcas');
    }
  });
}
