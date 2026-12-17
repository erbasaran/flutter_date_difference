/* Exact JavaScript port of flutter_date_difference v2.0.0 engine
 * (DateDifferenceCalculator, PluralRules, NumeralFormatter, DateDifferenceFormatter, HolidayCalendar)
 * Ensures 100% faithful live outputs across all 52 CLDR locales and 38 national holiday calendars.
 */
(function (global) {
  'use strict';

  const MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  const SEC_PER_MIN = 60;
  const SEC_PER_HOUR = 3600;
  const SEC_PER_DAY = 86400;
  const MS_PER_DAY = 86400000;

  const ALL_UNITS_ORDERED = ['year', 'month', 'week', 'day', 'hour', 'minute', 'second'];

  // ISO weekday: Monday = 1 .. Sunday = 7 (matching Dart's DateTime.weekday)
  function isoWeekday(utcDate) {
    const d = utcDate.getUTCDay();
    return d === 0 ? 7 : d;
  }

  function makeUtcDate(y, m, d, h = 0, min = 0, s = 0, ms = 0) {
    const dt = new Date(Date.UTC(y, m - 1, d, h, min, s, ms));
    dt.setUTCFullYear(y);
    return dt;
  }

  function addUtcDays(utcDate, days) {
    return new Date(utcDate.getTime() + days * MS_PER_DAY);
  }

  function dateKey(utcDate) {
    const y = utcDate.getUTCFullYear();
    const m = String(utcDate.getUTCMonth() + 1).padStart(2, '0');
    const d = String(utcDate.getUTCDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  // ==================== DateDifferenceCalculator ====================
  function isLeapYear(year) {
    return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
  }

  function daysInMonth(year, month) {
    if (month === 2 && isLeapYear(year)) return 29;
    return MONTH_DAYS[month - 1];
  }

  function addMonthsClampedUtc(utcDate, monthsToAdd) {
    const totalMonths = utcDate.getUTCFullYear() * 12 + utcDate.getUTCMonth() + monthsToAdd;
    const adjustedYear =
      totalMonths >= 0 ? Math.floor(totalMonths / 12) : -Math.floor((-totalMonths + 11) / 12);
    const monthIndex = totalMonths - adjustedYear * 12;
    const targetMonth = monthIndex + 1;
    const maxDay = daysInMonth(adjustedYear, targetMonth);
    const targetDay = Math.min(utcDate.getUTCDate(), maxDay);
    return makeUtcDate(
      adjustedYear,
      targetMonth,
      targetDay,
      utcDate.getUTCHours(),
      utcDate.getUTCMinutes(),
      utcDate.getUTCSeconds(),
      utcDate.getUTCMilliseconds()
    );
  }

  function toWallClockUtc(date, isUtc = false) {
    if (isUtc) {
      return makeUtcDate(
        date.getUTCFullYear(),
        date.getUTCMonth() + 1,
        date.getUTCDate(),
        date.getUTCHours(),
        date.getUTCMinutes(),
        date.getUTCSeconds(),
        date.getUTCMilliseconds()
      );
    }
    return makeUtcDate(
      date.getFullYear(),
      date.getMonth() + 1,
      date.getDate(),
      date.getHours(),
      date.getMinutes(),
      date.getSeconds(),
      date.getMilliseconds()
    );
  }

  function calculate(from, to, isUtc = false) {
    const rawMs = to.getTime() - from.getTime();
    let direction;
    let earlier;
    let later;

    if (rawMs === 0) {
      return {
        from,
        to,
        direction: 'present',
        isPast: false,
        isPresent: true,
        isFuture: false,
        years: 0,
        months: 0,
        days: 0,
        weeks: 0,
        daysWithoutWeeks: 0,
        hours: 0,
        minutes: 0,
        seconds: 0,
        durationMs: 0,
        durationSeconds: 0,
        totalDays: 0,
        totalHours: 0,
        totalMinutes: 0,
        totalSeconds: 0,
        iso8601: 'PT0S',
      };
    } else if (rawMs < 0) {
      direction = 'past';
      earlier = to;
      later = from;
    } else {
      direction = 'future';
      earlier = from;
      later = to;
    }

    const absMs = Math.abs(rawMs);
    const e = toWallClockUtc(earlier, isUtc);
    const l = toWallClockUtc(later, isUtc);

    let totalMonths =
      (l.getUTCFullYear() - e.getUTCFullYear()) * 12 + (l.getUTCMonth() - e.getUTCMonth());
    let anchor = addMonthsClampedUtc(e, totalMonths);
    if (anchor.getTime() > l.getTime()) {
      totalMonths -= 1;
      anchor = addMonthsClampedUtc(e, totalMonths);
    }

    const years = Math.floor(totalMonths / 12);
    const months = totalMonths % 12;
    const remSec = Math.floor((l.getTime() - anchor.getTime()) / 1000);

    const days = Math.floor(remSec / SEC_PER_DAY);
    const hours = Math.floor((remSec % SEC_PER_DAY) / SEC_PER_HOUR);
    const minutes = Math.floor((remSec % SEC_PER_HOUR) / SEC_PER_MIN);
    const seconds = remSec % 60;

    const totalSeconds = Math.floor(absMs / 1000);
    const totalMinutes = Math.floor(totalSeconds / 60);
    const totalHours = Math.floor(totalSeconds / 3600);
    const totalDays = Math.floor(totalSeconds / SEC_PER_DAY);

    const iso = toIso8601Duration(years, months, days, hours, minutes, seconds);

    return {
      from,
      to,
      direction,
      isPast: direction === 'past',
      isPresent: direction === 'present',
      isFuture: direction === 'future',
      years,
      months,
      days,
      weeks: Math.floor(days / 7),
      daysWithoutWeeks: days % 7,
      hours,
      minutes,
      seconds,
      durationMs: absMs,
      durationSeconds: totalSeconds,
      totalDays,
      totalHours,
      totalMinutes,
      totalSeconds,
      iso8601: iso,
    };
  }

  function toIso8601Duration(y, mo, d, h, min, s) {
    let datePart = '';
    if (y > 0) datePart += `${y}Y`;
    if (mo > 0) datePart += `${mo}M`;
    if (d > 0) datePart += `${d}D`;
    let timePart = '';
    if (h > 0) timePart += `${h}H`;
    if (min > 0) timePart += `${min}M`;
    if (s > 0) timePart += `${s}S`;
    if (!datePart && !timePart) return 'PT0S';
    return `P${datePart}${timePart ? 'T' + timePart : ''}`;
  }

  function calendarDaysBetween(from, to, isUtc = false) {
    const f = isUtc
      ? makeUtcDate(from.getUTCFullYear(), from.getUTCMonth() + 1, from.getUTCDate())
      : makeUtcDate(from.getFullYear(), from.getMonth() + 1, from.getDate());
    const t = isUtc
      ? makeUtcDate(to.getUTCFullYear(), to.getUTCMonth() + 1, to.getUTCDate())
      : makeUtcDate(to.getFullYear(), to.getMonth() + 1, to.getDate());
    return Math.round((t.getTime() - f.getTime()) / MS_PER_DAY);
  }

  function progress(start, end, current = new Date()) {
    const total = end.getTime() - start.getTime();
    if (total <= 0) return current.getTime() < start.getTime() ? 0 : 1;
    const elapsed = current.getTime() - start.getTime();
    if (elapsed <= 0) return 0;
    if (elapsed >= total) return 1;
    return elapsed / total;
  }

  // ==================== PluralRules ====================
  const PluralRules = {
    otherOnly: () => 'other',
    oneOther: (c) => (Math.abs(c) === 1 ? 'one' : 'other'),
    oneOtherZeroIsOne: (c) => {
      const n = Math.abs(c);
      return n === 0 || n === 1 ? 'one' : 'other';
    },
    eastSlavic: (c) => {
      const n = Math.abs(c);
      const m10 = n % 10;
      const m100 = n % 100;
      if (m10 === 1 && m100 !== 11) return 'one';
      if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'few';
      return 'many';
    },
    polish: (c) => {
      const n = Math.abs(c);
      if (n === 1) return 'one';
      const m10 = n % 10;
      const m100 = n % 100;
      if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'few';
      return 'many';
    },
    czechSlovak: (c) => {
      const n = Math.abs(c);
      if (n === 1) return 'one';
      if (n >= 2 && n <= 4) return 'few';
      return 'other';
    },
    slovenian: (c) => {
      const m100 = Math.abs(c) % 100;
      if (m100 === 1) return 'one';
      if (m100 === 2) return 'two';
      if (m100 === 3 || m100 === 4) return 'few';
      return 'other';
    },
    arabic: (c) => {
      const n = Math.abs(c);
      if (n === 0) return 'zero';
      if (n === 1) return 'one';
      if (n === 2) return 'two';
      const m100 = n % 100;
      if (m100 >= 3 && m100 <= 10) return 'few';
      if (m100 >= 11 && m100 <= 99) return 'many';
      return 'other';
    },
    hebrew: (c) => {
      const n = Math.abs(c);
      if (n === 1) return 'one';
      if (n === 2) return 'two';
      return 'other';
    },
    romanian: (c) => {
      const n = Math.abs(c);
      if (n === 1) return 'one';
      const m100 = n % 100;
      if (n === 0 || (m100 >= 1 && m100 <= 19)) return 'few';
      return 'other';
    },
    lithuanian: (c) => {
      const n = Math.abs(c);
      const m10 = n % 10;
      const m100 = n % 100;
      if (m10 === 1 && (m100 < 11 || m100 > 19)) return 'one';
      if (m10 >= 2 && m10 <= 9 && (m100 < 11 || m100 > 19)) return 'few';
      return 'other';
    },
    latvian: (c) => {
      const n = Math.abs(c);
      const m10 = n % 10;
      const m100 = n % 100;
      if (m10 === 0 || (m100 >= 11 && m100 <= 19)) return 'zero';
      if (m10 === 1 && m100 !== 11) return 'one';
      return 'other';
    },
  };

  // ==================== NumeralFormatter ====================
  const NUMERAL_MAPS = {
    arabicIndic: ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'],
    easternArabicIndic: ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'],
    devanagari: ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'],
    bengali: ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'],
  };

  function formatDigits(str, system) {
    const digits = NUMERAL_MAPS[system];
    if (!digits) return String(str);
    return String(str).replace(/[0-9]/g, (d) => digits[d.charCodeAt(0) - 48]);
  }

  // ==================== DateDifferenceFormatter ====================
  function lowercaseLocaleAware(input, code) {
    if (code === 'tr' || code === 'az') {
      return input.replace(/İ/g, 'i').replace(/I/g, 'ı').toLowerCase();
    }
    return input.toLowerCase();
  }

  function capitalizeFirstLocaleAware(input, code) {
    if (!input) return input;
    const first = input[0];
    const rest = input.slice(1);
    let upperFirst;
    if (code === 'tr' || code === 'az') {
      upperFirst = first === 'i' ? 'İ' : first === 'ı' ? 'I' : first.toUpperCase();
    } else {
      upperFirst = first.toUpperCase();
    }
    return upperFirst + rest;
  }

  function applyFinalCasing(text, locale, casing) {
    if (!text) return text;
    if (casing === 'lower') return lowercaseLocaleAware(text, locale.code);
    if (casing === 'sentence') return capitalizeFirstLocaleAware(text, locale.code);
    return text;
  }

  function labelsFor(locale, unit, isPastRelative, isFutureRelative) {
    if (isPastRelative && locale.pastUnitOverrides && locale.pastUnitOverrides[unit]) {
      return locale.pastUnitOverrides[unit];
    }
    if (isFutureRelative && locale.futureUnitOverrides && locale.futureUnitOverrides[unit]) {
      return locale.futureUnitOverrides[unit];
    }
    if (
      (isPastRelative || isFutureRelative) &&
      locale.relativeUnitOverrides &&
      locale.relativeUnitOverrides[unit]
    ) {
      return locale.relativeUnitOverrides[unit];
    }
    return locale[unit];
  }

  function resolveFullLabel(labels, category) {
    switch (category) {
      case 'zero': return labels.zero ?? labels.other;
      case 'one': return labels.one;
      case 'two': return labels.two ?? labels.few ?? labels.other;
      case 'few': return labels.few ?? labels.other;
      case 'many': return labels.many ?? labels.other;
      default: return labels.other;
    }
  }

  function resolveShortLabel(labels, category) {
    if (category === 'one') return labels.shortOne ?? labels.shortOther ?? labels.compact;
    return labels.shortOther ?? labels.shortOne ?? labels.compact;
  }

  function formatUnit(labels, count, formattedNumber, category, style, numberUnitSeparator) {
    if (style === 'compact') return `${formattedNumber}${labels.compact}`;
    if (style === 'short') {
      return `${formattedNumber}${numberUnitSeparator}${resolveShortLabel(labels, category)}`;
    }
    const label = resolveFullLabel(labels, category);
    if (count === 1 && labels.omitNumberForOne) return label;
    if (count === 2 && labels.omitNumberForTwo && labels.two != null) return label;
    return `${formattedNumber}${numberUnitSeparator}${label}`;
  }

  function formatDigital(diff, locale, options, numeralSystem) {
    const includeDate = diff.years > 0 || diff.months > 0 || diff.days > 0;
    const prefixParts = [];
    if (includeDate) {
      if (diff.years > 0) prefixParts.push(`${formatDigits(diff.years, numeralSystem)}${locale.year.compact}`);
      if (diff.months > 0) prefixParts.push(`${formatDigits(diff.months, numeralSystem)}${locale.month.compact}`);
      if (diff.days > 0) {
        if (options.includeWeeks && diff.weeks > 0) {
          prefixParts.push(`${formatDigits(diff.weeks, numeralSystem)}${locale.week.compact}`);
          if (diff.daysWithoutWeeks > 0) {
            prefixParts.push(`${formatDigits(diff.daysWithoutWeeks, numeralSystem)}${locale.day.compact}`);
          }
        } else {
          prefixParts.push(`${formatDigits(diff.days, numeralSystem)}${locale.day.compact}`);
        }
      }
    }
    const hh = String(diff.hours).padStart(2, '0');
    const mm = String(diff.minutes).padStart(2, '0');
    const ss = String(diff.seconds).padStart(2, '0');
    const clockRaw = options.includeSeconds ? `${hh}:${mm}:${ss}` : `${hh}:${mm}`;
    const clock = formatDigits(clockRaw, numeralSystem);
    return prefixParts.length ? `${prefixParts.join(' ')} ${clock}` : clock;
  }

  function approxSecondsPerUnit(unit) {
    switch (unit) {
      case 'year': return 365.2425 * SEC_PER_DAY;
      case 'month': return 30.436875 * SEC_PER_DAY;
      case 'week': return 7 * SEC_PER_DAY;
      case 'day': return SEC_PER_DAY;
      case 'hour': return SEC_PER_HOUR;
      case 'minute': return SEC_PER_MIN;
      default: return 1;
    }
  }

  function rolloverLimit(unit, hasWeeks) {
    switch (unit) {
      case 'second': return 60;
      case 'minute': return 60;
      case 'hour': return 24;
      case 'day': return hasWeeks ? 7 : null;
      case 'month': return 12;
      default: return null;
    }
  }

  function canCarryInto(child, parent, hasWeeks) {
    switch (child) {
      case 'second': return parent === 'minute';
      case 'minute': return parent === 'hour';
      case 'hour': return parent === 'day';
      case 'day': return hasWeeks && parent === 'week';
      case 'month': return parent === 'year';
      default: return false;
    }
  }

  function incrementWithCarry(values, order, index, hasWeeks) {
    let cur = index;
    while (cur >= 0) {
      const unit = order[cur];
      const nextValue = (values[unit] || 0) + 1;
      const limit = rolloverLimit(unit, hasWeeks);
      if (limit != null && nextValue >= limit && cur > 0) {
        const parent = order[cur - 1];
        if (canCarryInto(unit, parent, hasWeeks)) {
          values[unit] = 0;
          cur -= 1;
          continue;
        }
      }
      values[unit] = nextValue;
      break;
    }
  }

  function extractEntries(diff, options) {
    const hasDatePart = diff.years > 0 || diff.months > 0 || diff.days > 0;
    const active = [];
    if (hasDatePart) {
      active.push('year', 'month');
      if (options.includeWeeks) active.push('week');
      active.push('day');
      if (options.includeTime) {
        active.push('hour', 'minute');
        if (options.includeSeconds) active.push('second');
      }
    } else {
      active.push('hour', 'minute');
      if (options.includeSeconds) active.push('second');
    }
    const vals = {
      year: diff.years,
      month: diff.months,
      week: options.includeWeeks ? diff.weeks : 0,
      day: options.includeWeeks ? diff.daysWithoutWeeks : diff.days,
      hour: diff.hours,
      minute: diff.minutes,
      second: diff.seconds,
    };
    return active.map((u) => ({ unit: u, value: vals[u] || 0 }));
  }

  function applyMaxUnitsAndRounding(diff, entries, options) {
    const nonZeroIdx = [];
    for (let i = 0; i < entries.length; i++) {
      if (entries[i].value > 0) nonZeroIdx.push(i);
    }
    if (!nonZeroIdx.length) return [];
    const maxUnits = options.maxUnits;
    if (maxUnits == null) return nonZeroIdx.map((i) => entries[i]);
    if (!options.round) {
      const take = Math.min(nonZeroIdx.length, maxUnits);
      return nonZeroIdx.slice(0, take).map((i) => entries[i]);
    }
    const hasWeeks = !!options.includeWeeks;
    const fullHierarchy = hasWeeks
      ? ['year', 'month', 'week', 'day', 'hour', 'minute', 'second']
      : ['year', 'month', 'day', 'hour', 'minute', 'second'];
    const fullValues = {
      year: diff.years,
      month: diff.months,
      day: hasWeeks ? diff.daysWithoutWeeks : diff.days,
      hour: diff.hours,
      minute: diff.minutes,
      second: diff.seconds,
    };
    if (hasWeeks) fullValues.week = diff.weeks;

    const cutoffEntryIdx = nonZeroIdx[Math.min(nonZeroIdx.length, maxUnits) - 1];
    const cutoffUnit = entries[cutoffEntryIdx].unit;
    const fullCutoffIdx = fullHierarchy.indexOf(cutoffUnit);
    if (fullCutoffIdx !== -1 && fullCutoffIdx + 1 < fullHierarchy.length) {
      let approx = 0;
      for (let i = fullCutoffIdx + 1; i < fullHierarchy.length; i++) {
        const u = fullHierarchy[i];
        approx += (fullValues[u] || 0) * approxSecondsPerUnit(u);
      }
      const fraction = approx / approxSecondsPerUnit(cutoffUnit);
      if (fraction >= 0.5) {
        incrementWithCarry(fullValues, fullHierarchy, fullCutoffIdx, hasWeeks);
      }
      for (let i = fullCutoffIdx + 1; i < fullHierarchy.length; i++) {
        fullValues[fullHierarchy[i]] = 0;
      }
    }
    const updated = [];
    for (const u of fullHierarchy) {
      if ((fullValues[u] || 0) > 0) updated.push({ unit: u, value: fullValues[u] });
    }
    return updated.slice(0, maxUnits);
  }

  function joinParts(parts, locale, options) {
    if (!parts.length) return '';
    if (parts.length === 1) return parts[0];
    const defaultSep = options.style === 'compact' ? ' ' : locale.unitSeparator;
    const middleSep = options.useConjunction ? locale.listSeparator : defaultSep;
    let finalSep;
    if (options.useConjunction) {
      if (locale.unitSeparator === '') finalSep = locale.conjunction;
      else if (locale.conjunction.endsWith('-')) finalSep = ` ${locale.conjunction}`;
      else finalSep = ` ${locale.conjunction} `;
    } else {
      finalSep = middleSep;
    }
    if (parts.length === 2) return `${parts[0]}${finalSep}${parts[1]}`;
    return `${parts.slice(0, -1).join(middleSep)}${finalSep}${parts[parts.length - 1]}`;
  }

  function wrapModeTemplate(value, diff, locale, mode, isDigital, isSingleUnitOfOne) {
    if (mode === 'difference') return value;
    if (isDigital && mode === 'remaining') return value;
    if (mode === 'elapsed') return locale.agoTemplate.replace('{value}', value);
    if (mode === 'remaining') {
      const tpl =
        isSingleUnitOfOne && locale.remainingSingularTemplate
          ? locale.remainingSingularTemplate
          : locale.remainingTemplate;
      return tpl.replace('{value}', value);
    }
    if (diff.isPast) return locale.agoTemplate.replace('{value}', value);
    if (diff.isFuture) return locale.inFutureTemplate.replace('{value}', value);
    return locale.justNow;
  }

  function format(diff, locale, mode = 'difference', rawOptions = {}) {
    const options = {
      style: 'full',
      maxUnits: null,
      includeWeeks: false,
      includeTime: false,
      includeSeconds: false,
      useRelativeDayNames: false,
      useConjunction: false,
      useLocalizedDigits: null,
      casing: 'localeDefault',
      round: false,
      expiredText: null,
      ...rawOptions,
    };

    const useLoc =
      options.useLocalizedDigits !== null
        ? options.useLocalizedDigits
        : locale.useLocalizedDigitsByDefault;
    const numeralSystem = useLoc ? locale.numeralSystem : 'western';

    if (mode === 'remaining' && diff.isPast) {
      return applyFinalCasing(options.expiredText || locale.expired, locale, options.casing);
    }

    if (options.style === 'digital') {
      const digital = formatDigital(diff, locale, options, numeralSystem);
      return wrapModeTemplate(digital, diff, locale, mode, true, false);
    }

    const thresholdMs = options.includeSeconds ? 1000 : 60000;
    if (diff.durationMs < thresholdMs) {
      const nowText = mode === 'difference' ? locale.now : locale.justNow;
      return applyFinalCasing(nowText, locale, options.casing);
    }

    const entries = extractEntries(diff, options);
    const selected = applyMaxUnitsAndRounding(diff, entries, options);
    if (!selected.length) {
      const nowText = mode === 'difference' ? locale.now : locale.justNow;
      return applyFinalCasing(nowText, locale, options.casing);
    }

    if (
      options.useRelativeDayNames &&
      mode !== 'difference' &&
      selected.length === 1 &&
      selected[0].unit === 'day' &&
      selected[0].value === 1
    ) {
      if (diff.isPast && (mode === 'elapsed' || mode === 'relative')) {
        return applyFinalCasing(locale.yesterday, locale, options.casing);
      }
      if (diff.isFuture && (mode === 'remaining' || mode === 'relative')) {
        return applyFinalCasing(locale.tomorrow, locale, options.casing);
      }
    }

    const isPastRelative = mode === 'elapsed' || (mode === 'relative' && diff.isPast);
    const isFutureRelative = mode === 'relative' && diff.isFuture;
    const pluralFn = PluralRules[locale.pluralRule] || PluralRules.oneOther;

    const formattedParts = selected.map((entry) => {
      const count = entry.value;
      const numStr = formatDigits(count, numeralSystem);
      const category = pluralFn(count);
      const labels = labelsFor(locale, entry.unit, isPastRelative, isFutureRelative);
      let part = formatUnit(
        labels,
        count,
        numStr,
        category,
        options.style,
        locale.numberUnitSeparator
      );
      const shouldLower =
        !locale.preserveNounCase &&
        options.style === 'full' &&
        ((mode !== 'difference' && options.casing === 'localeDefault') ||
          options.casing === 'sentence');
      if (shouldLower) {
        part = lowercaseLocaleAware(part, locale.code);
      }
      return part;
    });

    const isSingleUnitOfOne = selected.length === 1 && selected[0].value === 1;
    const joined = joinParts(formattedParts, locale, options);
    const wrapped = wrapModeTemplate(joined, diff, locale, mode, false, isSingleUnitOfOne);
    return applyFinalCasing(wrapped, locale, options.casing);
  }

  function formatCalendarDay(date, reference, locale, mode = 'relative', options = {}) {
    const dayDelta = calendarDaysBetween(reference, date);
    if (dayDelta === 0) return applyFinalCasing(locale.today, locale, options.casing || 'localeDefault');
    if (dayDelta === -1) {
      if (mode === 'remaining') {
        return applyFinalCasing(options.expiredText || locale.expired, locale, options.casing || 'localeDefault');
      }
      return applyFinalCasing(locale.yesterday, locale, options.casing || 'localeDefault');
    }
    if (dayDelta === 1) {
      if (mode === 'elapsed') {
        return applyFinalCasing(locale.today, locale, options.casing || 'localeDefault');
      }
      return applyFinalCasing(locale.tomorrow, locale, options.casing || 'localeDefault');
    }
    const refMid = makeUtcDate(reference.getFullYear(), reference.getMonth() + 1, reference.getDate());
    const dateMid = makeUtcDate(date.getFullYear(), date.getMonth() + 1, date.getDate());
    const diff = calculate(refMid, dateMid, true);
    return format(diff, locale, mode, {
      ...options,
      includeTime: false,
      includeSeconds: false,
      useRelativeDayNames: false,
    });
  }

  // ==================== HolidayCalculator & HolidayCalendar ====================
  function gregorianEasterSunday(year) {
    const a = year % 19;
    const b = Math.floor(year / 100);
    const c = year % 100;
    const d = Math.floor(b / 4);
    const e = b % 4;
    const f = Math.floor((b + 8) / 25);
    const g = Math.floor((b - f + 1) / 3);
    const h = (19 * a + b - d - g + 15) % 30;
    const i = Math.floor(c / 4);
    const k = c % 4;
    const l = (32 + 2 * e + 2 * i - h - k) % 7;
    const m = Math.floor((a + 11 * h + 22 * l) / 451);
    const month = Math.floor((h + l - 7 * m + 114) / 31);
    const day = ((h + l - 7 * m + 114) % 31) + 1;
    return makeUtcDate(year, month, day);
  }

  function orthodoxEasterSunday(year) {
    const a = year % 4;
    const b = year % 7;
    const c = year % 19;
    const d = (19 * c + 15) % 30;
    const e = (2 * a + 4 * b - d + 34) % 7;
    const julianMonth = Math.floor((d + e + 114) / 31);
    const julianDay = ((d + e + 114) % 31) + 1;
    const century = Math.floor(year / 100);
    const delta = century - Math.floor(century / 4) - 2;
    return addUtcDays(makeUtcDate(year, julianMonth, julianDay), delta);
  }

  function japanVernalEquinox(year) {
    const day = Math.floor(20.8431 + 0.242194 * (year - 1980)) - Math.floor((year - 1980) / 4);
    return makeUtcDate(year, 3, day);
  }

  function japanAutumnalEquinox(year) {
    const day = Math.floor(23.2488 + 0.242194 * (year - 1980)) - Math.floor((year - 1980) / 4);
    return makeUtcDate(year, 9, day);
  }

  function nthWeekdayOfMonth(year, month, weekday, occurrence) {
    if (occurrence === -1) {
      const lastDay = daysInMonth(year, month);
      const lastDate = makeUtcDate(year, month, lastDay);
      const diff = (isoWeekday(lastDate) - weekday + 7) % 7;
      return makeUtcDate(year, month, lastDay - diff);
    }
    const firstDate = makeUtcDate(year, month, 1);
    const diff = (weekday - isoWeekday(firstDate) + 7) % 7;
    const day = 1 + diff + (occurrence - 1) * 7;
    return makeUtcDate(year, month, Math.min(day, daysInMonth(year, month)));
  }

  function weekdayBeforeDate(year, month, day, weekday, inclusive = false) {
    const maxDay = daysInMonth(year, month);
    const anchor = makeUtcDate(year, month, Math.min(day, maxDay));
    let delta = (isoWeekday(anchor) - weekday + 7) % 7;
    if (delta === 0 && !inclusive) delta = 7;
    return addUtcDays(anchor, -delta);
  }

  function weekdayOnOrAfter(year, startMonth, startDay, weekday) {
    const maxDay = daysInMonth(year, startMonth);
    const anchor = makeUtcDate(year, startMonth, Math.min(startDay, maxDay));
    const delta = (weekday - isoWeekday(anchor) + 7) % 7;
    return addUtcDays(anchor, delta);
  }

  function isRuleActiveInYear(rule, year) {
    if (rule.startYear != null && year < rule.startYear) return false;
    if (rule.endYear != null && year > rule.endYear) return false;
    if (rule.intervalYears != null) {
      const anchor = rule.startYear ?? 0;
      if ((year - anchor) % rule.intervalYears !== 0) return false;
    }
    return true;
  }

  function resolveRawRuleDate(rule, year) {
    if (!isRuleActiveInYear(rule, year)) return null;
    switch (rule.type) {
      case 'fixed':
        return makeUtcDate(year, rule.month, Math.min(rule.day, daysInMonth(year, rule.month)));
      case 'nthWeekday':
        return nthWeekdayOfMonth(year, rule.month, rule.weekday, rule.occurrence);
      case 'weekdayBefore':
        return weekdayBeforeDate(year, rule.month, rule.day, rule.weekday, !!rule.inclusive);
      case 'weekdayOnOrAfter':
        return weekdayOnOrAfter(year, rule.startMonth, rule.startDay, rule.weekday);
      case 'easterOffset': {
        const base =
          rule.calendar === 'orthodox'
            ? orthodoxEasterSunday(year)
            : gregorianEasterSunday(year);
        return addUtcDays(base, rule.offsetDays);
      }
      case 'equinox':
        return rule.season === 'vernal' ? japanVernalEquinox(year) : japanAutumnalEquinox(year);
      default:
        return null;
    }
  }

  function needsShift(rawDate, observedRule, weekendSet) {
    const wd = isoWeekday(rawDate);
    switch (observedRule) {
      case 'nearestWeekday': return wd === 6 || wd === 7;
      case 'nextWeekday': return weekendSet.has(wd);
      case 'sundayToNextWeekday':
      case 'sundayToPreviousSaturday': return wd === 7;
      default: return false;
    }
  }

  function applyObservedRule(rawDate, observedRule, weekendSet, occupiedSet) {
    const wd = isoWeekday(rawDate);
    switch (observedRule) {
      case 'nearestWeekday':
        if (wd === 6) return { date: addUtcDays(rawDate, -1), shifted: true };
        if (wd === 7) return { date: addUtcDays(rawDate, 1), shifted: true };
        return { date: rawDate, shifted: false };
      case 'nextWeekday': {
        if (!weekendSet.has(wd)) return { date: rawDate, shifted: false };
        let c = addUtcDays(rawDate, 1);
        while (weekendSet.has(isoWeekday(c)) || occupiedSet.has(dateKey(c))) {
          c = addUtcDays(c, 1);
        }
        return { date: c, shifted: true };
      }
      case 'sundayToNextWeekday': {
        if (wd !== 7) return { date: rawDate, shifted: false };
        let c = addUtcDays(rawDate, 1);
        while (weekendSet.has(isoWeekday(c)) || occupiedSet.has(dateKey(c))) {
          c = addUtcDays(c, 1);
        }
        return { date: c, shifted: true };
      }
      case 'sundayToPreviousSaturday':
        if (wd !== 7) return { date: rawDate, shifted: false };
        return { date: addUtcDays(rawDate, -1), shifted: true };
      default:
        return { date: rawDate, shifted: false };
    }
  }

  const holidayCache = new Map();

  function holidaysForYear(calendar, year) {
    const cacheKey = `${calendar.countryCode}:${year}`;
    if (holidayCache.has(cacheKey)) return holidayCache.get(cacheKey);

    const weekendSet = new Set(calendar.weekendDays || [6, 7]);
    const occupied = new Set();
    const rawEntries = [];

    for (const rule of calendar.rules) {
      const rawDate = resolveRawRuleDate(rule, year);
      if (!rawDate) continue;
      rawEntries.push({ rule, rawDate });
      const obs = rule.observedRule || 'none';
      const stays = obs === 'none' || !needsShift(rawDate, obs, weekendSet);
      if (stays) occupied.add(dateKey(rawDate));
    }

    rawEntries.sort((a, b) => a.rawDate.getTime() - b.rawDate.getTime());
    const resolved = [];

    for (const { rule, rawDate } of rawEntries) {
      const obs = rule.observedRule || 'none';
      const res = applyObservedRule(rawDate, obs, weekendSet, occupied);
      occupied.add(dateKey(res.date));
      if (res.date.getUTCFullYear() === year) {
        resolved.push({
          date: res.date,
          iso: dateKey(res.date),
          weekday: isoWeekday(res.date),
          name: rule.name,
          localName: rule.localName || rule.name,
          countryCode: calendar.countryCode,
          isFixed: rule.type === 'fixed',
          isObserved: res.shifted,
          isBridge: false,
        });
      }
    }

    // Cross-year forward shift
    for (const rule of calendar.rules) {
      if (rule.observedRule !== 'nextWeekday' && rule.observedRule !== 'sundayToNextWeekday') continue;
      const prevRaw = resolveRawRuleDate(rule, year - 1);
      if (!prevRaw || prevRaw.getUTCMonth() + 1 !== 12 || prevRaw.getUTCDate() < 25) continue;
      const res = applyObservedRule(prevRaw, rule.observedRule, weekendSet, occupied);
      if (res.shifted && res.date.getUTCFullYear() === year) {
        occupied.add(dateKey(res.date));
        resolved.push({
          date: res.date,
          iso: dateKey(res.date),
          weekday: isoWeekday(res.date),
          name: rule.name,
          localName: rule.localName || rule.name,
          countryCode: calendar.countryCode,
          isFixed: rule.type === 'fixed',
          isObserved: true,
          isBridge: false,
        });
      }
    }

    // Cross-year backward shift (e.g. US Jan 1 on Saturday observed Dec 31 prior year)
    for (const rule of calendar.rules) {
      if (rule.observedRule !== 'nearestWeekday') continue;
      const nextRaw = resolveRawRuleDate(rule, year + 1);
      if (!nextRaw || nextRaw.getUTCMonth() + 1 !== 1 || nextRaw.getUTCDate() !== 1) continue;
      const res = applyObservedRule(nextRaw, rule.observedRule, weekendSet, occupied);
      if (res.date.getUTCFullYear() === year) {
        resolved.push({
          date: res.date,
          iso: dateKey(res.date),
          weekday: isoWeekday(res.date),
          name: rule.name,
          localName: rule.localName || rule.name,
          countryCode: calendar.countryCode,
          isFixed: rule.type === 'fixed',
          isObserved: true,
          isBridge: false,
        });
      }
    }

    // Sandwich weekday bridging (Japan Kokumin no Kyūjitsu)
    if (calendar.bridgeSandwichWeekdays && resolved.length >= 2) {
      const hSet = new Set(resolved.map((h) => h.iso));
      const bridged = [];
      for (const h of resolved) {
        const nextDay = addUtcDays(h.date, 1);
        const twoLater = addUtcDays(h.date, 2);
        const nextIso = dateKey(nextDay);
        if (
          nextDay.getUTCFullYear() === year &&
          !weekendSet.has(isoWeekday(nextDay)) &&
          !hSet.has(nextIso) &&
          hSet.has(dateKey(twoLater))
        ) {
          hSet.add(nextIso);
          bridged.push({
            date: nextDay,
            iso: nextIso,
            weekday: isoWeekday(nextDay),
            name: calendar.bridgeHolidayName || "Citizens' Holiday",
            localName: calendar.bridgeHolidayLocalName || calendar.bridgeHolidayName || "Citizens' Holiday",
            countryCode: calendar.countryCode,
            isFixed: false,
            isObserved: false,
            isBridge: true,
          });
        }
      }
      resolved.push(...bridged);
    }

    resolved.sort((a, b) => a.date.getTime() - b.date.getTime() || a.name.localeCompare(b.name));
    holidayCache.set(cacheKey, resolved);
    return resolved;
  }

  function holidaysInRange(calendar, startDate, endDate) {
    const s = makeUtcDate(startDate.getFullYear(), startDate.getMonth() + 1, startDate.getDate());
    const e = makeUtcDate(endDate.getFullYear(), endDate.getMonth() + 1, endDate.getDate());
    const earlier = s.getTime() <= e.getTime() ? s : e;
    const later = s.getTime() <= e.getTime() ? e : s;
    const result = [];
    for (let y = earlier.getUTCFullYear(); y <= later.getUTCFullYear(); y++) {
      for (const h of holidaysForYear(calendar, y)) {
        if (h.date.getTime() >= earlier.getTime() && h.date.getTime() <= later.getTime()) {
          result.push(h);
        }
      }
    }
    return result;
  }

  function businessDays(startDate, endDate, calendar = null, inclusive = false) {
    const s = makeUtcDate(startDate.getFullYear(), startDate.getMonth() + 1, startDate.getDate());
    const e = makeUtcDate(endDate.getFullYear(), endDate.getMonth() + 1, endDate.getDate());
    const earlier = s.getTime() <= e.getTime() ? s : e;
    const later = s.getTime() <= e.getTime() ? e : s;
    const rangeStart = inclusive ? earlier : addUtcDays(earlier, 1);
    if (rangeStart.getTime() > later.getTime()) return 0;

    const weekendSet = new Set(calendar ? calendar.weekendDays : [6, 7]);
    const workdaysPerWeek = 7 - weekendSet.size;
    if (workdaysPerWeek <= 0) return 0;

    const totalSpanDays = Math.round((later.getTime() - rangeStart.getTime()) / MS_PER_DAY) + 1;
    const fullWeeks = Math.floor(totalSpanDays / 7);
    const remDays = totalSpanDays % 7;

    let count = fullWeeks * workdaysPerWeek;
    for (let i = 0; i < remDays; i++) {
      if (!weekendSet.has(isoWeekday(addUtcDays(rangeStart, i)))) count += 1;
    }

    if (calendar) {
      const seen = new Set();
      for (const h of holidaysInRange(calendar, rangeStart, later)) {
        if (seen.has(h.iso)) continue;
        seen.add(h.iso);
        if (!weekendSet.has(h.weekday)) count -= 1;
      }
    }
    return Math.max(0, count);
  }

  function nextHoliday(calendar, from = new Date()) {
    const startDay = makeUtcDate(from.getFullYear(), from.getMonth() + 1, from.getDate());
    for (let offset = 0; offset <= 2; offset++) {
      for (const h of holidaysForYear(calendar, startDay.getUTCFullYear() + offset)) {
        if (h.date.getTime() >= startDay.getTime()) return h;
      }
    }
    return null;
  }

  global.FDD_ENGINE = {
    calculate,
    format,
    formatCalendarDay,
    progress,
    calendarDaysBetween,
    isLeapYear,
    daysInMonth,
    holidaysForYear,
    holidaysInRange,
    businessDays,
    nextHoliday,
    gregorianEasterSunday,
    orthodoxEasterSunday,
    isoWeekday,
    dateKey,
  };
})(typeof window !== 'undefined' ? window : globalThis);
