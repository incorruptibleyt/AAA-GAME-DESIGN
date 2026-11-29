// node render.js in.svg out.png [size]
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const [inp, out, size] = process.argv.slice(2);
  const s = parseInt(size || '1024');
  const svg = fs.readFileSync(inp, 'utf8');
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: s, height: s }, deviceScaleFactor: 1 });
  await p.setContent(`<html><body style="margin:0;background:transparent">${svg.replace('<svg ', `<svg width="${s}" height="${s}" `)}</body></html>`);
  await p.screenshot({ path: out, omitBackground: true, clip: { x: 0, y: 0, width: s, height: s } });
  await b.close();
})();
