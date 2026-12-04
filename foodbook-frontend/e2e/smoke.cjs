/**
 * End-to-end smoke test of the foodBook web app. Needs the backend (with demo data) and the
 * app running:  ng serve  →  node e2e/smoke.cjs [baseUrl] [screenshotDir]
 */
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

const BASE = process.argv[2] || 'http://localhost:4200';
const SHOTS = process.argv[3] || path.join(__dirname, '..', 'docs', 'screenshots');
fs.mkdirSync(SHOTS, { recursive: true });

let failures = 0;
let currentPage = null;
async function step(name, fn) {
  try {
    await fn();
    console.log('  ✓', name);
  } catch (e) {
    failures++;
    console.log('  ✗', name, '\n     ', String(e).split('\n').slice(0, process.env.E2E_VERBOSE ? 12 : 1).join('\n      '));
    await currentPage?.screenshot({ path: path.join(SHOTS, 'failed-' + name.replace(/\W+/g, '-') + '.png') }).catch(() => {});
  }
}
function expect(cond, message) {
  if (!cond) throw new Error(message);
}

(async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 820 }, locale: 'en-US' });
  // Map tiles come from openstreetmap.org; answer with an empty tile so tests do not need the internet
  await ctx.route('https://tile.openstreetmap.org/**', (r) => r.fulfill({ status: 204 }));
  const page = await ctx.newPage();
  currentPage = page;
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  page.on('console', (m) => m.type() === 'error' && !m.text().includes('tile.openstreetmap') && errors.push(m.text()));
  const user = 'e2e' + Date.now().toString(36);

  console.log('foodBook e2e on', BASE);
  await page.goto(BASE);
  await page.getByRole('button', { name: 'EN' }).click();

  await step('map shows places as pins and in the list', async () => {
    await page.waitForSelector('app-place-row');
    const pins = await page.locator('.leaflet-marker-icon.pin').count();
    const rows = await page.locator('app-place-row').count();
    expect(pins > 5 && pins === rows, `pins ${pins}, rows ${rows}`);
    expect(/\d+ places/.test(await page.getByTestId('count').innerText()), 'count');
  });

  await step('text search finds a dish', async () => {
    await page.getByRole('searchbox').fill('tagine');
    await page.getByRole('button', { name: 'Search', exact: true }).click();
    await page.waitForFunction(() => document.querySelectorAll('app-place-row').length > 0 &&
      [...document.querySelectorAll('app-place-row')].some((r) => r.textContent.includes('Dar Zellige Tables')));
    await page.screenshot({ path: path.join(SHOTS, 'web-search.png') });
    await page.getByRole('button', { name: 'clear' }).click();
  });

  await step('category chip filters the map', async () => {
    await page.locator('[data-category="CAFE"]').click();
    await page.waitForFunction(() => {
      const rows = [...document.querySelectorAll('app-place-row')];
      return rows.length > 0 && rows.every((r) => r.textContent.includes('Café'));
    });
    await page.locator('[data-category="CAFE"]').click();
    await page.waitForFunction(() => document.querySelectorAll('app-place-row').length > 6);
  });

  await step('place page shows menu, hours and reviews', async () => {
    await page.getByRole('searchbox').fill('oyster');
    await page.getByRole('button', { name: 'Search', exact: true }).click();
    await page.locator('app-place-row', { hasText: 'Corniche Oyster Bar' }).click();
    await page.waitForSelector('h1:has-text("Corniche Oyster Bar")');
    await page.waitForSelector('[data-review]');
    expect(await page.getByText('120 MAD').isVisible(), 'menu price');
    await page.getByRole('button', { name: /Opening hours/ }).click();
    await page.locator('table.hours tr').nth(6).waitFor();
    expect(await page.locator('table.hours tr').count() === 7, 'seven days of hours');
    await page.screenshot({ path: path.join(SHOTS, 'web-place.png') });
  });

  await step('register a new account', async () => {
    await page.getByRole('link', { name: 'Log in' }).click();
    await page.getByRole('button', { name: /Create one/ }).click();
    await page.getByRole('heading', { name: 'Create account' }).waitFor();
    await page.getByLabel('Username', { exact: true }).fill(user);
    await page.getByLabel('Email', { exact: true }).fill(user + '@e2e.test');
    await page.getByLabel('Display name', { exact: true }).fill('E2E Tester');
    await page.getByLabel('Password', { exact: true }).fill('password123');
    await page.getByRole('button', { name: 'Create account' }).click();
    await page.waitForSelector('a.me');
  });

  await step('write a review with a dish rating and a photo', async () => {
    await page.goto(BASE + '/places/1');
    await page.getByTestId('write-review').click();
    await page.waitForSelector('[data-testid="review-text"]');
    await page.locator('[data-star="4"]').click();
    await page.getByTestId('review-text').fill('Lovely tagine, friendly staff. (' + user + ')');
    await page.getByPlaceholder('Dish name').fill('Tagine poulet citron confit');
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==', 'base64');
    await page.getByTestId('photo-input').setInputFiles({ name: 'dish.png', mimeType: 'image/png', buffer: png });
    await page.getByTestId('publish').click();
    await page.waitForSelector('h1:has-text("Dar Zellige Tables")');
    const mine = page.locator('[data-review]', { hasText: user });
    await mine.waitFor();
    expect(await mine.locator('.photos img').count() === 1, 'photo shown');
    expect((await page.getByTestId('write-review').innerText()).includes('Edit my review'), 'edit button');
  });

  await step('save a place and find it in Saved', async () => {
    await page.getByTestId('save').click();
    await page.waitForSelector('[data-testid="save"]:has-text("Saved")');
    await page.getByRole('link', { name: /Saved/ }).click();
    await page.waitForSelector('app-place-row:has-text("Dar Zellige Tables")');
  });

  await step('suggest a missing place by clicking the map', async () => {
    await page.goto(BASE + '/add-place');
    await page.getByLabel('Name *').fill('E2E Snack ' + user);
    await page.getByLabel('Address *').fill('1 rue du test');
    await page.locator('[data-testid="map"]').click({ position: { x: 300, y: 300 } });
    await page.getByRole('button', { name: 'Publish' }).click();
    await page.waitForSelector('h1:has-text("E2E Snack")');
    await page.getByText('not verified yet').waitFor();
  });

  await step('ask the community and get a live answer', async () => {
    await page.getByRole('link', { name: /Ask the community/ }).click();
    await page.getByTestId('question-text').fill('Where can I find good msemen early in the morning?');
    await page.getByTestId('ask').click();
    await page.waitForURL(/\/community\/\d+/);
    const questionId = page.url().split('/').pop();
    await page.waitForSelector('[data-testid="live"]:has-text("Live")');

    // someone else answers from another browser, attaching a place
    const other = await browser.newContext({ viewport: { width: 1280, height: 820 }, locale: 'en-US' });
    await other.route('https://tile.openstreetmap.org/**', (r) => r.fulfill({ status: 204 }));
    const salma = await other.newPage();
    await salma.goto(BASE + '/login');
    await salma.getByRole('button', { name: 'EN' }).click();
    await salma.getByLabel('Username or email', { exact: true }).fill('salma');
    await salma.getByLabel('Password', { exact: true }).fill('foodbook123');
    await salma.getByRole('button', { name: 'Log in' }).click();
    await salma.waitForSelector('a.me');
    await salma.goto(BASE + '/community/' + questionId);
    await salma.getByRole('button', { name: 'Attach a place' }).click();
    await salma.getByTestId('place-picker').fill('msemen');
    await salma.locator('[data-pick]').first().click();
    await salma.getByTestId('chat-input').fill('Le Comptoir du Msemen opens at 6!');
    await salma.getByRole('button', { name: 'Send' }).click();

    const live = page.locator('[data-message]', { hasText: 'opens at 6' });
    await live.waitFor({ timeout: 5000 });
    expect(await live.locator('a.place').innerText().then((t) => t.includes('Le Comptoir du Msemen')), 'attached place');
    await page.locator('[data-question="' + questionId + '"]:has-text("1")').waitFor();
    await page.screenshot({ path: path.join(SHOTS, 'web-chat.png') });

    // the asker marks it solved
    await page.getByRole('button', { name: /Mark as solved/ }).click();
    await page.getByRole('button', { name: 'Reopen' }).waitFor();
    await other.close();
  });

  await step('French translation', async () => {
    await page.getByRole('button', { name: 'FR' }).click();
    await page.getByRole('link', { name: /Carte/ }).click();
    await page.getByRole('button', { name: /Ouvert/ }).waitFor();
    await page.waitForSelector('app-place-row');
    await page.screenshot({ path: path.join(SHOTS, 'web-map-fr.png') });
  });

  await step('phone layout', async () => {
    const phone = await browser.newContext({ viewport: { width: 390, height: 800 }, locale: 'fr-FR', isMobile: true, hasTouch: true });
    await phone.route('https://tile.openstreetmap.org/**', (r) => r.fulfill({ status: 204 }));
    const p = await phone.newPage();
    await p.goto(BASE + '/places/4');
    await p.waitForSelector('h1:has-text("Corniche Oyster Bar")');
    await p.screenshot({ path: path.join(SHOTS, 'web-phone-place.png') });
    await phone.close();
  });

  expect(errors.length === 0 || console.log('  page errors:', errors) || true, '');
  await browser.close();
  console.log(failures ? `${failures} step(s) failed` : 'all steps passed', errors.length ? `(${errors.length} page errors)` : '');
  process.exit(failures || errors.length ? 1 : 0);
})();
