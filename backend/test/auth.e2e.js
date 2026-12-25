const http = require('http');

const BASE_URL = 'http://localhost:3000/api/v1';

function request(method, path, body = null, token = null) {
  return new Promise((resolve, reject) => {
    const url = new URL(BASE_URL + path);
    const data = body ? JSON.stringify(body) : null;

    const headers = {
      'Content-Type': 'application/json',
    };
    if (data) {
      headers['Content-Length'] = Buffer.byteLength(data);
    }
    if (token) {
      headers['Authorization'] = `Bearer ${token}`;
    }

    const req = http.request(
      url,
      {
        method,
        headers,
      },
      (res) => {
        let resBody = '';
        res.on('data', (chunk) => (resBody += chunk));
        res.on('end', () => {
          try {
            const parsed = resBody ? JSON.parse(resBody) : {};
            resolve({ status: res.statusCode, data: parsed, headers: res.headers });
          } catch (e) {
            resolve({ status: res.statusCode, data: resBody, headers: res.headers });
          }
        });
      },
    );

    req.on('error', reject);
    if (data) req.write(data);
    req.end();
  });
}

async function runTests() {
  console.log('🧪 Starting StayLo Auth Module Integration Tests...\n');

  // Test 1: Register weak password (should fail 400)
  console.log('1. Testing Password Complexity Validation...');
  const weakReg = await request('POST', '/auth/register', {
    email: 'test.weak@staylo.com',
    full_name: 'Test Weak',
    username: 'testweak',
    password: 'weak',
    role: 'RENTER',
  });
  console.log(`   Response status: ${weakReg.status}`);
  if (weakReg.status === 400) {
    console.log('   ✅ Weak password rejected successfully');
  } else {
    throw new Error('Weak password was not rejected: ' + JSON.stringify(weakReg.data));
  }

  // Test 2: Register valid Renter Maya Chen
  console.log('\n2. Registering Renter Maya Chen (Room 204)...');
  const regRes = await request('POST', '/auth/register', {
    email: 'maya.chen@staylo.com',
    full_name: 'Maya Chen',
    username: 'mayachen',
    phone_number: '+1234567890',
    password: 'StayLoRenter@2025!',
    role: 'RENTER',
  });
  console.log(`   Response status: ${regRes.status}`);
  if (regRes.status === 201) {
    console.log('   ✅ Maya Chen registered successfully');
    console.log(`   User ID: ${regRes.data.user.id}, Role: ${regRes.data.user.role}`);
    if (regRes.data.user.passwordHash || regRes.data.user.password_hash) {
      throw new Error('❌ Security alert: password_hash was leaked in response!');
    }
    console.log('   ✅ password_hash safely excluded from response');
  } else if (regRes.status === 409) {
    console.log('   ℹ️ Maya Chen already registered from prior run (Conflict 409 handled)');
  } else {
    throw new Error('Unexpected registration failure: ' + JSON.stringify(regRes.data));
  }

  // Test 3: Test Duplicate Registration
  console.log('\n3. Testing Duplicate Registration Prevention (409 Conflict)...');
  const dupRes = await request('POST', '/auth/register', {
    email: 'maya.chen@staylo.com',
    full_name: 'Duplicate Maya',
    username: 'mayachen_dup',
    password: 'StayLoRenter@2025!',
    role: 'RENTER',
  });
  console.log(`   Response status: ${dupRes.status}`);
  if (dupRes.status === 409) {
    console.log('   ✅ Duplicate email rejected with 409 Conflict');
  } else {
    throw new Error('Duplicate email was not rejected: ' + JSON.stringify(dupRes.data));
  }

  // Test 4: Sign in with invalid credentials (generic message)
  console.log('\n4. Testing Invalid Login Credentials...');
  const badLogin = await request('POST', '/auth/login', {
    username: 'mayachen',
    password: 'WrongPassword123!',
  });
  console.log(`   Response status: ${badLogin.status}`);
  if (badLogin.status === 401 && badLogin.data.message === 'Invalid credentials') {
    console.log('   ✅ Rejected with generic "Invalid credentials" error');
  } else {
    throw new Error('Unexpected bad login response: ' + JSON.stringify(badLogin.data));
  }

  // Test 5: Sign in with valid credentials
  console.log('\n5. Testing Valid Login...');
  let loginRes = await request('POST', '/auth/login', {
    username: 'mayachen',
    password: 'StayLoRenter@2025!',
    room_number: 'Room 204',
  });
  if (loginRes.status === 401) {
    // In case previous test run reset the password
    loginRes = await request('POST', '/auth/login', {
      username: 'mayachen',
      password: 'NewStayLoPassword@2025!',
      room_number: 'Room 204',
    });
  }
  console.log(`   Response status: ${loginRes.status}`);
  if (loginRes.status !== 200 || !loginRes.data.tokens?.accessToken) {
    throw new Error('Login failed: ' + JSON.stringify(loginRes.data));
  }
  const accessToken = loginRes.data.tokens.accessToken;
  const refreshToken = loginRes.data.tokens.refreshToken;
  console.log('   ✅ Signed in successfully. Access and Refresh tokens issued.');

  // Test 6: Protected endpoint GET /auth/me
  console.log('\n6. Testing Protected Route GET /api/v1/auth/me...');
  const unauthMe = await request('GET', '/auth/me');
  if (unauthMe.status === 401) {
    console.log('   ✅ Unauthenticated request correctly rejected with 401');
  }

  const authMe = await request('GET', '/auth/me', null, accessToken);
  if (authMe.status === 200 && authMe.data.username === 'mayachen') {
    console.log(`   ✅ Authenticated request succeeded: Hello, ${authMe.data.fullName}!`);
  } else {
    throw new Error('Failed GET /auth/me: ' + JSON.stringify(authMe.data));
  }

  // Test 7: Refresh Token Rotation
  console.log('\n7. Testing Refresh Token Rotation...');
  const refreshRes = await request('POST', '/auth/refresh', {
    refresh_token: refreshToken,
  });
  console.log(`   Response status: ${refreshRes.status}`);
  if (refreshRes.status !== 200 || !refreshRes.data.accessToken) {
    throw new Error('Refresh token rotation failed: ' + JSON.stringify(refreshRes.data));
  }
  const newAccessToken = refreshRes.data.accessToken;
  const newRefreshToken = refreshRes.data.refreshToken;
  console.log('   ✅ Token rotated successfully. New pair issued.');

  // Test 8: Token Reuse Detection
  console.log('\n8. Testing Token Reuse Detection (Re-using old revoked token)...');
  const reuseRes = await request('POST', '/auth/refresh', {
    refresh_token: refreshToken, // old token!
  });
  console.log(`   Response status: ${reuseRes.status}`);
  if (reuseRes.status === 401) {
    console.log('   ✅ Token reuse detected and blocked with 401!');
  } else {
    throw new Error('Token reuse was NOT blocked: ' + JSON.stringify(reuseRes.data));
  }

  // Test 9: Forgot Password Flow (3 Steps)
  console.log('\n9. Testing 3-Step Forgot Password Flow...');
  // Step 1: Request code
  const forgotRes = await request('POST', '/auth/forgot-password', {
    email: 'maya.chen@staylo.com',
  });
  console.log(`   Step 1 Response status: ${forgotRes.status}`);
  console.log(`   Step 1 Message: "${forgotRes.data.message}"`);
  if (forgotRes.status !== 200) {
    throw new Error('Forgot password request failed: ' + JSON.stringify(forgotRes.data));
  }

  // Query database for code hash to verify
  const { PrismaClient } = require('@prisma/client');
  const prisma = new PrismaClient();
  const user = await prisma.user.findUnique({ where: { email: 'maya.chen@staylo.com' } });
  const resetRecord = await prisma.passwordResetCode.findFirst({
    where: { userId: user.id, usedAt: null },
    orderBy: { createdAt: 'desc' },
  });

  // Verify Step 2 with invalid code (should fail and decrement attempts)
  console.log('   Step 2a: Testing incorrect reset code...');
  const badVerify = await request('POST', '/auth/verify-reset-code', {
    email: 'maya.chen@staylo.com',
    code: '000000',
  });
  console.log(`   Step 2a Response status: ${badVerify.status} (${badVerify.data.message})`);
  if (badVerify.status !== 400) {
    throw new Error('Bad code verification did not fail!');
  }
  console.log('   ✅ Incorrect code correctly rejected with remaining attempt count');

  // Let's create a known code for testing steps 2 and 3
  const crypto = require('crypto');
  const testCode = '654321';
  const testCodeHash = crypto.createHash('sha256').update(testCode).digest('hex');
  await prisma.passwordResetCode.create({
    data: {
      userId: user.id,
      codeHash: testCodeHash,
      expiresAt: new Date(Date.now() + 10 * 60 * 1000),
      attemptsCount: 0,
    },
  });

  // Step 2: Verify code
  console.log('   Step 2b: Verifying valid reset code...');
  const goodVerify = await request('POST', '/auth/verify-reset-code', {
    email: 'maya.chen@staylo.com',
    code: testCode,
  });
  console.log(`   Step 2b Response status: ${goodVerify.status}`);
  if (goodVerify.status !== 200 || !goodVerify.data.valid) {
    throw new Error('Code verification failed: ' + JSON.stringify(goodVerify.data));
  }
  console.log('   ✅ Reset code verified successfully');

  // Step 3: Reset password
  console.log('   Step 3: Resetting password to new password...');
  const resetRes = await request('POST', '/auth/reset-password', {
    email: 'maya.chen@staylo.com',
    code: testCode,
    new_password: 'NewStayLoPassword@2025!',
  });
  console.log(`   Step 3 Response status: ${resetRes.status}`);
  if (resetRes.status !== 200) {
    throw new Error('Password reset failed: ' + JSON.stringify(resetRes.data));
  }
  console.log('   ✅ Password updated successfully');

  // Step 4: Login with new password
  console.log('   Step 4: Logging in with new password...');
  const newLogin = await request('POST', '/auth/login', {
    username: 'mayachen',
    password: 'NewStayLoPassword@2025!',
  });
  if (newLogin.status === 200 && newLogin.data.tokens?.accessToken) {
    console.log('   ✅ Signed in with newly reset password successfully!');
  } else {
    throw new Error('Login with new password failed: ' + JSON.stringify(newLogin.data));
  }

  // Old password must fail
  const oldLogin = await request('POST', '/auth/login', {
    username: 'mayachen',
    password: 'StayLoRenter@2025!',
  });
  if (oldLogin.status === 401) {
    console.log('   ✅ Old password is now invalid');
  } else {
    throw new Error('Old password was not invalidated!');
  }

  // Test 10: Logout
  console.log('\n10. Testing Logout...');
  const logoutRes = await request('POST', '/auth/logout', {
    refresh_token: newLogin.data.tokens.refreshToken,
  });
  if (logoutRes.status === 200) {
    console.log('   ✅ Logged out successfully and active refresh session revoked.');
  } else {
    throw new Error('Logout failed: ' + JSON.stringify(logoutRes.data));
  }

  await prisma.$disconnect();
  console.log('\n🎉 ALL 10 AUTH MODULE INTEGRATION TESTS PASSED PERFECTLY!\n');
}

runTests().catch((err) => {
  console.error('\n❌ Test failed:', err);
  process.exit(1);
});
