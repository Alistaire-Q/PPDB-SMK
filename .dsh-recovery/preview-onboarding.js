const { chromium } = require('C:/Users/MyBook Hype AMD/AppData/Roaming/npm/node_modules/openclaw/node_modules/playwright-core');
(async () => {
  const browser = await chromium.launch({headless: true, executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', args: ['--no-sandbox']});
  const page = await browser.newPage({viewport: {width: 390, height: 844}, deviceScaleFactor: 1});
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.goto('http://127.0.0.1:8765/#/splash', {waitUntil: 'networkidle'});
  await page.waitForTimeout(9000);
  await page.screenshot({path: '.dsh-recovery/screenshots/splash.png', fullPage: true});
  await page.waitForTimeout(5000);
  await page.screenshot({path: '.dsh-recovery/screenshots/onboarding.png', fullPage: true});
  console.log(JSON.stringify({url: page.url(), errors}));
  await browser.close();
})();
