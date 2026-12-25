/**
 * End-to-End Integration Tests for Maintenance Module
 * Verifies:
 * - RBAC (Renter submits tickets, Landlord updates status)
 * - Derived property security (room_id, lease_id, landlord_id derived strictly from DB)
 * - Requirement for active lease to submit tickets
 * - IDOR prevention across landlord properties and renter tickets
 * - Valid status transitions (OPEN -> IN_PROGRESS -> RESOLVED)
 * - Ticket counts summary (Open, In progress, Resolved)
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

  if (loginRes.statusCode === 200) {
    return loginRes.body.tokens.accessToken;
  }

  throw new Error(`Failed to auth user ${username}: ${JSON.stringify(loginRes.body)}`);
}

async function runTests() {
  console.log('🔧 Starting Maintenance E2E Test Suite...\n');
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
    const landlordAToken = await registerAndLogin(`maint_ll_a_${timestamp}`, 'LANDLORD');
    const landlordBToken = await registerAndLogin(`maint_ll_b_${timestamp}`, 'LANDLORD');
    const renterAToken = await registerAndLogin(`maint_rt_a_${timestamp}`, 'RENTER');
    const renterBToken = await registerAndLogin(`maint_rt_b_${timestamp}`, 'RENTER');

    // TEST 1: Renter without active lease cannot create maintenance ticket
    const noLeaseRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      title: 'Broken window',
      description: 'Latch is broken',
      urgency: 'MEDIUM',
    });
    assert(
      noLeaseRes.statusCode === 400,
      'Renter without active lease rejected from creating ticket (400)',
    );

    // TEST 2: Landlord cannot create maintenance ticket (RBAC)
    const llCreateRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      title: 'Fix hallway light',
    });
    assert(
      llCreateRes.statusCode === 403,
      'RBAC: Landlord rejected from POST /maintenance (403)',
    );

    // Setup: Landlord A creates room and assigns lease to Renter A
    const roomRes = await httpRequest(`${BASE_URL}/rooms`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      room_number: `R-${timestamp.toString().slice(-4)}`,
      building_name: 'North House',
      monthly_rent: 720.00,
      status: 'AVAILABLE',
    });
    const roomId = roomRes.body.id;

    const lookupRes = await httpRequest(`${BASE_URL}/leases/renters-lookup?query=maint_rt_a_${timestamp}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    const renterAId = lookupRes.body[0].id;

    const leaseRes = await httpRequest(`${BASE_URL}/leases`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      room_id: roomId,
      renter_id: renterAId,
      start_date: new Date(Date.now() - 30 * 86400000).toISOString(),
      end_date: new Date(Date.now() + 335 * 86400000).toISOString(),
      monthly_rent: 720.00,
      payment_due_day: 5,
    });
    const leaseId = leaseRes.body.id;

    // TEST 3: Renter A creates maintenance ticket
    const createTicketRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      title: 'Leaking kitchen tap',
      description: 'Water leaking from the base of the kitchen sink tap into cupboard.',
      urgency: 'MEDIUM',
      image_url: '/uploads/tap_issue.png',
      // Attacker tamper attempt: pass spoofed room_id or landlord_id
      room_id: '00000000-0000-0000-0000-000000000000',
      landlord_id: '00000000-0000-0000-0000-000000000000',
    });
    assert(
      createTicketRes.statusCode === 201,
      `Renter A creates maintenance ticket (201) - got ${createTicketRes.statusCode}: ${JSON.stringify(createTicketRes.body)}`,
    );
    const ticket = createTicketRes.body;
    assert(ticket?.status === 'OPEN', 'Ticket status initialized to OPEN');
    assert(ticket?.urgency === 'MEDIUM', 'Ticket urgency stored as MEDIUM');
    assert(ticket?.roomId === roomId, 'Derived Security: roomId derived from active lease (not spoofed)');
    assert(ticket?.leaseId === leaseId, 'Derived Security: leaseId derived from active lease');
    assert(ticket?.ticketCode && ticket?.ticketCode.startsWith('MT-'), `Ticket code generated (${ticket?.ticketCode})`);
    const ticketId = ticket?.id;

    // TEST 4: Landlord A gets maintenance tickets list + summary
    const llTicketsRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    assert(llTicketsRes.statusCode === 200, 'Landlord A retrieves tickets list (200)');
    assert(
      llTicketsRes.body.tickets.some((t) => t.id === ticketId),
      'Landlord A tickets list includes newly created ticket',
    );
    assert(
      llTicketsRes.body.summary.open_count >= 1,
      `Landlord summary open_count includes ticket (${llTicketsRes.body.summary.open_count})`,
    );

    // TEST 5: Renter A gets maintenance tickets list
    const rtTicketsRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterAToken}` },
    });
    assert(rtTicketsRes.statusCode === 200, 'Renter A retrieves tickets list (200)');
    assert(
      rtTicketsRes.body.tickets.some((t) => t.id === ticketId),
      'Renter A tickets list includes submitted ticket',
    );

    // TEST 6: Landlord B does not see Landlord A ticket (IDOR)
    const llBTicketsRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordBToken}` },
    });
    assert(
      !llBTicketsRes.body.tickets.some((t) => t.id === ticketId),
      'IDOR: Landlord B cannot see Landlord A maintenance ticket in list',
    );

    // TEST 7: Single ticket retrieval and IDOR check
    const singleTicketRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterAToken}` },
    });
    assert(singleTicketRes.statusCode === 200, 'Renter A can view ticket details (200)');

    const idorSingleRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterBToken}` },
    });
    assert(idorSingleRes.statusCode === 403, 'IDOR: Renter B rejected from viewing Renter A ticket (403)');

    // TEST 8: Renter cannot update ticket status (RBAC)
    const rtUpdateRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}/status`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      status: 'IN_PROGRESS',
    });
    assert(rtUpdateRes.statusCode === 403, 'RBAC: Renter rejected from PATCH /maintenance/:id/status (403)');

    // TEST 9: Landlord B cannot update Landlord A ticket status (IDOR)
    const idorUpdateRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}/status`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordBToken}` },
    }, {
      status: 'IN_PROGRESS',
    });
    assert(idorUpdateRes.statusCode === 403, 'IDOR: Landlord B cannot update Landlord A ticket status (403)');

    // TEST 10: Landlord A transitions ticket to IN_PROGRESS ("Start work")
    const inProgressRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}/status`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      status: 'IN_PROGRESS',
    });
    assert(inProgressRes.statusCode === 200, 'Landlord A updates ticket status to IN_PROGRESS (200)');
    assert(inProgressRes.body.status === 'IN_PROGRESS', 'Ticket status transitioned to IN_PROGRESS');

    // TEST 11: Landlord A transitions ticket to RESOLVED ("Mark resolved")
    const resolvedRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}/status`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      status: 'RESOLVED',
    });
    assert(resolvedRes.statusCode === 200, 'Landlord A updates ticket status to RESOLVED (200)');
    assert(resolvedRes.body.status === 'RESOLVED', 'Ticket status transitioned to RESOLVED');

    // TEST 12: Verify summary counts reflect RESOLVED
    const finalTicketsRes = await httpRequest(`${BASE_URL}/maintenance`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    assert(
      finalTicketsRes.body.summary.resolved_count >= 1,
      `Summary counts reflect resolved ticket (resolved_count: ${finalTicketsRes.body.summary.resolved_count})`,
    );

    // TEST 13: Invalid status string rejected (400)
    const invalidStatusRes = await httpRequest(`${BASE_URL}/maintenance/${ticketId}/status`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      status: 'CLOSED_FOREVER',
    });
    assert(invalidStatusRes.statusCode === 400, 'Validation: Invalid status string rejected (400)');

  } catch (err) {
    console.error('Unhandled error during testing:', err);
    failed++;
  }

  console.log(`\n========================================`);
  console.log(`Maintenance Tests: ${passed} Passed, ${failed} Failed`);
  console.log(`========================================\n`);

  if (failed > 0) process.exit(1);
}

runTests();
