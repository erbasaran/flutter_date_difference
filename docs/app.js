/* Minimal developer documentation controller for flutter_date_difference */
(function () {
  'use strict';

  const { locales, calendars } = window.FDD_DATA;
  const E = window.FDD_ENGINE;

  const LOCALE_CODES = Object.keys(locales).sort();
  const COUNTRY_CODES = Object.keys(calendars).sort();
  const WEEKDAY_SHORT = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  const LOCALE_ALIASES = {
    zh_hant: 'zh-tw zh-hk zh-mo traditional taiwan hong kong',
    zh: 'zh-cn zh-sg simplified mandarin',
    no: 'nb nn bokmal nynorsk',
    fil: 'tl tagalog',
    he: 'iw',
    id: 'in',
    hr: 'bs me',
    fa: 'prs farsi',
    tr: 'turkiye turkce',
  };

  const COUNTRY_ALIASES = {
    GB: 'uk united kingdom britain gbr',
    AE: 'uae dubai emirates are',
    US: 'usa america',
    TR: 'turkiye turkey tur',
    DE: 'deutschland germany deu',
    JP: 'japan nippon jpn',
    KR: 'south korea kor',
    SA: 'saudi arabia sau',
  };

  // ==================== Utilities & Dart Syntax Highlighting ====================
  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  const DART_KEYWORDS = new Set([
    'import', 'final', 'const', 'var', 'void', 'return', 'true', 'false', 'null',
    'class', 'extends', 'if', 'else', 'for', 'in', 'new', 'async', 'await',
  ]);
  const DART_TYPES = new Set([
    'FlutterDateDifference', 'FlutterDateDifferenceScope', 'DateDifference',
    'DateDifferenceFormatOptions', 'DateDifferenceStyle', 'DateDifferenceMode',
    'DateDifferenceUnit', 'DateDifferenceCasing', 'DateDifferenceText',
    'DateDifferenceBuilder', 'HolidayCalendars', 'HolidayCalendar', 'PublicHoliday',
    'DateTime', 'Duration', 'Stream', 'String', 'Text', 'MyApp',
  ]);

  function highlightDart(code) {
    const tokenRe =
      /(\/\/[^\n]*|'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|\b\d+(?:\.\d+)?\b|\b[A-Za-z_][A-Za-z0-9_]*\b)/g;
    let out = '';
    let last = 0;
    let m;
    while ((m = tokenRe.exec(code)) !== null) {
      if (m.index > last) out += escapeHtml(code.slice(last, m.index));
      const tok = m[0];
      if (tok.startsWith('//')) out += `<span class="syn-cm">${escapeHtml(tok)}</span>`;
      else if (tok.startsWith("'") || tok.startsWith('"')) out += `<span class="syn-str">${escapeHtml(tok)}</span>`;
      else if (/^\d/.test(tok)) out += `<span class="syn-num">${escapeHtml(tok)}</span>`;
      else if (DART_KEYWORDS.has(tok)) out += `<span class="syn-kw">${escapeHtml(tok)}</span>`;
      else if (DART_TYPES.has(tok)) out += `<span class="syn-ty">${escapeHtml(tok)}</span>`;
      else if (code[m.index + tok.length] === '(') out += `<span class="syn-fn">${escapeHtml(tok)}</span>`;
      else out += escapeHtml(tok);
      last = tokenRe.lastIndex;
    }
    if (last < code.length) out += escapeHtml(code.slice(last));
    return out;
  }

  async function copyText(text, btn) {
    try {
      await navigator.clipboard.writeText(text);
    } catch (_) {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.style.position = 'fixed';
      ta.style.opacity = '0';
      document.body.appendChild(ta);
      ta.select();
      document.execCommand('copy');
      ta.remove();
    }
    if (btn) {
      const prev = btn.textContent;
      btn.classList.add('copied');
      btn.textContent = 'Copied';
      setTimeout(() => {
        btn.classList.remove('copied');
        btn.textContent = prev;
      }, 1400);
    }
  }

  function parseDateInput(str) {
    const [y, m, d] = str.split('-').map(Number);
    return new Date(y, m - 1, d, 0, 0, 0);
  }

  function formatWeekend(days) {
    return [...days].sort((a, b) => a - b).map((d) => WEEKDAY_SHORT[d]).join('–');
  }

  // ==================== Theme, Sidebar Drawer, Scroll-Spy, Copy & Code Tabs ====================
  function initShell() {
    // Highlight all static Dart code blocks
    document.querySelectorAll('code[data-lang="dart"]').forEach((el) => {
      const raw = el.textContent;
      el.dataset.raw = raw;
      el.innerHTML = highlightDart(raw);
    });

    // Copy buttons
    document.querySelectorAll('[data-copy]').forEach((btn) => {
      btn.addEventListener('click', () => copyText(btn.getAttribute('data-copy'), btn));
    });
    document.querySelectorAll('[data-copy-target]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const el = document.getElementById(btn.getAttribute('data-copy-target'));
        if (el) copyText(el.dataset.raw || el.textContent, btn);
      });
    });

    // Theme toggle
    const root = document.documentElement;
    const iconSun = document.getElementById('iconSun');
    const iconMoon = document.getElementById('iconMoon');
    function syncThemeIcons() {
      const isDark = root.getAttribute('data-theme') === 'dark';
      iconSun.style.display = isDark ? 'block' : 'none';
      iconMoon.style.display = isDark ? 'none' : 'block';
    }
    syncThemeIcons();
    document.getElementById('themeToggle').addEventListener('click', () => {
      const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      try { localStorage.setItem('fdd-theme', next); } catch (_) {}
      syncThemeIcons();
    });

    // Mobile sidebar drawer
    const sidebar = document.getElementById('sidebar');
    const backdrop = document.getElementById('sidebarBackdrop');
    const menuBtn = document.getElementById('menuBtn');
    function setDrawer(open) {
      sidebar.classList.toggle('open', open);
      backdrop.classList.toggle('open', open);
      menuBtn.setAttribute('aria-expanded', String(open));
    }
    menuBtn.addEventListener('click', () => setDrawer(!sidebar.classList.contains('open')));
    backdrop.addEventListener('click', () => setDrawer(false));
    sidebar.querySelectorAll('a').forEach((a) => {
      a.addEventListener('click', () => setDrawer(false));
    });

    // Scroll-spy for sidebar links
    const navLinks = [...sidebar.querySelectorAll('.sidebar__link')];
    const sections = navLinks
      .map((a) => document.querySelector(a.getAttribute('href')))
      .filter(Boolean);

    function updateActiveNav() {
      let currentId = sections[0]?.id || 'overview';
      const offset = 110;
      for (const sec of sections) {
        if (sec.getBoundingClientRect().top <= offset) {
          currentId = sec.id;
        }
      }
      navLinks.forEach((a) => {
        a.classList.toggle('active', a.getAttribute('href') === `#${currentId}`);
      });
    }
    window.addEventListener('scroll', updateActiveNav, { passive: true });
    updateActiveNav();

    // Generic code tabs (e.g., Formatting Modes)
    document.querySelectorAll('[data-code-tabs]').forEach((bar) => {
      const group = bar.getAttribute('data-code-tabs');
      bar.addEventListener('click', (e) => {
        const tab = e.target.closest('[data-tab]');
        if (!tab) return;
        const key = tab.getAttribute('data-tab');
        bar.querySelectorAll('[data-tab]').forEach((t) => t.classList.toggle('active', t === tab));
        document.querySelectorAll(`[data-tab-panel^="${group}:"]`).forEach((panel) => {
          panel.style.display = panel.getAttribute('data-tab-panel') === `${group}:${key}` ? 'block' : 'none';
        });
      });
    });
  }

  // ==================== Interactive Playground ====================
  const pgState = {
    mode: 'difference',
    lang: 'en',
    style: 'full',
    includeWeeks: false,
    includeTime: false,
    includeSeconds: false,
    useConjunction: false,
    useRelativeDayNames: true,
    round: false,
    westernDigits: false,
    maxUnits: null,
    casing: 'localeDefault',
    offsetSeconds: -3 * 3600,
    countdownTargetMs: Date.now() + (2 * 86400 + 5 * 3600 + 30 * 60 + 15) * 1000,
    countdownExpired: false,
  };

  const OFFSET_PRESETS = {
    elapsed: [
      { label: '25s ago', sec: -25 },
      { label: '1m ago', sec: -60 },
      { label: '42m ago', sec: -42 * 60 },
      { label: '3h ago', sec: -3 * 3600 },
      { label: '1d ago', sec: -86400 },
      { label: '2d ago', sec: -2 * 86400 },
      { label: '6mo ago', sec: -183 * 86400 },
    ],
    remaining: [
      { label: '+45s (live)', sec: 45 },
      { label: '+2h 15m (live)', sec: 2 * 3600 + 15 * 60 + 22 },
      { label: '+1 day', sec: 86400 + 120 },
      { label: '+2d 5h 30m (live)', sec: 2 * 86400 + 5 * 3600 + 30 * 60 + 15 },
      { label: 'Expired (-5m)', sec: -300 },
    ],
    relative: [
      { label: '-5 days', sec: -5 * 86400 },
      { label: '-1 day', sec: -86400 },
      { label: 'Now', sec: 0 },
      { label: '+1 day', sec: 86400 },
      { label: '+1 hour', sec: 3600 },
      { label: '+4 days', sec: 4 * 86400 },
    ],
  };

  let pgLastDart = '';

  function applyDatePreset(key) {
    const startEl = document.getElementById('pgStart');
    const endEl = document.getElementById('pgEnd');
    if (key === 'span') {
      startEl.value = '2023-01-01T09:00:00';
      endEl.value = '2026-05-28T14:30:00';
    } else if (key === 'clamp') {
      startEl.value = '2025-01-31T12:00:00';
      endEl.value = '2025-02-28T12:00:00';
    } else if (key === 'leap') {
      startEl.value = '2024-02-29T10:00:00';
      endEl.value = '2025-02-28T10:00:00';
    } else if (key === 'twoDays') {
      startEl.value = '2026-06-10T12:00:00';
      endEl.value = '2026-06-12T12:00:00';
    } else if (key === 'subDay') {
      startEl.value = '2026-06-10T09:00:00';
      endEl.value = '2026-06-10T13:35:18';
    }
  }

  function generateDart(loc, start, end) {
    const opts = [];
    if (pgState.style !== 'full') opts.push(`  style: DateDifferenceStyle.${pgState.style},`);
    if (pgState.maxUnits) opts.push(`  maxUnits: ${pgState.maxUnits},`);
    if (pgState.includeWeeks) opts.push('  includeWeeks: true,');
    if (pgState.includeTime) opts.push('  includeTime: true,');
    if (pgState.includeSeconds) opts.push('  includeSeconds: true,');
    if (pgState.useConjunction) opts.push('  useConjunction: true,');
    if (pgState.useRelativeDayNames && pgState.mode !== 'difference') {
      opts.push('  useRelativeDayNames: true,');
    }
    if (pgState.round) opts.push('  round: true,');
    if (pgState.westernDigits) opts.push('  useLocalizedDigits: false,');
    if (pgState.casing !== 'localeDefault') {
      opts.push(`  casing: DateDifferenceCasing.${pgState.casing},`);
    }

    const optBlock = opts.length
      ? `,\n  options: const DateDifferenceFormatOptions(\n${opts.join('\n')}\n  )`
      : '';

    const fmtDate = (d) =>
      d.getSeconds() > 0
        ? `DateTime(${d.getFullYear()}, ${d.getMonth() + 1}, ${d.getDate()}, ${d.getHours()}, ${d.getMinutes()}, ${d.getSeconds()})`
        : `DateTime(${d.getFullYear()}, ${d.getMonth() + 1}, ${d.getDate()}, ${d.getHours()}, ${d.getMinutes()})`;

    if (pgState.mode === 'difference') {
      return `final dd = FlutterDateDifference(language: '${loc.code}');\ndd.calculate(\n  ${fmtDate(start)},\n  ${fmtDate(end)}${optBlock},\n);`;
    }
    if (pgState.mode === 'elapsed') {
      return `final dd = FlutterDateDifference(language: '${loc.code}');\ndd.elapsed(DateTime.now().subtract(const Duration(seconds: ${Math.abs(pgState.offsetSeconds)}))${optBlock});`;
    }
    if (pgState.mode === 'remaining') {
      const targetExpr = pgState.countdownExpired
        ? 'DateTime.now().subtract(const Duration(minutes: 5))'
        : `DateTime.now().add(const Duration(seconds: ${Math.max(1, Math.round((pgState.countdownTargetMs - Date.now()) / 1000))}))`;
      return `final dd = FlutterDateDifference(language: '${loc.code}');\ndd.remaining(${targetExpr}${optBlock});`;
    }
    const delta = pgState.offsetSeconds;
    const relExpr =
      delta === 0
        ? 'DateTime.now()'
        : delta < 0
        ? `DateTime.now().subtract(const Duration(seconds: ${Math.abs(delta)}))`
        : `DateTime.now().add(const Duration(seconds: ${delta}))`;
    return `final dd = FlutterDateDifference(language: '${loc.code}');\ndd.relative(${relExpr}${optBlock});`;
  }

  function renderPlayground() {
    const loc = locales[pgState.lang] || locales.en;
    const now = new Date();
    let start;
    let end;
    let diff;

    if (pgState.mode === 'difference') {
      const sVal = document.getElementById('pgStart').value;
      const eVal = document.getElementById('pgEnd').value;
      start = sVal ? new Date(sVal) : new Date(2023, 0, 1, 9, 0);
      end = eVal ? new Date(eVal) : new Date(2026, 4, 28, 14, 30);
      diff = E.calculate(start, end);
    } else if (pgState.mode === 'remaining') {
      start = now;
      end = pgState.countdownExpired
        ? new Date(now.getTime() - 5 * 60 * 1000)
        : new Date(pgState.countdownTargetMs);
      diff = E.calculate(start, end);
    } else {
      start = now;
      end = new Date(now.getTime() + pgState.offsetSeconds * 1000);
      diff = E.calculate(start, end);
    }

    const opts = {
      style: pgState.style,
      maxUnits: pgState.maxUnits,
      includeWeeks: pgState.includeWeeks,
      includeTime: pgState.includeTime,
      includeSeconds: pgState.includeSeconds,
      useConjunction: pgState.useConjunction,
      useRelativeDayNames: pgState.useRelativeDayNames,
      round: pgState.round,
      useLocalizedDigits: pgState.westernDigits ? false : null,
      casing: pgState.casing,
    };

    const formatted = E.format(diff, loc, pgState.mode, opts);
    const resEl = document.getElementById('pgResult');
    resEl.textContent = formatted;
    resEl.setAttribute('dir', loc.isRtl && pgState.style !== 'digital' ? 'rtl' : 'ltr');
    resEl.classList.toggle('mono', pgState.style === 'digital');

    document.getElementById('pgModeLabel').textContent =
      pgState.mode === 'difference' ? 'calculate()' : `${pgState.mode}()`;
    document.getElementById('pgLocaleInfo').textContent =
      `${loc.code} · ${loc.pluralRule}${loc.isRtl ? ' · RTL' : ''}`;

    const calNote = document.getElementById('pgCalDayNote');
    if (pgState.mode === 'relative') {
      calNote.style.display = 'block';
      calNote.innerHTML = `<code>calendarDay()</code> → <strong>${escapeHtml(E.formatCalendarDay(end, now, loc, 'relative', opts))}</strong>`;
    } else {
      calNote.style.display = 'none';
    }

    document.getElementById('pgIso').textContent = diff.iso8601;
    document.getElementById('pgTotalDays').textContent = diff.totalDays.toLocaleString();
    document.getElementById('pgDirection').textContent = diff.direction;

    pgLastDart = generateDart(loc, start, end);
    document.getElementById('pgCode').innerHTML = highlightDart(pgLastDart);
  }

  function renderOffsetPresets() {
    const wrap = document.getElementById('pgOffsetPresets');
    const list = OFFSET_PRESETS[pgState.mode] || [];
    const defaultIdx = pgState.mode === 'relative' ? 5 : 3;
    wrap.innerHTML = list
      .map(
        (item, idx) =>
          `<button type="button" class="pill-btn ${idx === defaultIdx ? 'active' : ''}" data-offset-sec="${item.sec}">${escapeHtml(item.label)}</button>`
      )
      .join('');
    const active = wrap.querySelector('.active') || wrap.querySelector('button');
    if (active) {
      const sec = Number(active.getAttribute('data-offset-sec'));
      if (pgState.mode === 'remaining') {
        pgState.countdownExpired = sec < 0;
        pgState.countdownTargetMs = Date.now() + sec * 1000;
      } else {
        pgState.offsetSeconds = sec;
      }
    }
  }

  function syncPlaygroundCheckboxes() {
    document.querySelectorAll('#pgCheckboxes input[data-pg-opt]').forEach((cb) => {
      cb.checked = !!pgState[cb.getAttribute('data-pg-opt')];
    });
  }

  function initPlayground() {
    const langSel = document.getElementById('pgLang');
    langSel.innerHTML = LOCALE_CODES.map((code) => {
      const l = locales[code];
      return `<option value="${code}">${escapeHtml(l.nativeName)} — ${escapeHtml(l.name)} (${code})</option>`;
    }).join('');
    langSel.value = pgState.lang;
    langSel.addEventListener('change', () => {
      pgState.lang = langSel.value;
      renderPlayground();
    });

    document.getElementById('pgModeTabs').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-pg-mode]');
      if (!btn) return;
      pgState.mode = btn.getAttribute('data-pg-mode');
      document.querySelectorAll('#pgModeTabs .tab').forEach((t) => t.classList.toggle('active', t === btn));
      const isDiff = pgState.mode === 'difference';
      document.getElementById('pgDateGroup').style.display = isDiff ? 'flex' : 'none';
      document.getElementById('pgOffsetGroup').style.display = isDiff ? 'none' : 'flex';
      if (pgState.mode === 'remaining') {
        pgState.includeTime = true;
        pgState.includeSeconds = true;
        syncPlaygroundCheckboxes();
      }
      if (!isDiff) renderOffsetPresets();
      renderPlayground();
    });

    applyDatePreset('span');
    document.getElementById('pgStart').addEventListener('input', renderPlayground);
    document.getElementById('pgEnd').addEventListener('input', renderPlayground);

    document.getElementById('pgDatePresets').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-preset]');
      if (!btn) return;
      document.querySelectorAll('#pgDatePresets .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      applyDatePreset(btn.getAttribute('data-preset'));
      renderPlayground();
    });

    document.getElementById('pgOffsetPresets').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-offset-sec]');
      if (!btn) return;
      document.querySelectorAll('#pgOffsetPresets .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      const sec = Number(btn.getAttribute('data-offset-sec'));
      if (pgState.mode === 'remaining') {
        pgState.countdownExpired = sec < 0;
        pgState.countdownTargetMs = Date.now() + sec * 1000;
      } else {
        pgState.offsetSeconds = sec;
      }
      renderPlayground();
    });

    document.getElementById('pgStyleGroup').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-pg-style]');
      if (!btn) return;
      pgState.style = btn.getAttribute('data-pg-style');
      document.querySelectorAll('#pgStyleGroup .seg-btn').forEach((b) => b.classList.toggle('active', b === btn));
      renderPlayground();
    });

    document.getElementById('pgCheckboxes').addEventListener('change', (e) => {
      const cb = e.target.closest('input[data-pg-opt]');
      if (!cb) return;
      pgState[cb.getAttribute('data-pg-opt')] = cb.checked;
      renderPlayground();
    });

    document.getElementById('pgMaxUnits').addEventListener('change', (e) => {
      pgState.maxUnits = e.target.value ? Number(e.target.value) : null;
      renderPlayground();
    });
    document.getElementById('pgCasing').addEventListener('change', (e) => {
      pgState.casing = e.target.value;
      renderPlayground();
    });
    document.getElementById('pgCopyBtn').addEventListener('click', (e) => {
      copyText(pgLastDart, e.currentTarget);
    });

    renderPlayground();
  }

  // ==================== 52 Languages Table ====================
  const langState = { query: '', group: 'all', scenario: 'diff' };

  function langSample(loc, scenario) {
    const ref = new Date(2026, 5, 15, 12, 0, 0);
    if (scenario === 'diff') {
      return E.format(E.calculate(new Date(2024, 2, 10, 12), new Date(2026, 5, 15, 12)), loc, 'difference');
    }
    if (scenario === 'elapsed2d') return E.format(E.calculate(ref, new Date(2026, 5, 13, 12)), loc, 'elapsed');
    if (scenario === 'remaining1d') return E.format(E.calculate(ref, new Date(2026, 5, 16, 12)), loc, 'remaining');
    if (scenario === 'future3h') return E.format(E.calculate(ref, new Date(2026, 5, 15, 15)), loc, 'relative');
    return `${loc.yesterday} · ${loc.today} · ${loc.tomorrow}`;
  }

  function renderLanguagesTable() {
    const tbody = document.getElementById('langTableBody');
    const q = langState.query.trim().toLowerCase();

    const filtered = LOCALE_CODES.filter((code) => {
      const l = locales[code];
      if (langState.group === 'rtl' && !l.isRtl) return false;
      if (langState.group === 'numerals' && l.numeralSystem === 'western') return false;
      if (
        langState.group !== 'all' &&
        langState.group !== 'rtl' &&
        langState.group !== 'numerals' &&
        l.group !== langState.group
      ) {
        return false;
      }
      if (!q) return true;
      const hay = `${l.code} ${l.name} ${l.nativeName} ${l.group} ${LOCALE_ALIASES[code] || ''}`.toLowerCase();
      return hay.includes(q);
    });

    document.getElementById('langCount').textContent = `${filtered.length} / ${LOCALE_CODES.length}`;

    if (!filtered.length) {
      tbody.innerHTML = `<tr><td colspan="5" style="text-align:center; padding:24px; color:var(--text-subtle);">No matching languages for "${escapeHtml(langState.query)}".</td></tr>`;
      return;
    }

    tbody.innerHTML = filtered
      .map((code) => {
        const l = locales[code];
        const sample = langSample(l, langState.scenario);
        const notes = [];
        if (l.isRtl) notes.push('<span class="tag tag--warn">RTL</span>');
        if (l.numeralSystem !== 'western') notes.push(`<span class="tag tag--accent">${escapeHtml(l.numeralSystem)}</span>`);
        if (l.pluralRule !== 'oneOther' && l.pluralRule !== 'otherOnly') {
          notes.push(`<span class="tag">${escapeHtml(l.pluralRule)}</span>`);
        }
        return `
          <tr data-pick-lang="${escapeHtml(l.code)}" title="Load ${escapeHtml(l.name)} in Playground">
            <td><code>${escapeHtml(l.code)}</code></td>
            <td>${escapeHtml(l.name)}</td>
            <td style="font-weight:500;">${escapeHtml(l.nativeName)}</td>
            <td dir="${l.isRtl ? 'rtl' : 'ltr'}" style="font-weight:500;">${escapeHtml(sample)}</td>
            <td>${notes.join(' ') || `<span style="color:var(--text-subtle); font-size:0.78rem;">${escapeHtml(l.group)}</span>`}</td>
          </tr>
        `;
      })
      .join('');
  }

  function loadLangInPlayground(code) {
    if (!locales[code]) return;
    pgState.lang = code;
    document.getElementById('pgLang').value = code;
    renderPlayground();
    document.getElementById('playground').scrollIntoView({ behavior: 'smooth' });
  }

  function initLanguagesTable() {
    document.getElementById('langSearch').addEventListener('input', (e) => {
      langState.query = e.target.value;
      renderLanguagesTable();
    });
    document.getElementById('langGroupPills').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-lang-group]');
      if (!btn) return;
      langState.group = btn.getAttribute('data-lang-group');
      document.querySelectorAll('#langGroupPills .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      renderLanguagesTable();
    });
    document.getElementById('langScenarioPills').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-lang-scenario]');
      if (!btn) return;
      langState.scenario = btn.getAttribute('data-lang-scenario');
      document.querySelectorAll('#langScenarioPills .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      renderLanguagesTable();
    });
    document.getElementById('langTableBody').addEventListener('click', (e) => {
      const row = e.target.closest('[data-pick-lang]');
      if (row) loadLangInPlayground(row.getAttribute('data-pick-lang'));
    });
    renderLanguagesTable();
  }

  // ==================== 38 Holiday Calendars & Business Days ====================
  const holState = {
    query: '',
    region: 'all',
    year: 2026,
    bdayCountry: 'TR',
    selectedCountry: null,
  };

  let detailDartRaw = '';

  function renderBusinessDays() {
    const cal = calendars[holState.bdayCountry] || calendars.TR;
    const start = parseDateInput(document.getElementById('bdStart').value || '2026-04-01');
    const end = parseDateInput(document.getElementById('bdEnd').value || '2026-05-31');
    const inclusive = document.getElementById('bdInclusive').checked;

    const workdays = E.businessDays(start, end, cal, inclusive);
    const inRange = E.holidaysInRange(cal, start, end);
    const nextH = E.nextHoliday(cal, new Date());

    document.getElementById('bdWorkdays').textContent = `${workdays}`;
    document.getElementById('bdHolCount').textContent = `${inRange.length}`;
    document.getElementById('bdWeekend').textContent = formatWeekend(cal.weekendDays);
    document.getElementById('bdNext').textContent = nextH ? `${nextH.iso} · ${nextH.localName}` : '—';

    const listEl = document.getElementById('bdRangeList');
    if (!inRange.length) {
      listEl.innerHTML = `<span style="color:var(--text-subtle);">No statutory holidays in this range.</span>`;
    } else {
      listEl.innerHTML = inRange
        .map((h) => `<span class="tag">${h.iso} ${escapeHtml(h.localName)}</span>`)
        .join('');
    }
  }

  function showCountryDetail(code) {
    const cal = calendars[code];
    if (!cal) return;
    holState.selectedCountry = code;
    const year = holState.year;
    const list = E.holidaysForYear(cal, year);

    const box = document.getElementById('countryDetail');
    box.style.display = 'block';
    document.getElementById('detailTitle').textContent = `${cal.countryName} (${cal.countryCode})`;
    document.getElementById('detailSub').textContent =
      `${cal.nativeCountryName} · ${formatWeekend(cal.weekendDays)} weekend · ${list.length} holidays in ${year}`;

    const lunar = document.getElementById('detailLunarNote');
    if (cal.hasVariableReligiousOrLunarHolidays) {
      lunar.style.display = 'block';
      lunar.innerHTML =
        `Includes all statutory fixed national holidays. Layer variable lunar or religious dates for ${year} via <code>withCustomHolidays([...])</code> or <code>holidays: [...]</code>.`;
    } else {
      lunar.style.display = 'none';
    }

    document.getElementById('detailRows').innerHTML = list
      .map((h) => {
        const type = h.isBridge ? 'Bridge' : h.isFixed ? 'Fixed' : 'Movable';
        const obs = h.isObserved ? ' <span class="tag tag--warn">Observed</span>' : '';
        return `
          <tr>
            <td class="mono">${h.iso}</td>
            <td class="mono" style="color:var(--text-muted);">${WEEKDAY_SHORT[h.weekday]}</td>
            <td style="font-weight:500;">${escapeHtml(h.localName)}</td>
            <td style="color:var(--text-muted);">${escapeHtml(h.name)}</td>
            <td><span class="tag">${type}</span>${obs}</td>
          </tr>
        `;
      })
      .join('');

    detailDartRaw =
      `final cal = HolidayCalendars.of('${cal.countryCode}')!;\n` +
      `final holidays = cal.holidaysForYear(${year}); // ${list.length} statutory holidays\n` +
      `final workDays = cal.businessDays(DateTime(${year}, 1, 1), DateTime(${year}, 12, 31), inclusive: true);`;
    document.getElementById('detailCode').innerHTML = highlightDart(detailDartRaw);
  }

  function renderHolidaysTable() {
    const tbody = document.getElementById('holidayTableBody');
    const q = holState.query.trim().toLowerCase();
    const year = holState.year;

    document.getElementById('holYearColHead').textContent = `Holidays (${year})`;

    const filtered = COUNTRY_CODES.filter((code) => {
      const c = calendars[code];
      if (holState.region === 'Europe' && !c.region.startsWith('Europe')) return false;
      if (
        holState.region !== 'all' &&
        holState.region !== 'Europe' &&
        holState.region !== 'frisat' &&
        holState.region !== 'lunar' &&
        c.region !== holState.region
      ) {
        return false;
      }
      if (holState.region === 'frisat' && !c.weekendDays.includes(5)) return false;
      if (holState.region === 'lunar' && !c.hasVariableReligiousOrLunarHolidays) return false;
      if (!q) return true;
      const hay = `${c.countryCode} ${c.countryName} ${c.nativeCountryName} ${c.region} ${COUNTRY_ALIASES[code] || ''}`.toLowerCase();
      return hay.includes(q);
    });

    document.getElementById('holidayCount').textContent = `${filtered.length} / ${COUNTRY_CODES.length}`;

    if (!filtered.length) {
      tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; padding:24px; color:var(--text-subtle);">No matching countries for "${escapeHtml(holState.query)}".</td></tr>`;
      return;
    }

    tbody.innerHTML = filtered
      .map((code) => {
        const c = calendars[code];
        const list = E.holidaysForYear(c, year);
        const wk = formatWeekend(c.weekendDays);
        const notes = [];
        if (c.hasVariableReligiousOrLunarHolidays) notes.push('<span class="tag">+Lunar/Var</span>');
        if (c.bridgeSandwichWeekdays) notes.push('<span class="tag tag--accent">Bridge law</span>');
        const activeStyle = holState.selectedCountry === code ? ' style="background:var(--bg-active);"' : '';
        return `
          <tr data-pick-country="${c.countryCode}"${activeStyle} title="View ${escapeHtml(c.countryName)} holidays for ${year}">
            <td><code>${c.countryCode}</code></td>
            <td><strong>${escapeHtml(c.countryName)}</strong> <span style="color:var(--text-subtle); font-size:0.82rem;">${c.nativeCountryName !== c.countryName ? escapeHtml(c.nativeCountryName) : ''}</span></td>
            <td style="color:var(--text-muted);">${escapeHtml(c.region)}</td>
            <td class="mono">${wk}</td>
            <td class="mono">${list.length}</td>
            <td>${notes.join(' ') || '<span style="color:var(--text-subtle);">—</span>'}</td>
          </tr>
        `;
      })
      .join('');
  }

  function initHolidays() {
    const bdSel = document.getElementById('bdCountry');
    bdSel.innerHTML = COUNTRY_CODES.map((code) => {
      const c = calendars[code];
      return `<option value="${code}">${code} — ${escapeHtml(c.countryName)}</option>`;
    }).join('');
    bdSel.value = holState.bdayCountry;
    bdSel.addEventListener('change', () => {
      holState.bdayCountry = bdSel.value;
      renderBusinessDays();
    });
    document.getElementById('bdStart').addEventListener('input', renderBusinessDays);
    document.getElementById('bdEnd').addEventListener('input', renderBusinessDays);
    document.getElementById('bdInclusive').addEventListener('change', renderBusinessDays);

    document.getElementById('holidaySearch').addEventListener('input', (e) => {
      holState.query = e.target.value;
      renderHolidaysTable();
    });

    document.getElementById('holidayYearPills').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-h-year]');
      if (!btn) return;
      holState.year = Number(btn.getAttribute('data-h-year'));
      document.querySelectorAll('#holidayYearPills .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      renderHolidaysTable();
      if (holState.selectedCountry) showCountryDetail(holState.selectedCountry);
    });

    document.getElementById('holidayRegionPills').addEventListener('click', (e) => {
      const btn = e.target.closest('[data-h-region]');
      if (!btn) return;
      holState.region = btn.getAttribute('data-h-region');
      document.querySelectorAll('#holidayRegionPills .pill-btn').forEach((b) => b.classList.toggle('active', b === btn));
      renderHolidaysTable();
    });

    document.getElementById('holidayTableBody').addEventListener('click', (e) => {
      const row = e.target.closest('[data-pick-country]');
      if (!row) return;
      const code = row.getAttribute('data-pick-country');
      showCountryDetail(code);
      renderHolidaysTable();
      document.getElementById('countryDetail').scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    });

    document.getElementById('detailCloseBtn').addEventListener('click', () => {
      holState.selectedCountry = null;
      document.getElementById('countryDetail').style.display = 'none';
      renderHolidaysTable();
    });
    document.getElementById('detailCopyBtn').addEventListener('click', (e) => {
      copyText(detailDartRaw, e.currentTarget);
    });

    renderBusinessDays();
    renderHolidaysTable();
  }

  // ==================== Global Command Palette (Ctrl+K) ====================
  function buildSearchIndex() {
    const items = [
      { title: 'Overview & Install', sub: 'flutter pub add · quick start', type: 'Section', href: '#overview' },
      { title: 'Interactive Playground', sub: 'Live calculator, countdown, Dart code generator', type: 'Tool', href: '#playground' },
      { title: 'calculate() / elapsed() / remaining() / relative()', sub: 'Core formatting modes & calendarDay()', type: 'API', href: '#modes' },
      { title: 'calendarDay() & formatDuration()', sub: 'Today / Yesterday / Tomorrow & raw Duration formatting', type: 'API', href: '#modes' },
      { title: 'DateDifferenceFormatOptions & Presets', sub: 'standard, detailed, short, compact, countdown, digitalCountdown, social, natural', type: 'API', href: '#options' },
      { title: 'DateDifference Model & Extensions', sub: 'between(), toIso8601Duration(), timeAgo(), ageInYears(), progress(), nextAnniversary()', type: 'API', href: '#utilities' },
      { title: 'Business Days & HolidayCalendars API', sub: 'businessDays(), addBusinessDays(), withCustomHolidays(), nextHoliday()', type: 'API', href: '#holidays-api' },
      { title: 'Streams & Flutter Widgets', sub: 'watch(), FlutterDateDifferenceScope, DateDifferenceText, DateDifferenceBuilder', type: 'Widgets', href: '#widgets' },
      { title: 'Customization & Localized Numerals', sub: 'setTexts(), registerLocale(), useLocalizedDigits', type: 'API', href: '#customization' },
    ];

    for (const code of LOCALE_CODES) {
      const l = locales[code];
      items.push({
        title: `${l.name} (${l.code})`,
        sub: `${l.nativeName} · ${l.group}`,
        keywords: `${l.code} ${l.name} ${l.nativeName} ${LOCALE_ALIASES[code] || ''}`,
        type: 'Locale',
        action: () => loadLangInPlayground(code),
      });
    }

    for (const code of COUNTRY_CODES) {
      const c = calendars[code];
      items.push({
        title: `${c.countryName} (${c.countryCode})`,
        sub: `${c.nativeCountryName} · ${formatWeekend(c.weekendDays)} weekend`,
        keywords: `${c.countryCode} ${c.countryName} ${c.nativeCountryName} ${COUNTRY_ALIASES[code] || ''}`,
        type: 'Holidays',
        action: () => {
          showCountryDetail(code);
          renderHolidaysTable();
          document.getElementById('holidays').scrollIntoView({ behavior: 'smooth' });
        },
      });
    }
    return items;
  }

  function initCommandPalette() {
    const backdrop = document.getElementById('cmdBackdrop');
    const input = document.getElementById('cmdInput');
    const listEl = document.getElementById('cmdList');
    const index = buildSearchIndex();
    let results = [];
    let selectedIdx = 0;

    function renderResults() {
      const q = input.value.trim().toLowerCase();
      results = q
        ? index
            .filter((item) => `${item.title} ${item.sub} ${item.keywords || ''}`.toLowerCase().includes(q))
            .slice(0, 14)
        : index.slice(0, 9);
      selectedIdx = Math.min(selectedIdx, Math.max(0, results.length - 1));

      if (!results.length) {
        listEl.innerHTML = `<div style="padding:20px; text-align:center; color:var(--text-subtle); font-size:0.86rem;">No results found.</div>`;
        return;
      }

      listEl.innerHTML = results
        .map(
          (item, i) => `
          <button type="button" class="cmd-item ${i === selectedIdx ? 'selected' : ''}" data-cmd-idx="${i}">
            <div>
              <div class="cmd-item__title">${escapeHtml(item.title)}</div>
              <div class="cmd-item__sub">${escapeHtml(item.sub)}</div>
            </div>
            <span class="tag">${escapeHtml(item.type)}</span>
          </button>`
        )
        .join('');
    }

    function openCmd() {
      backdrop.classList.add('open');
      input.value = '';
      selectedIdx = 0;
      renderResults();
      input.focus();
    }

    function closeCmd() {
      backdrop.classList.remove('open');
    }

    function runItem(item) {
      closeCmd();
      if (!item) return;
      if (item.action) {
        item.action();
      } else if (item.href) {
        const target = document.querySelector(item.href);
        if (target) target.scrollIntoView({ behavior: 'smooth' });
      }
    }

    document.getElementById('cmdOpenBtn').addEventListener('click', openCmd);
    backdrop.addEventListener('click', (e) => {
      if (e.target === backdrop) closeCmd();
    });
    input.addEventListener('input', () => {
      selectedIdx = 0;
      renderResults();
    });
    listEl.addEventListener('click', (e) => {
      const btn = e.target.closest('[data-cmd-idx]');
      if (btn) runItem(results[Number(btn.getAttribute('data-cmd-idx'))]);
    });

    document.addEventListener('keydown', (e) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if (backdrop.classList.contains('open')) closeCmd();
        else openCmd();
        return;
      }
      if (!backdrop.classList.contains('open')) return;
      if (e.key === 'Escape') {
        closeCmd();
      } else if (e.key === 'ArrowDown') {
        e.preventDefault();
        selectedIdx = Math.min(results.length - 1, selectedIdx + 1);
        renderResults();
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        selectedIdx = Math.max(0, selectedIdx - 1);
        renderResults();
      } else if (e.key === 'Enter') {
        e.preventDefault();
        runItem(results[selectedIdx]);
      }
    });
  }

  // ==================== Boot ====================
  function boot() {
    initShell();
    initPlayground();
    initLanguagesTable();
    initHolidays();
    initCommandPalette();

    setInterval(() => {
      if (pgState.mode === 'remaining' && !pgState.countdownExpired) {
        renderPlayground();
      }
    }, 1000);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
