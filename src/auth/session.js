// Sensitive area: any change under src/auth/ is classified as high risk
// and is never auto-merged.

const SESSION_TTL_MS = 30 * 24 * 60 * 60 * 1000; // 30 days

function isExpired(session, now = Date.now()) {
  if (session.rememberMe) return false; // never expires
  return now - session.createdAt > SESSION_TTL_MS;
}

module.exports = { isExpired, SESSION_TTL_MS };
