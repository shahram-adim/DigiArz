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


test('mobile trade orderbook stays readable and Ice Blue Glass navigation uses blue accent', () => {
  assert.match(html, /body\.(?:dark|light|luxury)-theme #tab-trade \.orderbook-grid[\s\S]*?grid-template-columns:minmax\(0,1fr\)!important/, 'mobile orderbook stacks both sides for readable columns in every theme');
  assert.match(html, /body\.luxury-theme \.mobile-bottom-nav button\.active[\s\S]*?var\(--ui-accent-2\)/, 'Ice Blue Glass active navigation uses the blue accent token');
});


test('Ice Blue Glass uses a light-blue glass palette', () => {
  const start = html.indexOf('<style id="digiarz-ice-blue-glass-final">');
  const end = html.indexOf('</style>', start);
  assert.ok(start >= 0 && end > start, 'final authoritative Obsidian Platinum palette exists');
  const block = html.slice(start, end);
  for (const token of ['--ui-bg:#eaf5ff', '--ui-surface:rgba(255,255,255,.72)', '--ui-accent:#267fbd', '--ui-accent-2:#459bd4']) {
    assert.ok(block.includes(token), 'Ice Blue Glass defines ' + token);
  }
  assert.match(block, /color-scheme:light/, 'final palette uses a light color scheme');
  assert.match(html, /luxury:'آبی یخی شیشه‌ای'/, 'theme switch names the redesigned Ice Blue Glass theme');
});
