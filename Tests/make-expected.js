// node Tests/make-expected.js <path to a clone of cli-kit> [folder for the frames]
// Writes expected.json: one SHA-256 per bar, after checking the frames against the hash in cli-kit's own test.
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const kit = path.resolve(process.argv[2]), dump = process.argv[3];
const { BARS, TQDM, bar } = require(path.join(kit, 'bars.js'));
const expected = {}, all = [];
for (const n of [...Object.keys(BARS), ...Object.keys(TQDM)]) {
  const lines = [];
  for (const w of [20, 21, 26, 31]) {
    for (let i = 0; i <= 100; i++) for (const f of [0, 7, 33, 90]) lines.push(bar(n, i / 100, w, f, 0));
    for (const h of [.05, .16, .2, .32, .4, .47, .6, .9]) for (const f of [0, 5, 12]) lines.push(bar(n, 1, w, f, h));
  }
  const text = lines.join('\n');
  if (dump) fs.writeFileSync(path.join(dump, n + '.txt'), text);
  expected[n] = crypto.createHash('sha256').update(text).digest('hex');
  all.push(text);
}
let hash = 0xcbf29ce484222325n;
for (const b of Buffer.from(all.join('\n'))) hash = ((hash ^ BigInt(b)) * 0x100000001b3n) & 0xffffffffffffffffn;
const upstream = fs.readFileSync(path.join(kit, 'rust/same_as_node.rs'), 'utf8').match(/NODE: u64 = 0x([0-9a-f]+)/)[1];
if (hash.toString(16) !== upstream) throw new Error(`frames differ from cli-kit's own hash: ${hash.toString(16)} / ${upstream}`);
fs.writeFileSync(path.join(__dirname, 'expected.json'), JSON.stringify(expected, null, '\t') + '\n');
console.log(`${Object.keys(expected).length} bars, same hash as cli-kit (${upstream})`);
