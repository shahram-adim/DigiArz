'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.join(__dirname, '../index.html'), 'utf8');
const start = html.indexOf('const approvedTomanSources = [');
const end = html.indexOf("function showTomanStatus(", start);
assert.ok(start >= 0 && end > start, 'Toman source-health renderer boundaries exist');
const source = html.slice(start, end);

function createRenderer() {
  const element = { innerHTML: '' };
  const escapeHtml = value => String(value).replace(/[&<>"']/g, char => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[char]);
  const context = {
    $: id => id === 'tomanSourceHealth' ? element : null,
    safeText: escapeHtml,
    tomanExchangeNames: { bitpin: 'بیت‌پین' },
    formatExchangeSyncDate: value => new Date(value).toISOString(),
  };
  vm.runInNewContext(source + '\nthis.renderTomanSourceHealth = renderTomanSourceHealth;', context);
  return { render: context.renderTomanSourceHealth, element };
}

test('Toman source coverage shows all four approved sources and marks unapproved legacy rows separately', () => {
  const { render, element } = createRenderer();
  render([
    { exchange: 'nobitex', is_stale: true, fetched_at: '2026-12-01T10:00:00.000Z' },
    { exchange: 'wallex', is_stale: false, fetched_at: '2026-12-01T14:00:00.000Z' },
    { exchange: 'bitpin', is_stale: true, fetched_at: '2026-12-01T10:00:00.000Z' },
  ], false, Date.parse('2026-12-01T14:05:00.000Z'));
  for (const label of ['نوبیتکس', 'والکس', 'بیت‌۲۴', 'کیف پول من']) assert.ok(element.innerHTML.includes(label), label + ' card exists');
  assert.ok(element.innerHTML.includes('داده ثبت نشده'), 'missing approved providers are explicit');
  assert.ok(element.innerHTML.includes('تازه'), 'fresh data is explicit');
  assert.ok(element.innerHTML.includes('قدیمی'), 'stale data is explicit');
  assert.ok(element.innerHTML.includes('منابع خارج از فهرست تأییدشده'), 'unapproved providers are separated');
  assert.ok(element.innerHTML.includes('بیت‌پین'), 'legacy Bitpin rows are not presented as an approved provider');
  assert.ok(element.innerHTML.includes('market_toman_performance'), 'the data limitation is disclosed');
});

test('Toman source coverage distinguishes Supabase read failure from providers with no saved rows', () => {
  const { render, element } = createRenderer();
  render([], true);
  assert.equal((element.innerHTML.match(/data-tone="err"/g) || []).length, 4);
  assert.ok(element.innerHTML.includes('خواندن ناموفق'));
  assert.ok(!element.innerHTML.includes('داده ثبت نشده'));
});

test('Toman source health escapes unexpected source identifiers before rendering', () => {
  const { render, element } = createRenderer();
  render([{ exchange: '<img src=x onerror=alert(1)>', is_stale: true, fetched_at: '2026-12-01T10:00:00.000Z' }]);
  assert.ok(element.innerHTML.includes('&lt;img src=x onerror=alert(1)&gt;'));
  assert.ok(!element.innerHTML.includes('<img src=x'));
});

test('Toman market copy distinguishes monitored price sources from verified tradable providers', () => {
  assert.ok(html.includes('منابع پایش قیمت این بخش: نوبیتکس، والکس، بیت‌۲۴ و کیف پول من.'));
  assert.ok(html.includes('کیف پول من فعلاً فقط منبع قیمت است'));
  assert.ok(html.includes('تا تأیید قرارداد دقت قیمت و امکان اجرای سفارش'));
  assert.ok(html.includes('منبع اضافیِ خارج از فهرست پایش‌شده است'));
  assert.ok(!html.includes('قیمت‌ها از فیدهای عمومی نوبیتکس، والکس و بیت‌پین دریافت می‌شوند.'));
});

test('Toman source-health copy discloses session-bound refresh and the missing server scheduler', () => {
  assert.ok(html.includes('بازخوانی خودکار به نشست کاربر وابسته است: هنگام ورود یا بازکردن تب بازار تومانی و سپس هر ۵ دقیقه تا وقتی این تب باز است'));
  assert.ok(html.includes('زمان‌بندی مستقل سمت سرور برای این فید فعال نیست'));
});
