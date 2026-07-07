const http = require('node:http');

function jsonResponse(res, statusCode, body) {
  const payload = JSON.stringify(body);
  res.writeHead(statusCode, {
    'content-type': 'application/json',
    'content-length': Buffer.byteLength(payload)
  });
  res.end(payload);
}

function textResponse(res, statusCode, body) {
  res.writeHead(statusCode, {
    'content-type': 'text/plain; version=0.0.4',
    'content-length': Buffer.byteLength(body)
  });
  res.end(body);
}

function createServer(options = {}) {
  const serviceName = options.serviceName || process.env.SERVICE_NAME || 'enterprise-app';
  const version = options.version || process.env.APP_VERSION || 'local';
  const startedAt = Date.now();

  return http.createServer((req, res) => {
    if (req.method !== 'GET') {
      return jsonResponse(res, 405, { error: 'method_not_allowed' });
    }

    if (req.url === '/healthz') {
      return jsonResponse(res, 200, { status: 'ok', service: serviceName, version });
    }

    if (req.url === '/readyz') {
      return jsonResponse(res, 200, { status: 'ready', service: serviceName });
    }

    if (req.url === '/metrics') {
      const uptimeSeconds = Math.floor((Date.now() - startedAt) / 1000);
      return textResponse(
        res,
        200,
        [
          '# HELP enterprise_app_up Application availability.',
          '# TYPE enterprise_app_up gauge',
          'enterprise_app_up 1',
          '# HELP enterprise_app_uptime_seconds Application uptime in seconds.',
          '# TYPE enterprise_app_uptime_seconds gauge',
          `enterprise_app_uptime_seconds ${uptimeSeconds}`,
          ''
        ].join('\n')
      );
    }

    if (req.url === '/') {
      return jsonResponse(res, 200, {
        service: serviceName,
        version,
        message: 'Enterprise app is running'
      });
    }

    return jsonResponse(res, 404, { error: 'not_found' });
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 8080);
  const server = createServer();
  server.listen(port, '0.0.0.0', () => {
    console.log(`enterprise-app listening on ${port}`);
  });
}

module.exports = { createServer };
