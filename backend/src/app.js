const express = require('express');
const cors = require('cors');
const helmet = require('helmet');

const chatRouter = require('./routes/chat');
const healthRouter = require('./routes/health');
const { globalErrorHandler } = require('./middleware/errorHandler');
const logger = require('./utils/logger');

const app = express();

// ── Security ────────────────────────────────────────────────
app.use(helmet());

// ── CORS – allow Flutter emulator + localhost ───────────────
app.use(cors({
  origin: [
    'http://localhost:*',
    'http://127.0.0.1:*',
    'http://10.0.2.2:*',       // Android emulator
    'http://10.0.3.2:*',       // Genymotion emulator
    /^http:\/\/192\.168\.\d+\.\d+/,  // Local network
  ],
  methods: ['GET', 'POST'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Session-ID'],
  maxAge: 86400,
}));

// ── Body parsing ────────────────────────────────────────────
app.use(express.json({ limit: '10kb' }));

// ── Request logging ─────────────────────────────────────────
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    logger.http(`${req.method} ${req.path} ${res.statusCode} ${Date.now() - start}ms`);
  });
  next();
});

// ── Routes ──────────────────────────────────────────────────
app.use('/health', healthRouter);
app.use('/chat', chatRouter);

// ── 404 ─────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: { code: 'NOT_FOUND', message: `Route ${req.path} not found` },
  });
});

// ── Global error handler ────────────────────────────────────
app.use(globalErrorHandler);

module.exports = app;
