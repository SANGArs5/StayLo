/**
 * End-to-End Security Verification for File Uploads Module
 *
 * Verifies:
 * 1. Unauthenticated upload blocked (401 Unauthorized)
 * 2. Unauthenticated download blocked (401 Unauthorized)
 * 3. File magic byte verification (disguised files rejected)
 * 4. SVG injection rejected
 * 5. Size limit enforcement (files > 5MB rejected)
 * 6. Path traversal attack prevented on download
 * 7. Genuine JPEG upload succeeds with randomized UUID filename
 * 8. Genuine PNG upload succeeds
 * 9. Authenticated download serves file with nosniff and CSP headers
 */

const http = require('http');

const BASE_URL = 'http://localhost:3000/api/v1';

// Helper to make HTTP requests
function httpRequest(url, options = {}, bodyBuffer = null) {
  return new Promise((resolve, reject) => {
    const parsedUrl = new URL(url);
    const reqOptions = {
      hostname: parsedUrl.hostname,
      port: parsedUrl.port,
      path: parsedUrl.pathname + parsedUrl.search,
      method: options.method || 'GET',
      headers: options.headers || {},
    };

    const req = http.request(reqOptions, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => {
        const fullBuffer = Buffer.concat(chunks);
        let json = null;
        try {
          json = JSON.parse(fullBuffer.toString('utf8'));
        } catch (_) {}
        resolve({
          statusCode: res.statusCode,
          headers: res.headers,
          body: json || fullBuffer.toString('utf8'),
          rawBuffer: fullBuffer,
        });
      });
    });

    req.on('error', reject);

    if (bodyBuffer) {
      req.write(bodyBuffer);
    }
    req.end();
  });
}

function buildMultipartFormData(fieldName, fileName, mimeType, fileBuffer) {
  const boundary = '----WebKitFormBoundary' + Math.random().toString(36).substring(2);
  const prefix = Buffer.from(
    `--${boundary}\r\nContent-Disposition: form-data; name="${fieldName}"; filename="${fileName}"\r\nContent-Type: ${mimeType}\r\n\r\n`
  );
  const suffix = Buffer.from(`\r\n--${boundary}--\r\n`);
  const body = Buffer.concat([prefix, fileBuffer, suffix]);

  return {
    boundary,
    body,
    headers: {
      'Content-Type': `multipart/form-data; boundary=${boundary}`,
      'Content-Length': body.length,
    },
  };
}

async function runUploadSecurityTests() {
  console.log('\n🔒 --- STARTING FILE UPLOADS E2E SECURITY SUITE ---\n');
  let passed = 0;
  let failed = 0;

  function assert(condition, testName, detail = '') {
    if (condition) {
      console.log(`  ✅ PASS: ${testName}`);
      passed++;
    } else {
      console.error(`  ❌ FAIL: ${testName} ${detail ? `(${detail})` : ''}`);
      failed++;
    }
  }

  // Step 0: Register/Login test user to obtain valid JWT token
  const testUsername = 'upload_sec_' + Date.now();
  const testEmail = `${testUsername}@example.com`;
  let accessToken = '';

  try {
    const regRes = await httpRequest(`${BASE_URL}/auth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
    }, Buffer.from(JSON.stringify({
      email: testEmail,
      username: testUsername,
      password: 'StrongPassword123!',
      full_name: 'Security Test User',
      phone_number: '+1234567890',
      role: 'LANDLORD',
    })));

    assert(regRes.statusCode === 201, 'Step 0: Register user for auth tests');
    accessToken = regRes.body.tokens.accessToken;
  } catch (err) {
    console.error('Failed to prepare test auth session:', err);
    process.exit(1);
  }

  const authHeaders = { Authorization: `Bearer ${accessToken}` };

  // Test 1: Reject unauthenticated upload
  try {
    const dummyJpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]);
    const form = buildMultipartFormData('file', 'test.jpg', 'image/jpeg', dummyJpeg);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers },
    }, form.body);

    assert(res.statusCode === 401, 'Test 1: Unauthenticated file upload is rejected (401)', `Got ${res.statusCode}`);
  } catch (err) {
    assert(false, 'Test 1: Unauthenticated file upload is rejected (401)', err.message);
  }

  // Test 2: Reject unauthenticated download
  try {
    const res = await httpRequest(`${BASE_URL}/uploads/00000000-0000-0000-0000-000000000000.jpg`, {
      method: 'GET',
    });

    assert(res.statusCode === 401, 'Test 2: Unauthenticated download is rejected (401)', `Got ${res.statusCode}`);
  } catch (err) {
    assert(false, 'Test 2: Unauthenticated download is rejected (401)', err.message);
  }

  // Test 3: Reject disguised executable / text file with image extension
  try {
    const fakeScript = Buffer.from('<?php echo "malicious payload"; ?>');
    const form = buildMultipartFormData('file', 'malicious.jpg', 'image/jpeg', fakeScript);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers, ...authHeaders },
    }, form.body);

    assert(res.statusCode === 400, 'Test 3: Disguised script with .jpg extension is rejected (400)', `Got ${res.statusCode}`);
  } catch (err) {
    assert(false, 'Test 3: Disguised script is rejected (400)', err.message);
  }

  // Test 4: Reject SVG file
  try {
    const svgContent = Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>');
    const form = buildMultipartFormData('file', 'vector.png', 'image/png', svgContent);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers, ...authHeaders },
    }, form.body);

    assert(res.statusCode === 400, 'Test 4: Disguised SVG is rejected (400)', `Got ${res.statusCode}`);
  } catch (err) {
    assert(false, 'Test 4: Disguised SVG is rejected (400)', err.message);
  }

  // Test 5: Reject file exceeding 5MB
  try {
    // 5.5MB buffer
    const oversizedBuffer = Buffer.alloc(5.5 * 1024 * 1024);
    // Add valid JPEG header
    oversizedBuffer[0] = 0xff;
    oversizedBuffer[1] = 0xd8;
    oversizedBuffer[2] = 0xff;
    oversizedBuffer[3] = 0xe0;

    const form = buildMultipartFormData('file', 'large.jpg', 'image/jpeg', oversizedBuffer);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers, ...authHeaders },
    }, form.body);

    assert(
      res.statusCode === 400 || res.statusCode === 413,
      'Test 5: File exceeding 5MB is rejected (400 or 413)',
      `Got ${res.statusCode}`
    );
  } catch (err) {
    assert(false, 'Test 5: File exceeding 5MB is rejected', err.message);
  }

  // Test 6: Path traversal attempt on download
  try {
    const res = await httpRequest(`${BASE_URL}/uploads/..%2F..%2Fpackage.json`, {
      method: 'GET',
      headers: { ...authHeaders },
    });

    assert(
      res.statusCode === 400 || res.statusCode === 403 || res.statusCode === 404,
      'Test 6: Path traversal attempt on download is blocked',
      `Got ${res.statusCode}`
    );
  } catch (err) {
    assert(false, 'Test 6: Path traversal attempt', err.message);
  }

  // Test 7: Successful genuine JPEG upload
  let uploadedJpegFilename = '';
  try {
    // Valid 1x1 JPEG minimal bytes
    const validJpeg = Buffer.from([
      0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01,
      0x01, 0x01, 0x00, 0x48, 0x00, 0x48, 0x00, 0x00, 0xff, 0xdb, 0x00, 0x43,
      0x00, 0x08, 0x06, 0x06, 0x07, 0x06, 0x05, 0x08, 0x07, 0x07, 0x07, 0x09,
      0x09, 0x08, 0x0a, 0x0c, 0x14, 0x0d, 0x0c, 0x0b, 0x0b, 0x0c, 0x19, 0x12,
      0x13, 0x0f, 0x14, 0x1d, 0x1a, 0x1f, 0x1e, 0x1d, 0x1a, 0x1c, 0x1c, 0x20,
      0x24, 0x2e, 0x27, 0x20, 0x22, 0x2c, 0x23, 0x1c, 0x1c, 0x28, 0x37, 0x29,
      0x2c, 0x30, 0x31, 0x34, 0x34, 0x34, 0x1f, 0x27, 0x39, 0x3d, 0x38, 0x32,
      0x3c, 0x2e, 0x33, 0x34, 0x32, 0xff, 0xc0, 0x00, 0x0b, 0x08, 0x00, 0x01,
      0x00, 0x01, 0x01, 0x01, 0x11, 0x00, 0xff, 0xc4, 0x00, 0x1f, 0x00, 0x00,
      0x01, 0x05, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08,
      0x09, 0x0a, 0x0b, 0xff, 0xda, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3f,
      0x00, 0xbf, 0x00, 0xff, 0xd9,
    ]);

    const form = buildMultipartFormData('file', 'receipt_payment.jpg', 'image/jpeg', validJpeg);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers, ...authHeaders },
    }, form.body);

    const isCreated = res.statusCode === 201;
    const hasUuid = res.body?.filename && /^[0-9a-f-]{36}\.jpg$/i.test(res.body.filename);
    const hasUrl = res.body?.url?.startsWith('/api/v1/uploads/');

    assert(
      isCreated && hasUuid && hasUrl,
      'Test 7: Genuine JPEG upload succeeds with randomized UUID filename',
      `Status: ${res.statusCode}, Body: ${JSON.stringify(res.body)}`
    );

    if (hasUuid) {
      uploadedJpegFilename = res.body.filename;
    }
  } catch (err) {
    assert(false, 'Test 7: Genuine JPEG upload', err.message);
  }

  // Test 8: Successful genuine PNG upload
  try {
    // Valid PNG minimal 1x1 bytes
    const validPng = Buffer.from([
      0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, // PNG Signature
      0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52, // IHDR
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89,
      0x00, 0x00, 0x00, 0x0a, 0x49, 0x44, 0x41, 0x54, // IDAT
      0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4,
      0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, // IEND
      0xae, 0x42, 0x60, 0x82,
    ]);

    const form = buildMultipartFormData('file', 'khqr_code.png', 'image/png', validPng);
    const res = await httpRequest(`${BASE_URL}/uploads`, {
      method: 'POST',
      headers: { ...form.headers, ...authHeaders },
    }, form.body);

    const isCreated = res.statusCode === 201;
    const hasUuid = res.body?.filename && /^[0-9a-f-]{36}\.png$/i.test(res.body.filename);

    assert(
      isCreated && hasUuid,
      'Test 8: Genuine PNG upload succeeds with randomized UUID filename',
      `Status: ${res.statusCode}, Filename: ${res.body?.filename}`
    );
  } catch (err) {
    assert(false, 'Test 8: Genuine PNG upload', err.message);
  }

  // Test 9: Authenticated download with security headers
  if (uploadedJpegFilename) {
    try {
      const res = await httpRequest(`${BASE_URL}/uploads/${uploadedJpegFilename}`, {
        method: 'GET',
        headers: { ...authHeaders },
      });

      const is200 = res.statusCode === 200;
      const isJpegType = res.headers['content-type'] === 'image/jpeg';
      const hasNosniff = res.headers['x-content-type-options'] === 'nosniff';
      const hasCsp = typeof res.headers['content-security-policy'] === 'string';

      assert(
        is200 && isJpegType && hasNosniff && hasCsp,
        'Test 9: Authenticated download serves file with nosniff and CSP headers',
        `Status: ${res.statusCode}, Content-Type: ${res.headers['content-type']}, Nosniff: ${hasNosniff}`
      );
    } catch (err) {
      assert(false, 'Test 9: Authenticated download', err.message);
    }
  }

  console.log(`\nResults: ${passed} passed, ${failed} failed.\n`);
  if (failed > 0) {
    process.exit(1);
  }
}

runUploadSecurityTests().catch((err) => {
  console.error('Fatal test error:', err);
  process.exit(1);
});
