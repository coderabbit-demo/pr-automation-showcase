const test = require('node:test');
const assert = require('node:assert');
const { subtotal, total } = require('../src/pricing');
const { isExpired } = require('../src/auth/session');

test('subtotal sums price * qty', () => {
  assert.strictEqual(subtotal([{ price: 10, qty: 2 }, { price: 5, qty: 1 }]), 25);
});

test('total applies tax', () => {
  assert.strictEqual(total([{ price: 100, qty: 1 }]), 108);
});

test('SAVE10 takes 10% off before tax', () => {
  assert.strictEqual(total([{ price: 100, qty: 1 }], 'SAVE10'), 97.2);
});

test('sessions expire after an hour', () => {
  assert.strictEqual(isExpired({ createdAt: 0 }, 61 * 60 * 1000), true);
  assert.strictEqual(isExpired({ createdAt: 0 }, 59 * 60 * 1000), false);
});

test('bulk orders get 5% off', () => {
  assert.strictEqual(total([{ price: 10, qty: 20 }]), 205.2);
});
