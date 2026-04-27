const logger = require('./logger');

/**
 * In-memory response cache with TTL eviction.
 * Caches identical queries to reduce API costs and latency.
 */
class ResponseCache {
  constructor(ttlSeconds = 300) {
    this._cache = new Map();
    this._ttl = ttlSeconds * 1000;
    this._hits = 0;
    this._misses = 0;

    // Periodic cleanup every 60s
    setInterval(() => this._evict(), 60_000);
  }

  /**
   * Generate a cache key from the system context hash + user message.
   */
  _key(contextHash, message) {
    return `${contextHash}::${message.trim().toLowerCase()}`;
  }

  /**
   * Look up a cached response.
   * @returns {object|null} cached entry or null
   */
  get(contextHash, message) {
    const key = this._key(contextHash, message);
    const entry = this._cache.get(key);

    if (!entry) {
      this._misses++;
      return null;
    }

    if (Date.now() - entry.timestamp > this._ttl) {
      this._cache.delete(key);
      this._misses++;
      return null;
    }

    this._hits++;
    logger.debug(`Cache HIT for key: ${key.substring(0, 40)}...`);
    return entry;
  }

  /**
   * Store a response in the cache.
   */
  set(contextHash, message, response, tokens) {
    const key = this._key(contextHash, message);
    this._cache.set(key, {
      response,
      tokens,
      timestamp: Date.now(),
    });
  }

  /** Remove expired entries. */
  _evict() {
    const now = Date.now();
    let evicted = 0;
    for (const [key, entry] of this._cache) {
      if (now - entry.timestamp > this._ttl) {
        this._cache.delete(key);
        evicted++;
      }
    }
    if (evicted > 0) {
      logger.debug(`Cache evicted ${evicted} stale entries`);
    }
  }

  /** Stats for the /health endpoint. */
  get stats() {
    return {
      size: this._cache.size,
      hits: this._hits,
      misses: this._misses,
      hitRate: this._hits + this._misses > 0
        ? ((this._hits / (this._hits + this._misses)) * 100).toFixed(1) + '%'
        : '0%',
    };
  }
}

module.exports = new ResponseCache(
  parseInt(process.env.CACHE_TTL || '300', 10)
);
