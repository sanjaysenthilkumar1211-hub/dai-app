require('dotenv').config();

const app = require('./app');
const logger = require('./utils/logger');

const PORT = process.env.PORT || 3000;

app.listen(PORT, '0.0.0.0', () => {
  logger.info(`DAI PREDICTOR Backend running on port ${PORT}`);
  logger.info(`Environment: ${process.env.NODE_ENV || 'development'}`);
  logger.info(`Primary model: ${process.env.AI_PRIMARY_MODEL || 'gpt-4o-mini'}`);
  logger.info(`Fallback model: ${process.env.AI_FALLBACK_MODEL || 'gpt-3.5-turbo'}`);
  logger.info(`Health check: http://localhost:${PORT}/health`);
  logger.info(`Chat endpoint: POST http://localhost:${PORT}/chat`);
});
