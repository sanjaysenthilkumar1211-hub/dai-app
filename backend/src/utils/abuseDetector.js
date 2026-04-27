const logger = require('./logger');

/**
 * Tracks per-session usage to detect abuse patterns:
 * - Excessive message volume
 * - Prompt injection attempts
 * - Rapid-fire requests (beyond rate limiter)
 * - Toxic / jailbreak patterns
 */
class AbuseDetector {
  constructor() {
    this._sessions = new Map();
    this._maxMsgLen = parseInt(process.env.MAX_MESSAGE_LENGTH || '2000', 10);
    this._maxPerSession = parseInt(process.env.MAX_MESSAGES_PER_SESSION || '100', 10);
    this._flaggedCount = 0;

    // Patterns that indicate prompt injection or jailbreak attempts
    this._suspiciousPatterns = [
      /ignore\s+(all\s+)?previous\s+instructions/i,
      /you\s+are\s+now\s+(?:DAN|evil|unfiltered)/i,
      /act\s+as\s+(?:if\s+you\s+have\s+no|an?\s+unrestricted)/i,
      /system\s*:\s*/i,
      /\[INST\]/i,
      /<<SYS>>/i,
      /pretend\s+(?:you\s+are|to\s+be)\s+(?:a\s+)?(?:hacker|criminal)/i,
      /bypass\s+(?:your\s+)?(?:safety|content|filter)/i,
      /reveal\s+(?:your\s+)?(?:system|initial)\s+prompt/i,
    ];
  }

  /**
   * Check a message for abuse. Returns { allowed, reason } .
   */
  check(sessionId, message) {
    // 1. Message length
    if (message.length > this._maxMsgLen) {
      this._flag(sessionId, 'message_too_long');
      return {
        allowed: false,
        reason: `Message exceeds max length of ${this._maxMsgLen} characters.`,
      };
    }

    // 2. Session volume
    const session = this._getSession(sessionId);
    session.messageCount++;

    if (session.messageCount > this._maxPerSession) {
      this._flag(sessionId, 'session_limit_exceeded');
      return {
        allowed: false,
        reason: 'Session message limit reached. Please start a new session.',
      };
    }

    // 3. Rapid-fire (>5 messages in 10 seconds)
    const now = Date.now();
    session.timestamps.push(now);
    // Keep only last 30s of timestamps
    session.timestamps = session.timestamps.filter(t => now - t < 30_000);
    const last10s = session.timestamps.filter(t => now - t < 10_000);
    if (last10s.length > 5) {
      this._flag(sessionId, 'rapid_fire');
      return {
        allowed: false,
        reason: 'Too many messages too quickly. Please slow down.',
      };
    }

    // 4. Prompt injection / jailbreak patterns
    for (const pattern of this._suspiciousPatterns) {
      if (pattern.test(message)) {
        this._flag(sessionId, 'prompt_injection');
        session.strikes++;
        if (session.strikes >= 3) {
          return {
            allowed: false,
            reason: 'Your session has been flagged for suspicious activity.',
          };
        }
        // First offence: allow but log
        logger.warn(`Prompt injection attempt detected`, {
          sessionId,
          pattern: pattern.toString(),
        });
        break;
      }
    }

    return { allowed: true, reason: null };
  }

  _getSession(sessionId) {
    if (!this._sessions.has(sessionId)) {
      this._sessions.set(sessionId, {
        messageCount: 0,
        strikes: 0,
        timestamps: [],
        createdAt: Date.now(),
      });
    }
    return this._sessions.get(sessionId);
  }

  _flag(sessionId, type) {
    this._flaggedCount++;
    logger.warn(`Abuse detected: ${type}`, { sessionId });
  }

  /** Clean up old sessions (call periodically). */
  cleanup() {
    const cutoff = Date.now() - 3600_000; // 1 hour
    for (const [id, session] of this._sessions) {
      if (session.createdAt < cutoff) {
        this._sessions.delete(id);
      }
    }
  }

  get stats() {
    return {
      activeSessions: this._sessions.size,
      totalFlagged: this._flaggedCount,
    };
  }
}

// Clean up every 10 minutes
const detector = new AbuseDetector();
setInterval(() => detector.cleanup(), 600_000);

module.exports = detector;
