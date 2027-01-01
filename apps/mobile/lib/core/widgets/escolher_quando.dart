import 'package:kairos/core/dia.dart';
import 'package:material_ui/material_ui.dart';

/// Acima disto, os números não cabem no calendário nem no relógio.
const _maiorTexto = 1.3;

/// Nulo se a pessoa desistir.
Future<Dia?> escolherDia(
  BuildContext context, {
  required String titulo,
  required Dia inicial,
  required Dia primeiro,
  required Dia ultimo,
}) async {
  final deitado = _deitado(context);
  // Senão o teclado voltaria ao fechar
  FocusManager.instance.primaryFocus?.unfocus();
  final escolhido = await showDatePicker(
    context: context,
    helpText: titulo,
    // Deitado, o teclado não deixaria espaço para digitar a data
    initialEntryMode: deitado
        ? DatePickerEntryMode.calendarOnly
        : _textoGrande(context)
        ? DatePickerEntryMode.input
        : DatePickerEntryMode.calendar,
    builder: (context, janela) => _conter(janela!, menor: deitado),
    initialDate: _data(inicial),
    firstDate: _data(primeiro),
    lastDate: _data(ultimo),
  );
  return escolhido == null ? null : diaDe(escolhido);
}

/// Nula se a pessoa desistir.
Future<TimeOfDay?> escolherHora(
  BuildContext context, {
  required String titulo,
  required TimeOfDay inicial,
}) {
  final deitado = _deitado(context);
  FocusManager.instance.primaryFocus?.unfocus();
  return showTimePicker(
    context: context,
    helpText: titulo,
    initialTime: inicial,
    initialEntryMode: deitado
        ? TimePickerEntryMode.dialOnly
        : _textoGrande(context)
        ? TimePickerEntryMode.input
        : TimePickerEntryMode.dial,
    // O app escreve todas as horas assim
    builder: (context, janela) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: _conter(janela!, menor: deitado),
    ),
  );
}

bool _deitado(BuildContext context) {
  final tela = MediaQuery.sizeOf(context);
  return tela.height < 480 && tela.width > tela.height;
}

bool _textoGrande(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > _maiorTexto;

Widget _conter(Widget janela, {required bool menor}) => menor
    ? MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maiorTexto,
        child: janela,
      )
    : janela;

DateTime _data(Dia d) => DateTime(d.ano, d.mes, d.dia);
