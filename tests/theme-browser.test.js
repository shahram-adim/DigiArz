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

test('Chromium captures each actual view element under all three themes', async () => {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const browser = await chromium.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
    await page.goto('http://127.0.0.1:' + server.address().port, { waitUntil: 'domcontentloaded' });
    await page.waitForTimeout(300);

    const appViews = ['tab-dashboard', 'tab-markets', 'tab-toman', 'tab-chart',
      'tab-trade', 'tab-assets', 'tab-orders', 'tab-history', 'tab-admin', 'tab-settings'];
    const allViews = ['authView', ...appViews];
    const missing = await page.evaluate(ids => ids.filter(id => !document.getElementById(id)), allViews);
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
          bgToken: style.getPropertyValue('--ui-bg').trim() || root.getPropertyValue('--ui-bg').trim(),
          textToken: style.getPropertyValue('--ui-text').trim() || root.getPropertyValue('--ui-text').trim(),
          accentToken: style.getPropertyValue('--ui-accent').trim() || root.getPropertyValue('--ui-accent').trim()
        };
      });
      assert.ok(snapshot.classes.includes(theme + '-theme'));
      for (const token of ['bgToken', 'textToken', 'accentToken']) assert.ok(snapshot[token], theme + ' ' + token);
      paletteSnapshots[theme] = snapshot;

      const auth = page.locator('#authView');
      await auth.evaluate(el => { el.classList.remove('hidden'); el.style.setProperty('display', 'grid', 'important'); });
      assert.ok((await auth.innerText()).trim().length > 40, 'auth view must contain its own content');
      await auth.screenshot({ path: '/tmp/digiarz-' + theme + '-authView.png' });
      await auth.evaluate(el => { el.classList.add('hidden'); el.style.removeProperty('display'); });

      await page.evaluate(() => {
        const app = document.getElementById('appView');
        app.classList.remove('hidden');
        app.classList.add('app-view-active');
      });
      for (const id of appViews) {
        const view = page.locator('#' + id);
        await view.evaluate(el => {
          el.style.setProperty('display', 'block', 'important');
          el.style.setProperty('visibility', 'visible', 'important');
          el.style.setProperty('opacity', '1', 'important');
        });
        const textContent = (await view.innerText()).trim();
        assert.ok(textContent.length > 40, theme + ' ' + id + ' must contain page-specific content');
        const box = await view.boundingBox();
        assert.ok(box && box.width > 0 && box.height > 0, theme + ' ' + id + ' must have measurable layout');
        // Capture the target page element, not the top of the document (which can show the login hero).
        await view.screenshot({ path: '/tmp/digiarz-' + theme + '-' + id + '.png' });
        await view.evaluate(el => {
          el.style.removeProperty('display');
          el.style.removeProperty('visibility');
          el.style.removeProperty('opacity');
        });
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
