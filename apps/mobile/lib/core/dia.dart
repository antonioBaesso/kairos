import 'idioma.dart';

/// Dia do calendário, sem hora nem fuso.
typedef Dia = ({int ano, int mes, int dia});

int compararDias(Dia a, Dia b) => _emUtc(a).compareTo(_emUtc(b));

/// O dia que [data] mostra, sem converter o fuso.
Dia diaDe(DateTime data) => (ano: data.year, mes: data.month, dia: data.day);

Dia somarDias(Dia d, int dias) =>
    diaDe(DateTime.utc(d.ano, d.mes, d.dia + dias));

/// De [de] até [ate]; negativo quando [ate] vem antes.
int diasEntre(Dia de, Dia ate) => _emUtc(ate).difference(_emUtc(de)).inDays;

/// Falso para 30 de fevereiro.
bool diaExiste(Dia d) => diaDe(_emUtc(d)) == d;

/// 1 é segunda e 7 é domingo.
int diaDaSemana(Dia d) => _emUtc(d).weekday;

DateTime _emUtc(Dia d) => DateTime.utc(d.ano, d.mes, d.dia);

/// "28/12/2026" ou, em inglês, "Dec 28, 2026".
String diaEscrito(Dia d) => tr(
  '${mesEmIngles(d.mes)} ${d.dia}, ${d.ano}',
  '${_dois(d.dia)}/${_dois(d.mes)}/${d.ano}',
);

/// "dezembro de 2026" ou "December 2026".
String mesEscrito(int ano, int mes) =>
    tr('${_mesesEmIngles[mes - 1]} $ano', '${_meses[mes - 1]} de $ano');

/// "Dec". Com o mês por extenso, dia e mês não se confundem entre países.
String mesEmIngles(int mes) => _mesesEmIngles[mes - 1].substring(0, 3);

String _dois(int n) => '$n'.padLeft(2, '0');

const _mesesEmIngles = [
  ...['January', 'February', 'March', 'April', 'May', 'June', 'July'],
  ...['August', 'September', 'October', 'November', 'December'],
];

const _meses = [
  ...['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho'],
  ...['agosto', 'setembro', 'outubro', 'novembro', 'dezembro'],
];
