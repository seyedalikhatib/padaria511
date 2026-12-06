enum SpecialDayType {
  feriadoNacional,
  feriadoEstadualSp,
  feriadoMunicipalSp,
  eventoNacional,
}

class CalendarSpecialDay {
  final DateTime date;
  final String name;
  final SpecialDayType type;
  final String trafficNote;

  const CalendarSpecialDay({
    required this.date,
    required this.name,
    required this.type,
    required this.trafficNote,
  });

  String get typeLabel => switch (type) {
        SpecialDayType.feriadoNacional => 'Feriado Nacional',
        SpecialDayType.feriadoEstadualSp => 'Feriado Estadual (SP)',
        SpecialDayType.feriadoMunicipalSp => 'Feriado Municipal (São Paulo)',
        SpecialDayType.eventoNacional => 'Evento / Cerimônia Nacional',
      };

  bool get isOfficialHoliday => type != SpecialDayType.eventoNacional;
}

/// Calendário oficial do Brasil, Estado de São Paulo, Cidade de São Paulo
/// e eventos/cerimônias nacionais com fluxo atípico de clientes (qualquer ano)
class SpHolidaysCalendar {
  static final Map<int, Map<String, CalendarSpecialDay>> _cache = {};

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Retorna o feriado/evento da data, ou null se for dia comum
  static CalendarSpecialDay? getSpecialDay(DateTime date) {
    final map = _forYear(date.year);
    return map[_key(date)];
  }

  static bool isSpecialDay(DateTime date) => getSpecialDay(date) != null;

  /// Lista todos os feriados e eventos registrados de um ano em ordem cronológica
  static List<CalendarSpecialDay> listForYear(int year) {
    final list = _forYear(year).values.toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// Próximos feriados/eventos a partir de uma data
  static List<CalendarSpecialDay> upcomingFrom(DateTime fromDate, {int count = 8}) {
    final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final combined = [
      ...listForYear(fromDate.year),
      ...listForYear(fromDate.year + 1),
    ];
    return combined.where((e) => !e.date.isBefore(start)).take(count).toList();
  }

  /// Algoritmo de Meeus/Jones/Butcher para Domingo de Páscoa (calendário gregoriano)
  static DateTime _easterSunday(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(year, month, day);
  }

  /// Encontra o N-ésimo dia da semana em um mês (ex: 2º domingo de maio = Dia das Mães)
  static DateTime _nthWeekdayOfMonth(int year, int month, int weekday, int n) {
    var d = DateTime(year, month, 1);
    while (d.weekday != weekday) {
      d = d.add(const Duration(days: 1));
    }
    return d.add(Duration(days: 7 * (n - 1)));
  }

  static Map<String, CalendarSpecialDay> _forYear(int year) {
    return _cache.putIfAbsent(year, () {
      final map = <String, CalendarSpecialDay>{};

      void add(DateTime date, String name, SpecialDayType type, String note) {
        final norm = DateTime(date.year, date.month, date.day);
        map[_key(norm)] = CalendarSpecialDay(
          date: norm,
          name: name,
          type: type,
          trafficNote: note,
        );
      }

      // 1. Feriados Fixos (Nacional + Estado de SP + Cidade de São Paulo)
      add(DateTime(year, 1, 1), 'Confraternização Universal (Ano Novo)', SpecialDayType.feriadoNacional,
          'Fluxo atípico de feriado nacional.');
      add(DateTime(year, 1, 25), 'Aniversário da Cidade de São Paulo', SpecialDayType.feriadoMunicipalSp,
          'Feriado municipal na capital paulista — movimento de feriado.');
      add(DateTime(year, 4, 21), 'Tiradentes', SpecialDayType.feriadoNacional,
          'Feriado nacional — verificar possível emenda.');
      add(DateTime(year, 5, 1), 'Dia do Trabalho', SpecialDayType.feriadoNacional,
          'Feriado nacional — fluxo reduzido/atípico.');
      add(DateTime(year, 7, 9), 'Revolução Constitucionalista de 1932', SpecialDayType.feriadoEstadualSp,
          'Feriado estadual em São Paulo — fluxo de feriado.');
      add(DateTime(year, 9, 7), 'Independência do Brasil', SpecialDayType.feriadoNacional,
          'Feriado nacional — fluxo atípico.');
      add(DateTime(year, 10, 12), 'Nossa Senhora Aparecida / Dia das Crianças', SpecialDayType.feriadoNacional,
          'Feriado nacional — movimento diferente de dia útil.');
      add(DateTime(year, 11, 2), 'Finados', SpecialDayType.feriadoNacional,
          'Feriado nacional — fluxo atípico.');
      add(DateTime(year, 11, 15), 'Proclamação da República', SpecialDayType.feriadoNacional,
          'Feriado nacional — fluxo atípico.');
      add(DateTime(year, 11, 20), 'Dia da Consciência Negra', SpecialDayType.feriadoNacional,
          'Feriado nacional e municipal em São Paulo.');
      add(DateTime(year, 12, 24), 'Véspera de Natal', SpecialDayType.eventoNacional,
          'Alto fluxo de véspera — demanda concentrada na manhã/tarde.');
      add(DateTime(year, 12, 25), 'Natal', SpecialDayType.feriadoNacional,
          'Feriado nacional — movimento atípico.');
      add(DateTime(year, 12, 31), 'Véspera de Ano Novo', SpecialDayType.eventoNacional,
          'Alto fluxo de véspera — movimento diferenciado.');

      // 2. Datas Móveis (Páscoa, Carnaval, Corpus Christi)
      final easter = _easterSunday(year);
      add(easter.subtract(const Duration(days: 50)), 'Sábado de Carnaval', SpecialDayType.eventoNacional,
          'Cerimônia nacional (Carnaval) — fluxo diferente do sábado comum.');
      add(easter.subtract(const Duration(days: 49)), 'Domingo de Carnaval', SpecialDayType.eventoNacional,
          'Cerimônia nacional (Carnaval) — fluxo atípico.');
      add(easter.subtract(const Duration(days: 48)), 'Segunda-feira de Carnaval', SpecialDayType.eventoNacional,
          'Ponto facultativo / Carnaval — movimento reduzido de escritórios.');
      add(easter.subtract(const Duration(days: 47)), 'Terça-feira de Carnaval', SpecialDayType.eventoNacional,
          'Cerimônia nacional (Carnaval) — comportamento de feriado.');
      add(easter.subtract(const Duration(days: 46)), 'Quarta-feira de Cinzas', SpecialDayType.eventoNacional,
          'Cerimônia nacional — movimento mais fraco pela manhã.');
      add(easter.subtract(const Duration(days: 2)), 'Sexta-feira Santa (Paixão de Cristo)',
          SpecialDayType.feriadoNacional, 'Feriado nacional — movimento de feriado.');
      add(easter, 'Domingo de Páscoa', SpecialDayType.eventoNacional,
          'Evento nacional — movimento diferenciado no domingo.');
      add(easter.add(const Duration(days: 60)), 'Corpus Christi', SpecialDayType.feriadoMunicipalSp,
          'Feriado municipal na cidade de São Paulo — alta chance de emenda na sexta.');

      // 3. Eventos Nacionais de Varejo (Dia das Mães / Dia dos Pais)
      add(_nthWeekdayOfMonth(year, 5, DateTime.sunday, 2), 'Dia das Mães', SpecialDayType.eventoNacional,
          'Evento nacional — maior movimento de famílias pela manhã.');
      add(_nthWeekdayOfMonth(year, 8, DateTime.sunday, 2), 'Dia dos Pais', SpecialDayType.eventoNacional,
          'Evento nacional — maior movimento de famílias pela manhã.');

      return map;
    });
  }
}