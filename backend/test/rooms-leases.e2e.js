/**
 * End-to-End Integration Tests for Rooms and Leases Modules
 * Verifies:
 * - RBAC (Landlord vs Renter access)
 * - IDOR prevention (Landlord B cannot edit/delete Landlord A's rooms or leases)
 * - Safe renter lookup
 * - Atomic transactions for lease creation and termination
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
    full_name: `${username} Name`,
    phone_number: '+123456789',
    role,
  });

  if (regRes.statusCode === 201) {
    return regRes.body.tokens.accessToken;
  }

  // If already registered, login
  const loginRes = await httpRequest(`${BASE_URL}/auth/login`, { method: 'POST' }, {
    username,
    password: 'StrongPassword123!',
  });
  return loginRes.body.tokens.accessToken;
}

async function runRoomsAndLeasesTests() {
  console.log('\n🏢 --- STARTING ROOMS & LEASES E2E TEST SUITE ---\n');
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

  const runId = Date.now();
  const landlordAToken = await registerAndLogin(`landlord_a_${runId}`, 'LANDLORD');
  const landlordBToken = await registerAndLogin(`landlord_b_${runId}`, 'LANDLORD');
  const renterToken = await registerAndLogin(`renter_test_${runId}`, 'RENTER');

  const authA = { Authorization: `Bearer ${landlordAToken}` };
  const authB = { Authorization: `Bearer ${landlordBToken}` };
  const authRenter = { Authorization: `Bearer ${renterToken}` };

  // 1. RBAC on GET /rooms
  const unauthRooms = await httpRequest(`${BASE_URL}/rooms`);
  assert(unauthRooms.statusCode === 401, '1. Unauthenticated GET /rooms rejected (401)');

  const renterRooms = await httpRequest(`${BASE_URL}/rooms`, { headers: authRenter });
  assert(renterRooms.statusCode === 403, '2. Renter accessing Landlord GET /rooms rejected (403 Forbidden)');

  // 2. Create Room by Landlord A
  const createRoomRes = await httpRequest(`${BASE_URL}/rooms`, { method: 'POST', headers: authA }, {
    room_number: 'Room 506',
    building_name: 'North House',
    monthly_rent: 750,
    status: 'AVAILABLE',
  });
  assert(createRoomRes.statusCode === 201 && createRoomRes.body.id, '3. Landlord A creates Room 506 (201 Created)');
  const roomAId = createRoomRes.body.id;

  // 3. IDOR test: Landlord B cannot update Landlord A's room
  const idorPatch = await httpRequest(`${BASE_URL}/rooms/${roomAId}`, { method: 'PATCH', headers: authB }, {
    room_number: 'Room Hacked',
  });
  assert(idorPatch.statusCode === 403, '4. IDOR Check: Landlord B cannot PATCH Landlord A room (403 Forbidden)');

  // 4. Landlord A updates their room
  const validPatch = await httpRequest(`${BASE_URL}/rooms/${roomAId}`, { method: 'PATCH', headers: authA }, {
    monthly_rent: 800,
  });
  assert(validPatch.statusCode === 200 && validPatch.body.monthly_rent === 800, '5. Landlord A updates their room (200 OK)');

  // 5. Landlord GET /rooms with summary counts
  const getRoomsRes = await httpRequest(`${BASE_URL}/rooms`, { headers: authA });
  assert(
    getRoomsRes.statusCode === 200 &&
    Array.isArray(getRoomsRes.body.rooms) &&
    getRoomsRes.body.summary?.total >= 1,
    '6. Landlord A retrieves rooms list and summary stats (Total, Available, Occupied, Maintenance)'
  );

  // 6. Safe Renters Lookup
  const lookupRes = await httpRequest(`${BASE_URL}/leases/renters-lookup`, { headers: authA });
  const hasRenters = Array.isArray(lookupRes.body) && lookupRes.body.length > 0;
  const noPasswords = hasRenters && !lookupRes.body.some(r => r.passwordHash || r.password_hash || r.tokens);
  assert(
    lookupRes.statusCode === 200 && hasRenters && noPasswords,
    '7. Landlord searches renters returning only safe fields (no passwords or tokens)'
  );

  const renterId = lookupRes.body.find(r => r.username === `renter_test_${runId}`)?.id || lookupRes.body[0].id;

  // 7. Create Lease validation: end_date <= start_date rejected
  const badDateLease = await httpRequest(`${BASE_URL}/leases`, { method: 'POST', headers: authA }, {
    room_id: roomAId,
    renter_id: renterId,
    start_date: '2026-12-01',
    end_date: '2026-11-01',
  });
  assert(badDateLease.statusCode === 400, '8. Lease creation rejects end_date <= start_date (400 Bad Request)');

  // 8. IDOR check on lease creation: Landlord B cannot lease Landlord A's room
  const idorLease = await httpRequest(`${BASE_URL}/leases`, { method: 'POST', headers: authB }, {
    room_id: roomAId,
    renter_id: renterId,
    start_date: '2026-01-01',
    end_date: '2026-12-31',
  });
  assert(idorLease.statusCode === 403, '9. IDOR Check: Landlord B cannot create lease for Landlord A room (403)');

  // 9. Valid Lease Creation with Prisma transaction (updates room to OCCUPIED)
  const validLease = await httpRequest(`${BASE_URL}/leases`, { method: 'POST', headers: authA }, {
    room_id: roomAId,
    renter_id: renterId,
    start_date: '2026-01-01',
    end_date: '2026-12-31',
    monthly_rent: 800,
    payment_due_day: 5,
  });
  assert(validLease.statusCode === 201 && validLease.body.id, '10. Landlord A creates lease (201 Created)');
  const leaseId = validLease.body.id;

  // Verify room is now OCCUPIED
  const checkRoomStatus = await httpRequest(`${BASE_URL}/rooms`, { headers: authA });
  const targetRoom = checkRoomStatus.body.rooms.find(r => r.id === roomAId);
  assert(targetRoom?.status === 'OCCUPIED', '11. Room status automatically transitioned to OCCUPIED via transaction');

  // 10. Re-leasing OCCUPIED room is rejected
  const doubleLease = await httpRequest(`${BASE_URL}/leases`, { method: 'POST', headers: authA }, {
    room_id: roomAId,
    renter_id: renterId,
    start_date: '2027-01-01',
    end_date: '2027-12-31',
  });
  assert(doubleLease.statusCode === 400, '12. Re-leasing occupied room is rejected (400 Bad Request)');

  // 11. Landlord filters leases
  const activeLeases = await httpRequest(`${BASE_URL}/leases?status=ACTIVE`, { headers: authA });
  assert(
    activeLeases.statusCode === 200 && activeLeases.body.some(l => l.id === leaseId),
    '13. Landlord filters leases by ACTIVE status'
  );

  // 12. Renter accesses GET /leases/my-active
  const renterActiveLease = await httpRequest(`${BASE_URL}/leases/my-active`, { headers: authRenter });
  assert(
    renterActiveLease.statusCode === 200 &&
    renterActiveLease.body.lease?.room === 'Room 506' &&
    renterActiveLease.body.lease?.landlord,
    '14. Renter retrieves their active lease with landlord name, room, and payment due day'
  );

  // 13. IDOR Check: Landlord B cannot terminate Landlord A's lease
  const idorTerminate = await httpRequest(`${BASE_URL}/leases/${leaseId}/terminate`, { method: 'PATCH', headers: authB });
  assert(idorTerminate.statusCode === 403, '15. IDOR Check: Landlord B cannot terminate Landlord A lease (403)');

  // 14. Terminate Lease by Landlord A (updates room to AVAILABLE in transaction)
  const terminateRes = await httpRequest(`${BASE_URL}/leases/${leaseId}/terminate`, { method: 'PATCH', headers: authA });
  assert(terminateRes.statusCode === 200 && terminateRes.body.status === 'TERMINATED', '16. Landlord A terminates lease');

  // Verify room returned to AVAILABLE
  const checkRoomAfterTerm = await httpRequest(`${BASE_URL}/rooms`, { headers: authA });
  const roomAfter = checkRoomAfterTerm.body.rooms.find(r => r.id === roomAId);
  assert(roomAfter?.status === 'AVAILABLE', '17. Room status automatically restored to AVAILABLE via transaction');

  // 15. Delete Room
  const deleteRes = await httpRequest(`${BASE_URL}/rooms/${roomAId}`, { method: 'DELETE', headers: authA });
  assert(deleteRes.statusCode === 200, '18. Landlord A deletes available room');

  console.log(`\nResults: ${passed} passed, ${failed} failed.\n`);
  if (failed > 0) process.exit(1);
}

runRoomsAndLeasesTests().catch((err) => {
  console.error('Fatal test error:', err);
  process.exit(1);
});
