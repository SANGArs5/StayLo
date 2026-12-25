/**
 * End-to-End Integration Tests for Dashboard Module
 * Verifies:
 * - RBAC (Landlord vs Renter dashboard access)
 * - Real aggregated metrics from PostgreSQL (financial, occupancy, action counts)
 * - Zero leakage of sensitive fields (password_hash, token_hash, code_hash)
 */

const http = require('http');

const BASE_URL = 'http://localhost:3000/api/v1';

function httpRequest(url, options = {}, bodyObj = null) {
  return new Promise((resolve, reject) => {
    const parsedUrl = new URL(url);
    const bodyStr = bodyObj ? JSON.stringify(bodyObj) : null;
    const reqOptions = {
      hostname: parsedUrl.hostname,
      port: parsedUrl.port,
      path: parsedUrl.pathname + parsedUrl.search,
      method: options.method || 'GET',
      headers: {
        'Content-Type': 'application/json',
        ...(bodyStr ? { 'Content-Length': Buffer.byteLength(bodyStr) } : {}),
        ...(options.headers || {}),
      },
    };

    const req = http.request(reqOptions, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => {
        let json = null;
        try {
          json = JSON.parse(data);
        } catch (_) {}
        resolve({
          statusCode: res.statusCode,
          headers: res.headers,
          body: json || data,
        });
      });
    });

    req.on('error', reject);
    if (bodyStr) req.write(bodyStr);
    req.end();
  });
}

async function registerAndLogin(username, role) {
  const email = `${username}@staylo.test`;
  const regRes = await httpRequest(`${BASE_URL}/auth/register`, { method: 'POST' }, {
    email,
    username,
    password: 'StrongPassword123!',
    full_name: `${username} FullName`,
    phone_number: '+123456789',
    role,
  });

  if (regRes.statusCode === 201) {
    return regRes.body.tokens.accessToken;
  }

  const loginRes = await httpRequest(`${BASE_URL}/auth/login`, { method: 'POST' }, {
    username,
    password: 'StrongPassword123!',
  });

  return loginRes.body.tokens.accessToken;
}

async function runTests() {
  console.log('📊 Starting Dashboard E2E Test Suite...\n');
  let passed = 0;
  let failed = 0;

  function assert(condition, message) {
    if (condition) {
      console.log(`  ✅ PASS: ${message}`);
      passed++;
    } else {
      console.error(`  ❌ FAIL: ${message}`);
      failed++;
    }
  }

  try {
    const timestamp = Date.now();
    const landlordToken = await registerAndLogin(`dash_ll_${timestamp}`, 'LANDLORD');
    const renterToken = await registerAndLogin(`dash_rt_${timestamp}`, 'RENTER');

    // TEST 1: Unauthenticated dashboard access rejected (401)
    const unauthLL = await httpRequest(`${BASE_URL}/dashboard/landlord`);
    assert(unauthLL.statusCode === 401, 'Unauthenticated GET /dashboard/landlord rejected (401)');

    const unauthRT = await httpRequest(`${BASE_URL}/dashboard/renter`);
    assert(unauthRT.statusCode === 401, 'Unauthenticated GET /dashboard/renter rejected (401)');

    // TEST 2: RBAC - Renter cannot access landlord dashboard
    const rbacLL = await httpRequest(`${BASE_URL}/dashboard/landlord`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterToken}` },
    });
    assert(rbacLL.statusCode === 403, 'RBAC: Renter rejected from GET /dashboard/landlord (403)');

    // TEST 3: RBAC - Landlord cannot access renter dashboard
    const rbacRT = await httpRequest(`${BASE_URL}/dashboard/renter`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordToken}` },
    });
    assert(rbacRT.statusCode === 403, 'RBAC: Landlord rejected from GET /dashboard/renter (403)');

    // TEST 4: Landlord accesses their dashboard
    const llDashRes = await httpRequest(`${BASE_URL}/dashboard/landlord`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordToken}` },
    });
    assert(llDashRes.statusCode === 200, 'Landlord retrieves dashboard metrics (200)');
    const llData = llDashRes.body;
    assert(llData.financial !== undefined, 'Dashboard contains financial metrics');
    assert(llData.rooms !== undefined, 'Dashboard contains room occupancy counts');
    assert(llData.leases !== undefined, 'Dashboard contains lease counts');
    assert(llData.profile?.role === 'LANDLORD', 'Dashboard contains landlord profile');

    // TEST 5: Security audit - Zero sensitive credentials returned
    const jsonStr = JSON.stringify(llData);
    assert(!jsonStr.includes('password_hash'), 'Security Audit: password_hash never exposed in response');
    assert(!jsonStr.includes('token_hash'), 'Security Audit: token_hash never exposed in response');
    assert(!jsonStr.includes('code_hash'), 'Security Audit: code_hash never exposed in response');

    // TEST 6: Renter accesses their dashboard
    const rtDashRes = await httpRequest(`${BASE_URL}/dashboard/renter`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterToken}` },
    });
    assert(rtDashRes.statusCode === 200, 'Renter retrieves dashboard summary (200)');
    const rtData = rtDashRes.body;
    assert(rtData.profile?.role === 'RENTER', 'Dashboard contains renter profile');
    assert(rtData.outstanding_balance !== undefined, 'Dashboard contains outstanding balance');

  } catch (err) {
    console.error('Unhandled error during testing:', err);
    failed++;
  }

  console.log(`\n========================================`);
  console.log(`Dashboard Tests: ${passed} Passed, ${failed} Failed`);
  console.log(`========================================\n`);

  if (failed > 0) process.exit(1);
}

runTests();
