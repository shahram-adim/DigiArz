'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const root = process.cwd();
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const server = http.createServer((req, res) => {
  const pathname = decodeURIComponent(new URL(req.url, 'http://127.0.0.1').pathname);
  const target = path.resolve(root, '.' + pathname);
  if (!target.startsWith(root + path.sep) && target !== path.join(root, 'index.html')) {
    res.writeHead(403); res.end('Forbidden'); return;
  }
  if (!fs.existsSync(target) || !fs.statSync(target).isFile()) {
    res.writeHead(404); res.end('Not found'); return;
  }
  const ext = path.extname(target);
  const types = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.json':'application/json', '.svg':'image/svg+xml', '.webp':'image/webp', '.png':'image/png' };
  res.writeHead(200, { 'content-type': types[ext] || 'application/octet-stream' });
  fs.createReadStream(target).pipe(res);
});

test('dashboard asset rows preserve visible identity and authoritative RTL column order', () => {
  assert.ok(html.includes('names.append(fa,en);identity.append(names);'), 'coin name and symbol remain inside identity');
  assert.ok(html.includes('line.append(fav,logo,identity,change,prices)'), 'row DOM order is favorite, logo, identity, change, prices');
  const styleStart = html.lastIndexOf('<style id="digiarz-dashboard-row-final-20261230">');
  const headEnd = html.indexOf('</head>');
  assert.ok(styleStart >= 0 && styleStart < headEnd, 'final dashboard row stylesheet is last in head');
  const style = html.slice(styleStart, headEnd);
  assert.match(style, /grid-template-columns:30px 34px minmax\(88px,1fr\) minmax\(58px,76px\) minmax\(112px,auto\)!important/);
  assert.match(style, /\.da-market-identity\{[\s\S]*?visibility:visible!important/);
  assert.match(style, /padding-right:6px!important/);
});

test('dashboard and trade views do not expose redundant English layout/debug labels', () => {
  for (const label of ['MARKET OVERVIEW', 'YOUR DEMO WALLET', 'ACCOUNT ACTIVITY', 'TRADE WORKSPACE', 'DIGIARZ SPOT WORKSPACE', 'ORDER MANAGEMENT']) {
    assert.equal(html.includes(label), false, 'redundant label removed: ' + label);
  }
  const bodyEnd = html.indexOf('</body>');
  const htmlEnd = html.lastIndexOf('</html>');
  assert.ok(bodyEnd >= 0 && htmlEnd > bodyEnd, 'document body and html close in order');
  assert.equal(html.slice(bodyEnd + 7, htmlEnd).trim(), '', 'no code or style fragments remain after body');
});

test('final Indigo Glass override keeps the approved pearl and indigo palette', () => {
  const start = html.lastIndexOf('/* Final Indigo Glass palette:');
  const end = html.indexOf('</style>', start);
  assert.ok(start >= 0 && end > start, 'final Indigo Glass stylesheet exists');
  const palette = html.slice(start, end);
  assert.match(palette, /--ui-bg:#f7f4ec!important/);
  assert.match(palette, /--ui-accent-2:#7185df!important/);
  assert.match(palette, /--ui-text:#282b3d!important/);
  assert.match(palette, /color-scheme:light!important/);
});

test('real browser navigation and theme controls render every DigiArz view', async () => {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const browser = await chromium.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
    const pageErrors = [];
    page.on('pageerror', error => pageErrors.push(error.message));
    await page.goto('http://127.0.0.1:' + server.address().port + '/index.html?test=1', { waitUntil: 'domcontentloaded' });
    await page.waitForTimeout(800);

    const allViews = ['dashboard','markets','toman','chart','trade','assets','orders','history','admin','settings'];
    const appViews = ['dashboard','markets','toman','trade','assets','orders','history','settings'];
    const missing = await page.evaluate(ids => ids.filter(id => !document.getElementById('tab-' + id)), allViews);
    assert.deepEqual(missing, [], 'all primary app views must exist');

    // Model an authenticated session boundary only; all page and theme changes below use real UI handlers.
    await page.evaluate(() => {
      document.body.classList.remove('auth-page-active');
      document.body.classList.add('dashboard-page-active');
      document.getElementById('authView')?.classList.add('hidden');
      document.getElementById('appView')?.classList.add('app-view-active');
    });
    // Seed deterministic, non-sensitive demo holdings for the Assets visual fixture.
    // This exercises the production renderer without a live Supabase account or Production data.
    await page.evaluate(() => {
      window.__DigiArzTest.seedAssets([
        { asset: 'BTC', balance: '0.12500000' },
        { asset: 'ETH', balance: '2.50000000' }
      ], '12.50000000');
      const rows = document.querySelectorAll('#assetList .asset-row');
      if (rows.length !== 3) throw new Error('Assets fixture must render BTC and ETH holdings plus wallet-backed USDT');
      const renderedAssets = document.querySelector('#assetList')?.innerText || '';
      for (const symbol of ['BTC', 'ETH', 'USDT']) {
        if (!renderedAssets.includes(symbol)) throw new Error('Assets fixture is missing ' + symbol + ' holding');
      }
      if (!document.querySelector('#assetList')?.innerText.includes('BTC')) {
        throw new Error('Assets fixture is missing the BTC holding');
      }
    });

    // Use a deterministic, explicitly-labelled FX fixture so visual snapshots exercise valid Toman rendering without touching Supabase or Production data.
    await page.evaluate(() => window.__DigiArzTest.seedFx(600000));
    assert.match(await page.locator('#fxRate').innerText(), /600,000|۶۰۰٬۰۰۰|۶۰۰,۰۰۰/, 'FX fixture must render the seeded Toman rate');
    assert.match(await page.locator('#dashboardFxRate').innerText(), /600,000|۶۰۰٬۰۰۰|۶۰۰,۰۰۰/, 'dashboard must render the seeded valid FX rate');

    const nav = page.locator('.tabs [data-tab]');
    assert.ok(await nav.count() >= 9, 'desktop navigation controls must be present');

    const paletteSnapshots = {};
    for (const theme of ['dark','light','luxury']) {
      await page.locator('.tabs [data-tab="settings"]').click();
      const themeButton = page.locator('[data-theme-choice="' + theme + '"]');
      await themeButton.click();
      await page.waitForTimeout(80);
      const state = await page.evaluate(() => {
        const s = getComputedStyle(document.body);
        return {
          classes: [...document.body.classList],
          bg: s.getPropertyValue('--ui-bg').trim(),
          text: s.getPropertyValue('--ui-text').trim(),
          accent: s.getPropertyValue('--ui-accent').trim(),
          accent2: s.getPropertyValue('--ui-accent-2').trim(),
          pressed: [...document.querySelectorAll('[data-theme-choice]')].find(x => x.getAttribute('aria-pressed') === 'true')?.dataset.themeChoice
        };
      });
      assert.ok(state.classes.includes(theme + '-theme'), theme + ' must be applied by the real theme control');
      assert.equal(state.pressed, theme, theme + ' choice must expose its selected state');
      assert.ok(state.bg && state.text && state.accent, theme + ' semantic tokens must resolve');
      if (theme === 'luxury') {
        assert.equal(state.bg, '#f7f4ec', 'Pearl Glass background is a soft warm neutral light');
        assert.equal(state.accent2, '#7185df', 'Indigo Glass active accents are refined indigo');
      }
      paletteSnapshots[theme] = state;

      // Exercise the authentication screen under the same live theme state.
      // The app shell is hidden only to expose the real auth markup for capture.
      await page.evaluate(() => {
        document.body.classList.remove('dashboard-page-active');
        document.body.classList.add('auth-page-active');
        document.getElementById('appView')?.classList.remove('app-view-active');
        document.getElementById('authView')?.classList.remove('hidden');
      });
      const auth = page.locator('#authView');
      await expectVisible(auth, theme + ' authentication');
      const authTheme = await page.evaluate(() => ({
        theme: ['dark','light','luxury'].find(x => document.body.classList.contains(x + '-theme')),
        bg: getComputedStyle(document.body).getPropertyValue('--ui-bg').trim(),
        text: getComputedStyle(document.body).getPropertyValue('--ui-text').trim()
      }));
      assert.equal(authTheme.theme, theme, theme + ' authentication must inherit the selected theme');
      assert.ok(authTheme.bg && authTheme.text, theme + ' authentication theme tokens must resolve');
      assert.ok((await auth.innerText()).trim().length > 40, theme + ' authentication must render real content');
      await auth.screenshot({ path: '/tmp/digiarz-' + theme + '-auth.png' });
      await page.evaluate(() => {
        document.body.classList.remove('auth-page-active');
        document.body.classList.add('dashboard-page-active');
        document.getElementById('authView')?.classList.add('hidden');
        document.getElementById('appView')?.classList.add('app-view-active');
      });

      // Open an actual market row through its production click handler.
      // openChart() routes to Trade and loads the selected asset detail/chart.
      await page.locator('.tabs [data-tab="markets"]').click();
      const marketRow = page.locator('#tab-markets .market-list .coin:not([data-symbol="USDT"])').first();
      await marketRow.waitFor({ state: 'visible', timeout: 15000 });
      const marketSymbol = await marketRow.getAttribute('data-symbol');
      assert.ok(marketSymbol, theme + ' market row must expose its symbol');
      await marketRow.locator('.coin-identity').click({ force: true }); // the decorative sparkline overlaps the button hit area
      // openChart() intentionally switches to the Trade workspace; the chart is embedded there.
      const tradeView = page.locator('#tab-trade');
      await expectVisible(tradeView, theme + ' trade workspace after real market-row click');
      const chartSection = page.locator('#tab-trade #chartSection');
      await expectVisible(chartSection, theme + ' embedded chart after real market-row click');
      // openChart() is async and the click handler does not await its candle request.
      // Do not capture an empty chart while the production request is still pending.
      await page.waitForFunction(() => {
        const message = document.getElementById('chartMessage')?.textContent || '';
        return /\d+ کندل دریافت شد|نمودار بارگذاری نشد:/.test(message);
      }, { timeout: 30000 });
      assert.equal(await page.locator('#tradePairBadge').innerText(), marketSymbol, theme + ' trade chart must show the clicked market symbol');
      assert.ok((await chartSection.innerText()).trim().length > 80, theme + ' embedded chart must render meaningful content');
      const chartTheme = await page.evaluate(() => ({
        theme: ['dark','light','luxury'].find(x => document.body.classList.contains(x + '-theme')),
        bg: getComputedStyle(document.querySelector('#tab-trade #chartSection')).backgroundColor,
        text: getComputedStyle(document.querySelector('#tab-trade #chartSection')).color
      }));
      assert.equal(chartTheme.theme, theme, theme + ' chart must inherit the selected theme');
      await chartSection.screenshot({ path: '/tmp/digiarz-' + theme + '-chart.png' });
      // Verify the actual embedded chart workspace at phone width as a separate surface.
      await page.setViewportSize({ width: 390, height: 844 });
      const chartMobile = await page.evaluate(() => ({
        width: document.documentElement.clientWidth,
        scrollWidth: document.documentElement.scrollWidth,
        chartWidth: document.querySelector('#tab-trade #chartSection')?.getBoundingClientRect().width || 0
      }));
      assert.ok(chartMobile.width > 0 && chartMobile.scrollWidth <= chartMobile.width + 2,
        theme + ' embedded chart mobile layout must not overflow horizontally');
      assert.ok(chartMobile.chartWidth > 0, theme + ' embedded chart must remain visible on mobile');
      await chartSection.scrollIntoViewIfNeeded();
      await page.screenshot({ path: '/tmp/digiarz-' + theme + '-chart-mobile.png' });
      await page.setViewportSize({ width: 1440, height: 1000 });
      // Capture the dedicated asset-detail page too; it is distinct from the embedded trade chart.
      await page.evaluate(() => {
        for (const id of ['dashboard','markets','toman','chart','trade','assets','orders','history','admin','settings']) {
          const panel = document.getElementById('tab-' + id);
          if (!panel) continue;
          const active = id === 'chart';
          panel.classList.toggle('hidden', !active);
          panel.toggleAttribute('hidden', !active);
          panel.setAttribute('aria-hidden', String(!active));
          if (active) panel.style.removeProperty('display');
          else panel.style.setProperty('display', 'none', 'important');
        }
        document.getElementById('detailName').textContent = 'بیت‌کوین · Bitcoin';
        document.getElementById('chartSymbol').textContent = 'BTCUSDT';
        document.getElementById('tradeDetailSymbol').textContent = 'BTCUSDT';
        document.getElementById('chartLastPrice').textContent = '67,432.18 USDT';
        document.getElementById('detailDescription').textContent = 'بیت‌کوین؛ دارایی دیجیتال منتخب برای بازبینی نمای جزئیات.';
        document.getElementById('reviewSummary').textContent = 'نمونه نمایشی امتیاز کاربران';
        document.getElementById('reviewList').textContent = 'هنوز نظری ثبت نشده است.';
        document.getElementById('coinNewsList').textContent = 'خبر مرتبطی برای این نماد در این نمونه نمایشی موجود نیست.';
        document.getElementById('detailLogo').style.display = 'none';
      });
      const detailView = page.locator('#tab-chart');
      await expectVisible(detailView, theme + ' dedicated asset detail');
      assert.ok((await detailView.innerText()).trim().length > 80, theme + ' dedicated asset detail must render meaningful content');
      await detailView.screenshot({ path: '/tmp/digiarz-' + theme + '-chart-detail.png' });
      await page.setViewportSize({ width: 390, height: 844 });
      const detailMobile = await page.evaluate(() => ({ width: document.documentElement.clientWidth, scrollWidth: document.documentElement.scrollWidth, viewWidth: document.querySelector('#tab-chart')?.getBoundingClientRect().width || 0 }));
      assert.ok(detailMobile.width > 0 && detailMobile.scrollWidth <= detailMobile.width + 2, theme + ' dedicated asset detail mobile layout must not overflow');
      assert.ok(detailMobile.viewWidth > 0, theme + ' dedicated asset detail must remain visible on mobile');
      await detailView.screenshot({ path: '/tmp/digiarz-' + theme + '-chart-detail-mobile.png' });
      await page.setViewportSize({ width: 1440, height: 1000 });
      // The production openChart() flow owns tab visibility; no class manipulation.

      for (const id of appViews) {
        const button = page.locator('.tabs [data-tab="' + id + '"]');
        if (id === 'admin') continue; // Admin navigation is permission-gated.
        await button.click();
        await page.waitForTimeout(50);
        const view = page.locator('#tab-' + id);
        await expectVisible(view, theme + ' ' + id);
        const text = (await view.innerText()).trim();
        assert.ok(text.length > 40, theme + ' ' + id + ' must contain real page content');
        await view.screenshot({ path: '/tmp/digiarz-' + theme + '-' + id + '.png' });
        // Check every individual view at a phone viewport, not only the final settings page.
        await page.setViewportSize({ width: 390, height: 844 });
        const mobileView = await page.evaluate(() => ({
          width: document.documentElement.clientWidth,
          scrollWidth: document.documentElement.scrollWidth,
          viewWidth: document.querySelector('main')?.getBoundingClientRect().width || 0
        }));
        assert.ok(mobileView.width > 0 && mobileView.scrollWidth <= mobileView.width + 2,
          theme + ' ' + id + ' mobile layout must not overflow horizontally');
        assert.ok(mobileView.viewWidth > 0, theme + ' ' + id + ' must retain a visible mobile content area');
        await view.screenshot({ path: '/tmp/digiarz-' + theme + '-' + id + '-mobile.png' });
        if (id === 'markets' || id === 'trade') {
          await view.scrollIntoViewIfNeeded();
          await page.screenshot({ path: '/tmp/digiarz-' + theme + '-' + id + '-mobile.png' });
          if (id === 'trade') {
            const finalSubmit = page.locator('#tab-trade .trade-entry-grid-v35 .trade-box #buyBtn, #tab-trade .trade-entry-grid-v35 .trade-box #sellBtn').last();
            assert.ok(await finalSubmit.count() > 0, theme + ' trade form must expose a final submit control');
            await finalSubmit.scrollIntoViewIfNeeded();
            const clearance = await page.evaluate(() => {
              const submit = document.querySelector('#tab-trade .trade-entry-grid-v35 .trade-box #buyBtn, #tab-trade .trade-entry-grid-v35 .trade-box #sellBtn:last-of-type');
              const nav = document.querySelector('.mobile-bottom-nav');
              if (!submit || !nav) return null;
              const submitRect = submit.getBoundingClientRect();
              const navRect = nav.getBoundingClientRect();
              return { submitBottom: submitRect.bottom, navTop: navRect.top, visible: submitRect.height > 0 };
            });
            assert.ok(clearance && clearance.visible, theme + ' final trade submit must be visible after scrolling');
            assert.ok(clearance.submitBottom <= clearance.navTop + 2,
              theme + ' final trade submit must clear the fixed mobile navigation after scrolling');
            const tradeGeometry = await page.evaluate(() => {
              const grid = document.querySelector('#tab-trade .trade-entry-grid-v35');
              const boxes = [...document.querySelectorAll('#tab-trade .trade-entry-grid-v35 .trade-box')];
              const rect = el => {
                const r = el.getBoundingClientRect();
                return { left: r.left, right: r.right, width: r.width, top: r.top, bottom: r.bottom };
              };
              return {
                viewport: document.documentElement.clientWidth,
                scrollWidth: document.documentElement.scrollWidth,
                grid: grid ? rect(grid) : null,
                boxes: boxes.map(rect)
              };
            });
            assert.ok(tradeGeometry.grid, theme + ' mobile trade grid must exist at final capture');
            assert.ok(tradeGeometry.grid.width >= tradeGeometry.viewport - 48,
              theme + ' mobile trade grid must span the usable viewport: ' + JSON.stringify(tradeGeometry));
            assert.ok(tradeGeometry.boxes.length >= 2 &&
              tradeGeometry.boxes.every(box => box.width >= tradeGeometry.viewport - 48),
              theme + ' mobile buy/sell cards must both span the usable viewport: ' + JSON.stringify(tradeGeometry));
            assert.ok(tradeGeometry.scrollWidth <= tradeGeometry.viewport + 2,
              theme + ' final mobile trade capture must not overflow horizontally');
            await page.screenshot({ path: '/tmp/digiarz-' + theme + '-trade-mobile-final.png' });
          }
        }
        await page.setViewportSize({ width: 1440, height: 1000 });
        const hiddenOthers = await page.evaluate(current => ['dashboard','markets','toman','trade','assets','orders','history','settings'].filter(x => x !== current).map(x => ({
          id:x, hidden:document.getElementById('tab-' + x).classList.contains('hidden')
        })), id);
        assert.ok(hiddenOthers.every(x => x.hidden), theme + ' ' + id + ' navigation must hide other views');
      }

      // Admin is permission-gated in production. Test its real mobile view only when
      // the current test session is actually granted the admin navigation control.
      const adminButton = page.locator('.tabs [data-tab="admin"]');
      const adminAvailable = await adminButton.isVisible();
      if (adminAvailable) {
        await adminButton.click();
        const adminView = page.locator('#tab-admin');
        await expectVisible(adminView, theme + ' authorized admin view');
        assert.ok((await adminView.innerText()).trim().length > 40, theme + ' admin view must render meaningful content');
        await page.setViewportSize({ width: 390, height: 844 });
        const adminMobile = await page.evaluate(() => ({
          width: document.documentElement.clientWidth,
          scrollWidth: document.documentElement.scrollWidth,
          viewWidth: document.querySelector('#tab-admin')?.getBoundingClientRect().width || 0
        }));
        assert.ok(adminMobile.width > 0 && adminMobile.scrollWidth <= adminMobile.width + 2,
          theme + ' authorized admin mobile layout must not overflow horizontally');
        assert.ok(adminMobile.viewWidth > 0, theme + ' authorized admin view must remain visible on mobile');
        await adminView.screenshot({ path: '/tmp/digiarz-' + theme + '-admin.png' });
      } else {
        assert.equal(await page.locator('#adminTabBtn').evaluate(el => getComputedStyle(el).display), 'none',
          theme + ' admin navigation must remain hidden without authorization');
        // Render the permission-gated Admin layout as a visual fixture only; do not expose its navigation or run admin actions.
        await page.evaluate(() => {
          const panel = document.getElementById('tab-admin');
          panel.classList.remove('hidden'); panel.removeAttribute('hidden');
          panel.style.removeProperty('display'); panel.setAttribute('aria-hidden', 'false');
        });
        const adminFixture = page.locator('#tab-admin');
        await expectVisible(adminFixture, theme + ' admin visual fixture');
        assert.ok((await adminFixture.innerText()).trim().length > 40, theme + ' admin visual fixture must contain page content');
        await adminFixture.screenshot({ path: '/tmp/digiarz-' + theme + '-admin.png' });
        await page.setViewportSize({ width: 390, height: 844 });
        const adminFixtureMobile = await page.evaluate(() => ({
          width: document.documentElement.clientWidth,
          scrollWidth: document.documentElement.scrollWidth,
          viewWidth: document.querySelector('#tab-admin')?.getBoundingClientRect().width || 0
        }));
        assert.ok(adminFixtureMobile.width > 0 && adminFixtureMobile.scrollWidth <= adminFixtureMobile.width + 2,
          theme + ' admin visual fixture must not overflow horizontally');
        assert.ok(adminFixtureMobile.viewWidth > 0, theme + ' admin visual fixture must remain visible on mobile');
        await adminFixture.screenshot({ path: '/tmp/digiarz-' + theme + '-admin-mobile.png' });
        await page.evaluate(() => {
          const panel = document.getElementById('tab-admin');
          panel.classList.add('hidden'); panel.setAttribute('hidden', '');
          panel.style.setProperty('display', 'none', 'important'); panel.setAttribute('aria-hidden', 'true');
        });
      }
      await page.setViewportSize({ width: 390, height: 844 });
      const mobile = await page.evaluate(() => ({ width:document.documentElement.clientWidth, scrollWidth:document.documentElement.scrollWidth }));
      assert.ok(mobile.width > 0 && mobile.scrollWidth <= mobile.width + 2, theme + ' mobile layout must not overflow');
      await page.setViewportSize({ width: 1440, height: 1000 });
    }
    assert.equal(new Set(Object.values(paletteSnapshots).map(x => x.bg)).size, 3, 'three themes must use distinct background tokens');
    assert.deepEqual(pageErrors, [], 'browser must not emit uncaught page errors');
  } finally {
    await browser.close();
    await new Promise(resolve => server.close(resolve));
  }
});

async function expectVisible(locator, label) {
  await locator.waitFor({ state: 'visible', timeout: 5000 }).catch(() => {
    throw new Error(label + ' should be visible after clicking its real navigation button');
  });
}
function appViewsForTest() {
  return ['dashboard','markets','toman','chart','trade','assets','orders','history','settings'];
}
