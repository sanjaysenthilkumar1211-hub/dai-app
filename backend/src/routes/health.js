const express = require('express');
const cache = require('../utils/cache');
const tokenTracker = require('../utils/tokenTracker');
const abuseDetector = require('../utils/abuseDetector');

const router = express.Router();

/**
 * GET /health — system health + analytics.
 */
router.get('/', (req, res) => {
  res.json({
    success: true,
    data: {
      status: 'healthy',
      timestamp: new Date().toISOString(),
      version: '1.0.0',
      models: {
        primary: process.env.AI_PRIMARY_MODEL || 'gpt-4o-mini',
        fallback: process.env.AI_FALLBACK_MODEL || 'gpt-3.5-turbo',
      },
      cache: cache.stats,
      tokens: tokenTracker.stats,
      abuse: abuseDetector.stats,
    },
  });
});

module.exports = router;
