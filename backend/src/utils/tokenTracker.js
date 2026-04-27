const logger = require('./logger');

/**
 * Tracks token usage per session and globally.
 * Provides analytics for cost monitoring.
 */
class TokenTracker {
  constructor() {
    this._totalPromptTokens = 0;
    this._totalCompletionTokens = 0;
    this._totalRequests = 0;
    this._sessionTokens = new Map();
    this._modelUsage = new Map();
    this._startedAt = Date.now();
  }

  /**
   * Record token usage from an OpenAI response.
   */
  record(sessionId, model, usage) {
    const prompt = usage?.prompt_tokens || 0;
    const completion = usage?.completion_tokens || 0;
    const total = usage?.total_tokens || 0;

    this._totalPromptTokens += prompt;
    this._totalCompletionTokens += completion;
    this._totalRequests++;

    // Per-session
    const session = this._sessionTokens.get(sessionId) || {
      prompt: 0, completion: 0, requests: 0,
    };
    session.prompt += prompt;
    session.completion += completion;
    session.requests++;
    this._sessionTokens.set(sessionId, session);

    // Per-model
    const modelStats = this._modelUsage.get(model) || {
      requests: 0, tokens: 0,
    };
    modelStats.requests++;
    modelStats.tokens += total;
    this._modelUsage.set(model, modelStats);

    logger.info('Token usage', {
      sessionId,
      model,
      promptTokens: prompt,
      completionTokens: completion,
      totalTokens: total,
    });
  }

  /** Overall stats for monitoring. */
  get stats() {
    const uptimeMs = Date.now() - this._startedAt;
    const uptimeHrs = (uptimeMs / 3600_000).toFixed(2);

    // Estimate cost (gpt-4o-mini pricing: $0.15/1M input, $0.60/1M output)
    const inputCost = (this._totalPromptTokens / 1_000_000) * 0.15;
    const outputCost = (this._totalCompletionTokens / 1_000_000) * 0.60;

    return {
      totalRequests: this._totalRequests,
      totalPromptTokens: this._totalPromptTokens,
      totalCompletionTokens: this._totalCompletionTokens,
      totalTokens: this._totalPromptTokens + this._totalCompletionTokens,
      estimatedCostUSD: `$${(inputCost + outputCost).toFixed(4)}`,
      activeSessions: this._sessionTokens.size,
      uptimeHours: parseFloat(uptimeHrs),
      modelBreakdown: Object.fromEntries(this._modelUsage),
    };
  }

  /** Per-session stats. */
  getSessionStats(sessionId) {
    return this._sessionTokens.get(sessionId) || {
      prompt: 0, completion: 0, requests: 0,
    };
  }
}

module.exports = new TokenTracker();
