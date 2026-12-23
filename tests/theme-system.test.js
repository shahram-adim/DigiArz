'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const html = fs.readFileSync('index.html', 'utf8');
const themeBlock = html.match(/<style id="digiarz-unified-theme-system-20261218">([\s\S]*?)<\/style>/)?.[1] || '';

test('unified theme system defines complete palettes for all three themes', () => {
  assert.ok(themeBlock, 'unified theme stylesheet exists');
  const requiredPaletteTokens = ['--bg', '--panel', '--panel2', '--line', '--text', '--muted', '--field'];
  for (const theme of ['dark-theme', 'light-theme', 'luxury-theme']) {
    const rule = html.match(new RegExp('body\\.' + theme + '\\s*\\{([^}]*)\\}'))?.[1];
    assert.ok(rule, theme + ' palette rule exists in application styles');
    for (const token of requiredPaletteTokens) {
      assert.ok(rule.includes(token + ':'), theme + ' defines ' + token);
    }
  }
  for (const token of ['--ui-bg', '--ui-surface', '--ui-surface-2', '--ui-card', '--ui-field', '--ui-border', '--ui-text', '--ui-muted', '--ui-accent', '--ui-accent-2', '--ui-shadow', '--ui-positive', '--ui-negative']) {
    assert.ok(themeBlock.includes(token), 'unified theme layer consumes ' + token);
  }
});

test('unified theme layer explicitly covers every primary application view', () => {
  assert.ok(themeBlock, 'unified theme stylesheet exists');
  const views = [
    'tab-dashboard', 'tab-markets', 'tab-toman', 'tab-chart', 'tab-trade',
    'tab-assets', 'tab-orders', 'tab-history', 'tab-admin', 'tab-settings'
  ];
  for (const view of views) {
    assert.ok(themeBlock.includes('#' + view), 'theme layer covers #' + view);
  }
  assert.match(themeBlock, /--app-bg\s*:\s*var\(--ui-bg\)/, 'legacy app tokens bridge to canonical UI tokens');
  assert.match(themeBlock, /--bg\s*:\s*var\(--ui-bg\)/, 'legacy component tokens bridge to canonical UI tokens');
  assert.match(themeBlock, /#authView/, 'authentication view is covered');
});

test('unified theme system retains mobile layout safeguards', () => {
  assert.match(themeBlock, /@media\s*\(max-width\s*:\s*700px\)/, 'mobile breakpoint exists');
  for (const view of ['tab-dashboard', 'tab-markets', 'tab-trade', 'tab-settings']) {
    assert.ok(themeBlock.includes('#' + view), 'mobile-covered view is present: ' + view);
  }
});


test('mobile trade orderbook stays readable and indigo navigation uses the active indigo token', () => {
  assert.match(html, /body\.(?:dark|light|luxury)-theme #tab-trade \.orderbook-grid[\s\S]*?grid-template-columns:minmax\(0,1fr\)!important/, 'mobile orderbook stacks both sides for readable columns in every theme');
  assert.match(html, /body\.luxury-theme \.mobile-bottom-nav button\.active[\s\S]*?var\(--ui-accent-2\)/, 'luxury active navigation uses the jade accent token');
});


test('Indigo Glass uses a restrained premium light palette across the runtime', () => {
  const start = html.indexOf('<style id="digiarz-indigo-glass-premium-20261223">');
  const end = html.indexOf('</style>', start);
  assert.ok(start >= 0 && end > start, 'authoritative Indigo Glass premium palette exists');
  const block = html.slice(start, end);
  for (const token of ['--ui-bg:#f4f6fc', '--ui-surface:rgba(255,255,255,.90)', '--ui-accent:#5368c8', '--ui-accent-2:#7185df', '--ui-text:#202b49']) {
    assert.ok(block.includes(token), 'Indigo Glass defines ' + token);
  }
  assert.match(block, /color-scheme:light/, 'Indigo Glass uses a light color scheme');
  assert.match(block, /#authView>\\.auth-form/, 'Indigo Glass also covers the actual login form');
  assert.match(html, /luxury:'ایندیگو شیشه‌ای'/, 'theme switch uses the new Indigo Glass name');
});
