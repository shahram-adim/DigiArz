'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const html = fs.readFileSync(path.join(process.cwd(), 'index.html'));
const server = http.createServer((req, res) => {
  if (req.url === '/' || req.url.startsWith('/index.html')) {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end(html);
    return;
  }
  res.writeHead(404);
  res.end('Not found');
});

test('real Chromium renders auth, dashboard and markets under all three themes', async () => {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const browser = await chromium.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
    await page.goto('http://127.0.0.1:' + server.address().port, { waitUntil: 'domcontentloaded' });
    await page.waitForTimeout(300);

    const authView = 'authView';
    const appViews = ['tab-dashboard', 'tab-markets', 'tab-toman', 'tab-chart',
      'tab-trade', 'tab-assets', 'tab-orders', 'tab-history', 'tab-admin', 'tab-settings'];
    const requiredViews = [authView, ...appViews];
    const missing = await page.evaluate(ids => ids.filter(id => !document.getElementById(id)), requiredViews);
    assert.deepEqual(missing, [], 'all primary views must exist in the real document');

    const paletteSnapshots = {};
    for (const theme of ['dark', 'light', 'luxury']) {
      await page.evaluate(name => {
        document.body.classList.remove('light-theme', 'dark-theme', 'luxury-theme');
        document.body.classList.add(name + '-theme');
        document.documentElement.style.colorScheme = name === 'light' ? 'light' : 'dark';
      }, theme);
      const snapshot = await page.evaluate(() => {
        const style = getComputedStyle(document.body);
        const root = getComputedStyle(document.documentElement);
        return {
          classes: [...document.body.classList],
          bodyBackground: style.backgroundColor,
          bodyColor: style.color,
          bgToken: style.getPropertyValue('--ui-bg').trim() || root.getPropertyValue('--ui-bg').trim(),
          textToken: style.getPropertyValue('--ui-text').trim() || root.getPropertyValue('--ui-text').trim(),
          accentToken: style.getPropertyValue('--ui-accent').trim() || root.getPropertyValue('--ui-accent').trim()
        };
      });
      assert.ok(snapshot.classes.includes(theme + '-theme'), theme + ' class must be applied');
      for (const token of ['bgToken', 'textToken', 'accentToken']) {
        assert.ok(snapshot[token], theme + ' computed ' + token + ' must not be empty');
      }
      paletteSnapshots[theme] = snapshot;

      // Capture the actual login screen separately while it is the active view.
      const authBox = await page.locator('#authView').boundingBox();
      assert.ok(authBox && authBox.width > 0 && authBox.height > 0, theme + ' authView must be visible');
      await page.screenshot({ path: '/tmp/digiarz-' + theme + '-authView.png', fullPage: false });

      // Switch the fixture to the authenticated app shell. Never force authView visible
      // again while capturing the dashboard and the other application tabs.
      await page.evaluate(() => {
        document.getElementById('authView').classList.add('hidden');
        const app = document.getElementById('appView');
        app.classList.remove('hidden');
        app.classList.add('app-view-active');
      });

      for (const id of appViews) {
        await page.evaluate(viewId => {
          const node = document.getElementById(viewId);
          node.style.setProperty('display', 'block', 'important');
          node.style.setProperty('visibility', 'visible', 'important');
          node.style.setProperty('opacity', '1', 'important');
        }, id);
        const box = await page.locator('#' + id).boundingBox();
        assert.ok(box && box.width > 0 && box.height > 0, theme + ' ' + id + ' must have a measurable layout');
        await page.screenshot({ path: '/tmp/digiarz-' + theme + '-' + id + '.png', fullPage: false });
        await page.evaluate(viewId => {
          document.getElementById(viewId).style.removeProperty('display');
          document.getElementById(viewId).style.removeProperty('visibility');
          document.getElementById(viewId).style.removeProperty('opacity');
        }, id);
      }

      await page.setViewportSize({ width: 390, height: 844 });
      const mobile = await page.evaluate(() => ({
        width: document.documentElement.clientWidth,
        scrollWidth: document.documentElement.scrollWidth
      }));
      assert.ok(mobile.width > 0 && mobile.scrollWidth <= mobile.width + 2,
        theme + ' mobile document must not overflow horizontally');
      await page.setViewportSize({ width: 1440, height: 1000 });
    }
    assert.equal(new Set(Object.values(paletteSnapshots).map(x => x.bgToken)).size, 3,
      'three themes must resolve to three distinct background tokens');
  } finally {
    await browser.close();
    await new Promise(resolve => server.close(resolve));
  }
});
