const logger = require('../utils/logger');

/**
 * Global Express error handler.
 */
function globalErrorHandler(err, req, res, _next) {
  logger.error('Unhandled error', {
    error: err.message,
    stack: err.stack,
    path: req.path,
    method: req.method,
  });

  const statusCode = err.statusCode || 500;

  res.status(statusCode).json({
    success: false,
    error: {
      code: err.code || 'INTERNAL_ERROR',
      message: process.env.NODE_ENV === 'production'
        ? 'An internal error occurred.'
        : err.message,
    },
  });
}

module.exports = { globalErrorHandler };
