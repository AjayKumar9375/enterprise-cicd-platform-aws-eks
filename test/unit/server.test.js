const assert = require('node:assert/strict');
const { test } = require('node:test');
const { createServer } = require('../../src/server');

function request(server, path) {
  return new Promise((resolve, reject) => {
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      const req = require('node:http').request(
        { hostname: '127.0.0.1', port, path, method: 'GET' },
        (res) => {
          let body = '';
          res.setEncoding('utf8');
          res.on('data', (chunk) => {
            body += chunk;
          });
          res.on('end', () => {
            server.close(() => resolve({ statusCode: res.statusCode, body, headers: res.headers }));
          });
        }
      );
      req.on('error', (err) => {
        server.close(() => reject(err));
      });
      req.end();
    });
  });
}

test('health endpoint returns service status', async () => {
  const server = createServer({ serviceName: 'unit-test-service', version: 'test' });
  const response = await request(server, '/healthz');

  assert.equal(response.statusCode, 200);
  assert.deepEqual(JSON.parse(response.body), {
    status: 'ok',
    service: 'unit-test-service',
    version: 'test'
  });
});

test('unknown route returns 404', async () => {
  const server = createServer();
  const response = await request(server, '/missing');

  assert.equal(response.statusCode, 404);
  assert.equal(JSON.parse(response.body).error, 'not_found');
});
