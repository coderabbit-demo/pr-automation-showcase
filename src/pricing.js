// Tiny sample "business logic" so demo PRs have something realistic to change.

const TAX_RATE = 0.08;

function subtotal(items) {
  return items.reduce((sum, i) => sum + i.price * i.qty, 0);
}

function discount(total, code) {
  if (code === 'SAVE10') return total * 0.9;
  return total;
}

function total(items, code) {
  const discounted = discount(subtotal(items), code);
  return Math.round(discounted * (1 + TAX_RATE) * 100) / 100;
}

module.exports = { subtotal, discount, total, TAX_RATE };
