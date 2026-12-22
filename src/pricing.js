// Tiny sample "business logic" so demo PRs have something realistic to change.

const TAX_RATE = 0.08;

function subtotal(items) {
  return items.reduce((sum, i) => sum + i.price * i.qty, 0);
}

function discount(total, code) {
  if (code === 'SAVE10') return total * 0.9;
  return total;
}

// Orders of 10 or more items get 5% off.
function bulkDiscount(items, amount) {
  const count = items.reduce((n, i) => n + i.qty, 0);
  if (count > 10) return amount * 0.95;
  return amount;
}

function total(items, code) {
  const discounted = bulkDiscount(items, discount(subtotal(items), code));
  return Math.round(discounted * (1 + TAX_RATE) * 100) / 100;
}

module.exports = { subtotal, discount, bulkDiscount, total, TAX_RATE };
