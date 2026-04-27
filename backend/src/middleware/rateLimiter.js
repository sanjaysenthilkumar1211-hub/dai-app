const rateLimit = require('express-rate-limit');

/**
 * Rate limiter middleware — prevents API abuse.
 * Configurable via .env: RATE_LIMIT_WINDOW_MS, RATE_LIMIT_MAX_REQUESTS
 */
const chatRateLimiter = rateLimit({
  windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS || '60000', 10),
  max: parseInt(process.env.RATE_LIMIT_MAX_REQUESTS || '20', 10),
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many requests. Please wait before trying again.',
    },
  },
  keyGenerator: (req) => {
    // Use session ID if provided, otherwise fall back to IP
    return req.headers['x-session-id'] || req.ip;
  },
});

module.exports = { chatRateLimiter };
