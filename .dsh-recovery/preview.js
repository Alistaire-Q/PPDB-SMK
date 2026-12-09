const { chromium } = require('C:/Users/MyBook Hype AMD/AppData/Roaming/npm/node_modules/openclaw/node_modules/playwright-core');
const fs = require('fs');

(async () => {
  const browser = await chromium.launch({headless: true, executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', args: ['--no-sandbox']});
  const page = await browser.newPage({viewport: {width: 390, height: 844}, deviceScaleFactor: 1});
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
  await page.goto('http://127.0.0.1:8765/#/login', {waitUntil: 'networkidle'});
  await page.waitForFunction(() => document.querySelector('flt-glass-pane') || document.querySelector('canvas'));
  await page.waitForTimeout(12000);
  fs.mkdirSync('.dsh-recovery/screenshots', {recursive: true});
  await page.screenshot({path: '.dsh-recovery/screenshots/login.png', fullPage: true});
  console.log(JSON.stringify({errors, url: page.url(), title: await page.title()}));
  await browser.close();
})();
