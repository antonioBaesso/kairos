import 'dart:io';

import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

import '../domain/calendario_do_aparelho.dart';

final class CalendarioDoSistema implements CalendarioDoAparelho {
  CalendarioDoSistema({String? versao})
    : _versao = versao ?? Platform.operatingSystemVersion;

  final String _versao;

  @override
  Future<Result<bool>> abrir(EventoDeCalendario e) async {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    if (ios && !_semPermissao) {
      return Erro(
        FalhaCalendario(
          tr(
            'Sending to the calendar requires iOS 17 or later.',
            'Enviar ao calendário pede o iOS 17 ou mais novo.',
          ),
        ),
      );
    }
    try {
      final abriu = await Add2Calendar.addEvent2Cal(
        Event(
          title: e.titulo,
          description: e.descricao,
          location: e.endereco,
          startDate: e.inicio,
          endDate: e.fim,
        ),
      );
      // No iOS, falso é a pessoa que cancelou
      return abriu || ios ? Ok(abriu) : Erro(_semCalendario);
    } on PlatformException {
      return Erro(_semCalendario);
    }
  }

  /// Antes do iOS 17, a tela do sistema só abre com acesso de leitura à agenda,
  /// que o app não pede.
  bool get _semPermissao {
    final maior = RegExp(r'\d+').firstMatch(_versao)?[0];
    return maior != null && int.parse(maior) >= 17;
  }

  static FalhaCalendario get _semCalendario => FalhaCalendario(
    tr(
      "Couldn't open a calendar app on this device.",
      'Não foi possível abrir um app de calendário neste aparelho.',
    ),
  );
}
