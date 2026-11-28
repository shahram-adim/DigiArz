'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const html = fs.readFileSync('index.html', 'utf8');

function escapeRegExp(value) {
  return value.replace(/[|\\{}()[\]^$+*?.-]/g, '\\$&');
}

test('every input, select and textarea has a programmatic accessible name', () => {
  const controls = [...html.matchAll(/<(input|select|textarea)\b([^>]*)>/gi)];
  assert.ok(controls.length > 0, 'expected form controls in the application');

  const missing = controls.flatMap(([markup, tag, attrs], index) => {
    if (/\baria-label\s*=|\baria-labelledby\s*=/.test(attrs)) return [];

    const id = (attrs.match(/\bid=["']([^"']+)["']/i) || [])[1];
    if (id) {
      const labelFor = new RegExp(
        '<label\\b[^>]*\\bfor=["\\']' + escapeRegExp(id) + '["\\']',
        'i'
      );
      if (labelFor.test(html)) return [];
    }

    const offset = controls[index].index;
    const prefix = html.slice(Math.max(0, offset - 2000), offset);
    if (prefix.lastIndexOf('<label') > prefix.lastIndexOf('</label>')) return [];

    return [{ tag, attrs: attrs.trim(), markup }];
  });

  assert.deepEqual(
    missing,
    [],
    'controls without aria-label, aria-labelledby or an associated label must be fixed'
  );
});

test('dynamic admin credit adjustment fields keep explicit accessible names', () => {
  assert.match(
    html,
    /<input\b(?=[^>]*\bclass="admin-amount")(?=[^>]*\baria-label="مقدار تغییر اعتبار کاربر")[^>]*>/,
    'admin amount field has a programmatic name'
  );
  assert.match(
    html,
    /<input\b(?=[^>]*\bclass="admin-reason")(?=[^>]*\baria-label="دلیل تغییر اعتبار کاربر")[^>]*>/,
    'admin reason field has a programmatic name'
  );
});
