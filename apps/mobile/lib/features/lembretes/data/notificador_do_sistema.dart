import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:kairos/core/idioma.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/lembrete.dart';

/// As notificações locais do Android e do iOS. Sem suporte no aparelho, nada
/// acontece.
final class NotificadorDoSistema implements Notificador {
  NotificadorDoSistema([FlutterLocalNotificationsPlugin? avisos])
    : _avisos = avisos ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _avisos;
  final _toques = StreamController<String>.broadcast();
  Future<void>? _ligado;

  Future<void> _ligar() => _ligado ??= _avisos.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notificacao'),
      // A permissão é pedida depois, quando a pessoa agenda um roteiro
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (toque) {
      if (toque.payload case final caminho?) _toques.add(caminho);
    },
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _avisos.resolvePlatformSpecificImplementation();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _avisos.resolvePlatformSpecificImplementation();

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Future<bool> permitido() => _tentar(
    () async =>
        await _android?.areNotificationsEnabled() ??
        (await _ios?.checkPermissions())?.isEnabled ??
        false,
    senao: false,
  );

  @override
  Future<bool> pedirPermissao() => _tentar(
    () async =>
        await _android?.requestNotificationsPermission() ??
        await _ios?.requestPermissions(alert: true, sound: true) ??
        false,
    senao: false,
  );

  @override
  Future<void> abrirAjustes() =>
      _tentar<bool?>(_avisos.openAppNotificationSettings, senao: false);

  @override
  Future<String?> abertura() => _tentar(() async {
    final inicio = await _avisos.getNotificationAppLaunchDetails();
    return inicio?.didNotificationLaunchApp ?? false
        ? inicio?.notificationResponse?.payload
        : null;
  }, senao: null);

  @override
  Future<bool> trocar(List<Lembrete> lembretes) => _tentar(() async {
    final pendentes = {
      for (final p in await _avisos.pendingNotificationRequests()) p.id,
    };
    // Os que já apareceram ficam na barra até a pessoa os tirar
    await _avisos.cancelAllPendingNotifications();
    for (final l in lembretes) {
      if (!l.quando.isAfter(DateTime.now())) {
        if (pendentes.contains(l.id)) {
          await _avisos.show(
            id: l.id,
            title: l.titulo,
            body: l.texto,
            payload: l.caminho,
            notificationDetails: _detalhes,
          );
        }
        continue;
      }
      await _avisos.zonedSchedule(
        id: l.id,
        title: l.titulo,
        body: l.texto,
        payload: l.caminho,
        // É um instante: o fuso do aparelho não importa
        scheduledDate: tz.TZDateTime.from(l.quando, tz.UTC),
        // A hora exata pediria outra permissão. Ver [atrasoDoAparelho]
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: _detalhes,
      );
    }
    return true;
  }, senao: false);

  NotificationDetails get _detalhes => NotificationDetails(
    android: AndroidNotificationDetails(
      'roteiros',
      tr('Scheduled itineraries', 'Roteiros agendados'),
      channelDescription: tr(
        'A day and two hours before each itinerary',
        'Um dia e duas horas antes de cada roteiro',
      ),
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  Future<T> _tentar<T>(Future<T> Function() fazer, {required T senao}) async {
    try {
      await _ligar();
      return await fazer();
    } on MissingPluginException {
      return senao;
    } on PlatformException {
      return senao;
    } on ArgumentError {
      // A hora passou bem no meio da marcação
      return senao;
    }
  }
}
