import 'package:kairos/features/conta/domain/convite.dart';

final class ConviteFalso implements RepositorioConvite {
  ConviteFalso({this.recusou = false});

  bool recusou;

  @override
  Future<bool> recusado() async => recusou;

  @override
  Future<void> recusar() async => recusou = true;
}
