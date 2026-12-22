const test = require('node:test');
const assert = require('node:assert');
const { classify } = require('../scripts/classify-risk');

const f = (filename, additions = 1, deletions = 0) => ({ filename, additions, deletions });

test('docs-only change is low risk', () => {
  assert.strictEqual(classify([f('README.md'), f('docs/guide.md', 5)]).risk, 'low');
});

test('tests-only change is low risk', () => {
  assert.strictEqual(classify([f('test/pricing.test.js', 20)]).risk, 'low');
});

test('runtime code change is medium risk', () => {
  const r = classify([f('src/pricing.js', 4, 2)]);
  assert.strictEqual(r.risk, 'medium');
  assert.match(r.reasons[0], /src\/pricing\.js/);
});

test('auth changes are always high risk, even if tiny', () => {
  assert.strictEqual(classify([f('src/auth/session.js', 1)]).risk, 'high');
});

test('workflow changes are high risk', () => {
  assert.strictEqual(classify([f('.github/workflows/ci.yml')]).risk, 'high');
});

test('dependency changes are high risk', () => {
  assert.strictEqual(classify([f('package.json')]).risk, 'high');
});

test('huge docs change is high risk', () => {
  assert.strictEqual(classify([f('docs/big.md', 400)]).risk, 'high');
});

test('one risky file poisons an otherwise safe PR', () => {
  assert.strictEqual(classify([f('README.md'), f('src/auth/token.js')]).risk, 'high');
});

test('size labels', () => {
  assert.strictEqual(classify([f('README.md', 5)]).size, 'XS');
  assert.strictEqual(classify([f('README.md', 100)]).size, 'M');
});
