// Rank mined short-form posts by OUTLIER strength: how hard a post beat its own
// creator's typical view count. A 5x-over-baseline post is evidence that the TOPIC/HOOK
// broke out, independent of how big the account is. That's the signal worth copying.
//
// Reads shortform-raw.json, writes shortform-winners.json, prints the top 25.
const fs = require('fs');
const path = require('path');
const dir = __dirname;

const raw = JSON.parse(fs.readFileSync(path.join(dir, 'shortform-raw.json'), 'utf8'))
  .filter(p => Number.isFinite(p.views) && p.views > 0);

// Per-creator baseline = median views (robust to one viral spike skewing a mean).
function median(xs) {
  const s = [...xs].sort((a, b) => a - b);
  const m = Math.floor(s.length / 2);
  return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
}
const byCreator = {};
for (const p of raw) (byCreator[p.handle] ||= []).push(p.views);
const baseline = {};
for (const [h, vs] of Object.entries(byCreator)) baseline[h] = median(vs) || 1;

const scored = raw.map(p => ({
  ...p,
  baseline: baseline[p.handle],
  // multiplier over the creator's own normal post; >1 means above their baseline.
  mult: +(p.views / baseline[p.handle]).toFixed(2),
}))
// Need at least a few posts from a creator for the baseline to mean anything.
.filter(p => byCreator[p.handle].length >= 4)
.sort((a, b) => b.mult - a.mult || b.views - a.views);

// Winners = clear outliers (beat baseline by >=2x) that ALSO cleared a real-views floor.
// The floor stops micro-view noise (e.g. a 900-view post at 2x on a creator who is big
// elsewhere) from ranking above a genuine 3M-view breakout. Tune VIEW_FLOOR per niche.
const VIEW_FLOOR = 20000;
const winners = scored.filter(p => p.mult >= 2 && p.views >= VIEW_FLOOR);

fs.writeFileSync(path.join(dir, 'shortform-winners.json'), JSON.stringify(winners, null, 1));
console.log(`scored ${scored.length} posts across ${Object.keys(baseline).length} creators; ${winners.length} outliers (>=2x baseline)`);
console.log('\nTop 25 breakouts (mult = views vs that creator\'s normal):');
for (const p of scored.slice(0, 25)) {
  const v = p.views >= 1e6 ? (p.views / 1e6).toFixed(1) + 'M' : Math.round(p.views / 1e3) + 'k';
  console.log(`  ${p.mult}x  ${v.padStart(6)}  @${p.handle.padEnd(14)} ${p.title.slice(0, 70)}`);
}
