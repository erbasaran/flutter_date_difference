// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_date_difference/flutter_date_difference.dart';

void main() {
  runApp(const DateDifferenceExampleApp());
}

/// Interactive Material 3 showcase app for `flutter_date_difference`.
class DateDifferenceExampleApp extends StatelessWidget {
  /// Creates the example application.
  const DateDifferenceExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Date Difference',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const DateDifferenceShowcasePage(),
    );
  }
}

/// Main interactive showcase page demonstrating date difference, elapsed time,
/// remaining countdowns, calendar day labels, raw durations, age, business
/// days, `FlutterDateDifferenceScope`, and all 52 built-in locales.
class DateDifferenceShowcasePage extends StatefulWidget {
  /// Creates the showcase page.
  const DateDifferenceShowcasePage({super.key});

  @override
  State<DateDifferenceShowcasePage> createState() =>
      _DateDifferenceShowcasePageState();
}

class _DateDifferenceShowcasePageState
    extends State<DateDifferenceShowcasePage> {
  String _selectedLanguage = 'en';
  String _selectedCountry = 'TR';
  DateDifferenceStyle _selectedStyle = DateDifferenceStyle.full;
  bool _includeWeeks = false;
  bool _includeTime = false;
  bool _includeSeconds = false;
  bool _useConjunction = false;
  bool _useRelativeDayNames = true;

  late DateTime _startDate;
  late DateTime _endDate;
  late DateTime _pastEvent;
  late DateTime _futureDeadline;
  late DateTime _birthDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year - 2, now.month, now.day, 9, 30);
    _endDate = now.add(const Duration(days: 45, hours: 6, minutes: 20));
    _pastEvent = now.subtract(const Duration(hours: 3, minutes: 14));
    _futureDeadline = now.add(
      const Duration(days: 2, hours: 5, minutes: 42, seconds: 19),
    );
    _birthDate = DateTime(1995, 5, 15);
  }

  DateDifferenceFormatOptions get _options => DateDifferenceFormatOptions(
        style: _selectedStyle,
        includeWeeks: _includeWeeks,
        includeTime: _includeTime,
        includeSeconds: _includeSeconds,
        useConjunction: _useConjunction,
        useRelativeDayNames: _useRelativeDayNames,
      );

  @override
  Widget build(BuildContext context) {
    final locales = FlutterDateDifference.supportedLocales;
    final sortedCodes = FlutterDateDifference.supportedLanguages;
    final countries = HolidayCalendars.supportedCountries;

    return FlutterDateDifferenceScope(
      language: _selectedLanguage,
      country: _selectedCountry,
      options: _options,
      child: Builder(
        builder: (context) {
          final engine = FlutterDateDifference.of(context);
          final now = DateTime.now();
          final betweenDiff = engine.difference(_startDate, _endDate);
          final workDays = engine.businessDays(_startDate, _endDate);
          final ratio = engine.progress(_startDate, _endDate);
          final activeCalendar = HolidayCalendars.of(_selectedCountry)!;
          final yearHolidays = activeCalendar.holidaysForYear(now.year);
          final nextHoliday = activeCalendar.nextHoliday(from: now);

          return Scaffold(
            appBar: AppBar(
              title: const Text('Flutter Date Difference'),
              centerTitle: false,
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                _SectionCard(
                  title: 'Language & Formatting Options',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedLanguage,
                        decoration: const InputDecoration(
                          labelText: 'Language (52 built-in)',
                          border: OutlineInputBorder(),
                        ),
                        items: sortedCodes.map((code) {
                          final locale = locales[code]!;
                          return DropdownMenuItem<String>(
                            value: code,
                            child: Text(
                              '${locale.nativeName} — ${locale.name} ($code)',
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedLanguage = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<DateDifferenceStyle>(
                        segments: const <ButtonSegment<DateDifferenceStyle>>[
                          ButtonSegment<DateDifferenceStyle>(
                            value: DateDifferenceStyle.full,
                            label: Text('Full'),
                          ),
                          ButtonSegment<DateDifferenceStyle>(
                            value: DateDifferenceStyle.short,
                            label: Text('Short'),
                          ),
                          ButtonSegment<DateDifferenceStyle>(
                            value: DateDifferenceStyle.compact,
                            label: Text('Compact'),
                          ),
                          ButtonSegment<DateDifferenceStyle>(
                            value: DateDifferenceStyle.digital,
                            label: Text('Digital'),
                          ),
                        ],
                        selected: <DateDifferenceStyle>{_selectedStyle},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedStyle = selection.first);
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: <Widget>[
                          FilterChip(
                            label: const Text('Weeks'),
                            selected: _includeWeeks,
                            onSelected: (v) =>
                                setState(() => _includeWeeks = v),
                          ),
                          FilterChip(
                            label: const Text('Time'),
                            selected: _includeTime,
                            onSelected: (v) => setState(() => _includeTime = v),
                          ),
                          FilterChip(
                            label: const Text('Seconds'),
                            selected: _includeSeconds,
                            onSelected: (v) =>
                                setState(() => _includeSeconds = v),
                          ),
                          FilterChip(
                            label: const Text('Conjunction'),
                            selected: _useConjunction,
                            onSelected: (v) =>
                                setState(() => _useConjunction = v),
                          ),
                          FilterChip(
                            label: const Text('Yesterday / Tomorrow'),
                            selected: _useRelativeDayNames,
                            onSelected: (v) =>
                                setState(() => _useRelativeDayNames = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Date Difference (Between Two Dates)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        engine.calculate(_startDate, _endDate),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text('ISO-8601: ${betweenDiff.toIso8601Duration()}'),
                      Text('Total Days: ${betweenDiff.totalDays}'),
                      Text('Business Days: $workDays'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: ratio),
                      const SizedBox(height: 4),
                      Text(
                        'Interval progress: ${(ratio * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Elapsed Time (Live via Scope)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DateDifferenceText.elapsed(
                        _pastEvent,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Calendar days: '
                        '${engine.calendarDay(now.subtract(const Duration(days: 1)))} · '
                        '${engine.calendarDay(now)} · '
                        '${engine.calendarDay(now.add(const Duration(days: 1)))}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Remaining Time & Duration Formatting',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DateDifferenceText.remaining(
                        _futureDeadline,
                        options: DateDifferenceFormatOptions.countdown,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      DateDifferenceText.remaining(
                        _futureDeadline,
                        options: DateDifferenceFormatOptions.digitalCountdown,
                        style: Theme.of(
                          context,
                        )
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Raw Duration (2h 35m): '
                        '${engine.formatDuration(const Duration(hours: 2, minutes: 35))}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Country Public Holidays & Working Days (38 built-in)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCountry,
                        decoration: const InputDecoration(
                          labelText: 'Country Calendar',
                          border: OutlineInputBorder(),
                        ),
                        items: countries.map((code) {
                          final cal = HolidayCalendars.of(code)!;
                          return DropdownMenuItem<String>(
                            value: code,
                            child: Text(
                              '${cal.nativeCountryName} — ${cal.countryName} ($code)',
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedCountry = value);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${now.year} statutory holidays: ${yearHolidays.length}',
                      ),
                      if (nextHoliday != null)
                        Text(
                          'Next holiday: ${nextHoliday.localName} '
                          '(${engine.calendarDay(nextHoliday.date, now: now)})',
                        ),
                      Text(
                        'Working days in selected range ($_selectedCountry): $workDays',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Age & Next Anniversary',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Age (1995-05-15): ${engine.age(_birthDate)} '
                        '(${engine.ageInYears(_birthDate)} yrs)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Next birthday: '
                        '${engine.remaining(engine.nextAnniversary(_birthDate))}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
