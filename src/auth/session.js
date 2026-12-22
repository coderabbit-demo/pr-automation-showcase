// Sensitive area: any change under src/auth/ is classified as high risk
// and is never auto-merged.

const SESSION_TTL_MS = 60 * 60 * 1000; // 1 hour

function isExpired(session, now = Date.now()) {
  return now - session.createdAt > SESSION_TTL_MS;
}

module.exports = { isExpired, SESSION_TTL_MS };
