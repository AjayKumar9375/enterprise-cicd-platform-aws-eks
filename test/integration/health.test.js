const assert = require('node:assert/strict');
const http = require('node:http');
const { test } = require('node:test');
const { createServer } = require('../../src/server');

function get(baseUrl, path) {
  return new Promise((resolve, reject) => {
    http.get(`${baseUrl}${path}`, (res) => {
      let body = '';
      res.setEncoding('utf8');
      res.on('data', (chunk) => {
        body += chunk;
      });
      res.on('end', () => resolve({ statusCode: res.statusCode, body, headers: res.headers }));
    }).on('error', reject);
  });
}

test('application exposes readiness and metrics endpoints', async () => {
  const server = createServer({ serviceName: 'integration-test-service', version: 'test' });

  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const baseUrl = `http://127.0.0.1:${server.address().port}`;

  try {
    const readiness = await get(baseUrl, '/readyz');
    const metrics = await get(baseUrl, '/metrics');

    assert.equal(readiness.statusCode, 200);
    assert.equal(JSON.parse(readiness.body).status, 'ready');
    assert.equal(metrics.statusCode, 200);
    assert.match(metrics.body, /enterprise_app_up 1/);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});
