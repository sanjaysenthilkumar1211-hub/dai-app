const express = require('express');
const OpenAI = require('openai');
const crypto = require('crypto');

const { chatRateLimiter } = require('../middleware/rateLimiter');
const cache = require('../utils/cache');
const tokenTracker = require('../utils/tokenTracker');
const abuseDetector = require('../utils/abuseDetector');
const logger = require('../utils/logger');

const router = express.Router();

// ── OpenAI client (lazy init – avoids crash when key not yet set) ────
let openai = null;
function getOpenAI() {
  if (!openai) {
    const key = process.env.OPENAI_API_KEY;
    if (!key || key === 'sk-your-openai-api-key-here') {
      throw new Error('OPENAI_API_KEY is not configured. Set it in backend/.env');
    }
    openai = new OpenAI({ apiKey: key });
  }
  return openai;
}

const PRIMARY_MODEL = process.env.AI_PRIMARY_MODEL || 'gpt-4o-mini';
const FALLBACK_MODEL = process.env.AI_FALLBACK_MODEL || 'gpt-3.5-turbo';
const MAX_TOKENS = parseInt(process.env.AI_MAX_TOKENS || '512', 10);
const TEMPERATURE = parseFloat(process.env.AI_TEMPERATURE || '0.7');

// ── System prompt builder ───────────────────────────────────
function buildSystemPrompt(userContext) {
  const lines = [
    'You are an AI Digital Wellness Coach inside the DAI PREDICTOR app.',
    'Your role is to help users reduce phone addiction and build healthier digital habits.',
    'Be friendly, empathetic, concise, and actionable. Use emojis sparingly.',
    'Never recommend uninstalling apps — suggest limits and mindfulness instead.',
    'Keep responses under 200 words unless asked for details.',
    '',
  ];

  if (userContext) {
    lines.push('=== LIVE USER DATA ===');

    if (userContext.daiScore != null) {
      lines.push(`Digital Addiction Index (DAI): ${userContext.daiScore}/100 (${userContext.riskLevel || 'unknown'})`);
    }
    if (userContext.featureBreakdown) {
      lines.push('Feature Breakdown:');
      for (const [key, value] of Object.entries(userContext.featureBreakdown)) {
        lines.push(`  - ${key}: ${value}%`);
      }
    }
    if (userContext.unlockCount != null) {
      lines.push(`  - Phone Unlocks: ${userContext.unlockCount} unlocks (last hour)`);
    }
    if (userContext.cognitiveStrain != null) {
      lines.push(`Cognitive Strain Index: ${userContext.cognitiveStrain}/100 (${userContext.cognitiveState || ''})`);
    }
    if (userContext.prediction) {
      lines.push(`Prediction: Current ${userContext.prediction.current}/100 → In 2hrs ${userContext.prediction.predicted}/100 (${userContext.prediction.trajectory})`);
    }
    if (userContext.personality) {
      lines.push(`Digital Personality: ${userContext.personality}`);
    }
    if (userContext.topApps?.length) {
      lines.push('Top Apps:');
      for (const app of userContext.topApps.slice(0, 5)) {
        lines.push(`  - ${app.name}: opened ${app.opens} times`);
      }
    }
    lines.push('');
  }

  lines.push('=== GUIDELINES ===');
  lines.push('- Reference the actual data above when answering questions.');
  lines.push('- Score 0-34 = healthy, 35-64 = moderate, 65-100 = high risk.');
  lines.push('- Give specific, personalised advice based on their numbers.');
  lines.push('- If they ask about scores, explain what each metric means.');
  lines.push('- Motivate and encourage, never shame or judge.');

  return lines.join('\n');
}

// ── Hash context for cache key ──────────────────────────────
function hashContext(context) {
  const str = JSON.stringify(context || {});
  return crypto.createHash('md5').update(str).digest('hex').substring(0, 12);
}

// ── Call OpenAI with model fallback ─────────────────────────
async function callOpenAI(messages, model) {
  return await getOpenAI().chat.completions.create({
    model,
    messages,
    max_tokens: MAX_TOKENS,
    temperature: TEMPERATURE,
    top_p: 0.9,
  });
}

// ── POST /chat ──────────────────────────────────────────────
router.post('/', chatRateLimiter, async (req, res) => {
  const startTime = Date.now();

  try {
    const { message, conversationHistory, userContext } = req.body;
    const sessionId = req.headers['x-session-id'] || 'anonymous';

    // ── Validate input ────────────────────────────────────
    if (!message || typeof message !== 'string' || !message.trim()) {
      return res.status(400).json({
        success: false,
        error: {
          code: 'INVALID_INPUT',
          message: 'A non-empty "message" string is required.',
        },
      });
    }

    // ── Abuse detection ───────────────────────────────────
    const abuseCheck = abuseDetector.check(sessionId, message);
    if (!abuseCheck.allowed) {
      logger.warn('Request blocked by abuse detector', {
        sessionId,
        reason: abuseCheck.reason,
      });
      return res.status(429).json({
        success: false,
        error: {
          code: 'ABUSE_DETECTED',
          message: abuseCheck.reason,
        },
      });
    }

    // ── Check cache ───────────────────────────────────────
    const ctxHash = hashContext(userContext);
    const cached = cache.get(ctxHash, message);
    if (cached) {
      return res.json({
        success: true,
        data: {
          reply: cached.response,
          model: 'cache',
          tokens: cached.tokens,
          cached: true,
          latencyMs: Date.now() - startTime,
        },
      });
    }

    // ── Build messages array ──────────────────────────────
    const systemPrompt = buildSystemPrompt(userContext);
    const messages = [
      { role: 'system', content: systemPrompt },
    ];

    // Add conversation history (last 10 turns max)
    if (Array.isArray(conversationHistory)) {
      const recent = conversationHistory.slice(-10);
      for (const msg of recent) {
        if (msg.role && msg.content) {
          messages.push({
            role: msg.role === 'user' ? 'user' : 'assistant',
            content: msg.content,
          });
        }
      }
    }

    // Add current message
    messages.push({ role: 'user', content: message.trim() });

    // ── Call OpenAI with fallback ─────────────────────────
    let response;
    let usedModel = PRIMARY_MODEL;

    try {
      response = await callOpenAI(messages, PRIMARY_MODEL);
    } catch (primaryError) {
      logger.warn(`Primary model (${PRIMARY_MODEL}) failed, falling back to ${FALLBACK_MODEL}`, {
        error: primaryError.message,
      });

      try {
        usedModel = FALLBACK_MODEL;
        response = await callOpenAI(messages, FALLBACK_MODEL);
      } catch (fallbackError) {
        logger.error('Both models failed', {
          primaryError: primaryError.message,
          fallbackError: fallbackError.message,
        });
        throw fallbackError;
      }
    }

    // ── Extract response ──────────────────────────────────
    const reply = response.choices?.[0]?.message?.content || '';
    const usage = response.usage || {};
    const tokens = {
      prompt: usage.prompt_tokens || 0,
      completion: usage.completion_tokens || 0,
      total: usage.total_tokens || 0,
    };

    // ── Track tokens ──────────────────────────────────────
    tokenTracker.record(sessionId, usedModel, usage);

    // ── Cache response ────────────────────────────────────
    cache.set(ctxHash, message, reply, tokens);

    // ── Log usage ─────────────────────────────────────────
    logger.info('Chat completed', {
      sessionId,
      model: usedModel,
      tokens,
      latencyMs: Date.now() - startTime,
      messageLength: message.length,
      replyLength: reply.length,
    });

    // ── Return structured response ────────────────────────
    return res.json({
      success: true,
      data: {
        reply,
        model: usedModel,
        tokens,
        cached: false,
        latencyMs: Date.now() - startTime,
      },
    });

  } catch (error) {
    logger.error('Chat endpoint error', {
      error: error.message,
      code: error.code,
      status: error.status,
    });

    // Map OpenAI errors to user-friendly messages
    let statusCode = 500;
    let errorCode = 'AI_ERROR';
    let errorMessage = 'Failed to generate a response. Please try again.';

    if (error.status === 401) {
      statusCode = 500; // Don't expose 401 to client
      errorCode = 'CONFIG_ERROR';
      errorMessage = 'AI service is misconfigured. Contact support.';
    } else if (error.status === 429) {
      statusCode = 429;
      errorCode = 'AI_RATE_LIMITED';
      errorMessage = 'AI service is busy. Please try again in a moment.';
    } else if (error.status === 503 || error.code === 'ECONNREFUSED') {
      statusCode = 503;
      errorCode = 'AI_UNAVAILABLE';
      errorMessage = 'AI service is temporarily unavailable.';
    }

    return res.status(statusCode).json({
      success: false,
      error: {
        code: errorCode,
        message: errorMessage,
      },
    });
  }
});

module.exports = router;
