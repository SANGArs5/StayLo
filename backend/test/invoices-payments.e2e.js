/**
 * End-to-End Integration Tests for Invoices and Payments Modules
 * Verifies:
 * - RBAC (Landlord vs Renter role enforcement)
 * - Strict Financial Integrity (server recalculation of total_amount, client cannot tamper)
 * - IDOR prevention across landlord properties, renter invoices, and payment slips
 * - Atomic verification and approval/rejection of payment slips
 * - Financial summary metrics (Collected vs Outstanding)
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
  console.log('🚀 Starting Invoices & Payments E2E Test Suite...\n');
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
    const landlordAToken = await registerAndLogin(`inv_ll_a_${timestamp}`, 'LANDLORD');
    const landlordBToken = await registerAndLogin(`inv_ll_b_${timestamp}`, 'LANDLORD');
    const renterAToken = await registerAndLogin(`inv_rt_a_${timestamp}`, 'RENTER');
    const renterBToken = await registerAndLogin(`inv_rt_b_${timestamp}`, 'RENTER');

    // 1. Landlord A creates room
    const roomRes = await httpRequest(`${BASE_URL}/rooms`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      room_number: `R-${timestamp.toString().slice(-4)}`,
      building_name: 'North House',
      monthly_rent: 720.00,
      status: 'AVAILABLE',
    });
    assert(roomRes.statusCode === 201, 'Landlord A creates a room');
    const roomId = roomRes.body.id;

    // Landlord A searches for renter A
    const lookupRes = await httpRequest(`${BASE_URL}/leases/renters-lookup?query=inv_rt_a_${timestamp}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    const renterAId = lookupRes.body[0].id;

    // Landlord A creates active lease with Renter A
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
    assert(leaseRes.statusCode === 201, 'Landlord A creates lease for Renter A');
    const leaseId = leaseRes.body.id;

    // TEST 1: Renter cannot create invoice (RBAC)
    const rbacInvRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      lease_id: leaseId,
      billing_month: 10,
      billing_year: 2025,
      issue_date: new Date().toISOString(),
      due_date: new Date(Date.now() + 5 * 86400000).toISOString(),
      room_rent: 720,
    });
    assert(rbacInvRes.statusCode === 403, 'RBAC: Renter rejected from creating invoice (403)');

    // TEST 2: Landlord B cannot create invoice for Landlord A lease (IDOR)
    const idorLeaseInvRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordBToken}` },
    }, {
      lease_id: leaseId,
      billing_month: 10,
      billing_year: 2025,
      issue_date: new Date().toISOString(),
      due_date: new Date(Date.now() + 5 * 86400000).toISOString(),
      room_rent: 720,
    });
    assert(idorLeaseInvRes.statusCode === 403, 'IDOR: Landlord B cannot issue invoice for Landlord A lease (403)');

    // TEST 3: Landlord A creates invoice with server recalculation of total_amount
    const createInvRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      lease_id: leaseId,
      billing_month: 10,
      billing_year: 2025,
      issue_date: new Date().toISOString(),
      due_date: new Date(Date.now() + 5 * 86400000).toISOString(),
      room_rent: 720,
      water_fee: 12,
      electricity_fee: 20,
      garbage_fee: 5,
      motor_parking_fee: 3,
      bike_parking_fee: 0,
      car_parking_fee: 0,
      other_charges: 0,
      total_amount: 999999.00, // Attacker tamper attempt! Must be ignored and recalculated!
      aba_account_name: 'ALEX MORGAN',
      aba_account_number: '001 234 567',
    });
    assert(createInvRes.statusCode === 201, `Landlord A creates valid invoice (201) - got ${createInvRes.statusCode}: ${JSON.stringify(createInvRes.body)}`);
    const invoice = createInvRes.body;
    assert(invoice?.status === 'PENDING', 'Invoice starts with status PENDING');
    assert(
      Number(invoice?.totalAmount) === 760.00,
      `Financial Integrity: totalAmount recalculated server-side to 760.00 (got ${invoice?.totalAmount})`,
    );
    const invoiceId = invoice?.id;

    // TEST 4: Negative fees rejected
    const negFeeRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      lease_id: leaseId,
      billing_month: 10,
      billing_year: 2025,
      issue_date: new Date().toISOString(),
      due_date: new Date(Date.now() + 5 * 86400000).toISOString(),
      room_rent: -100,
    });
    assert(negFeeRes.statusCode === 400, 'Financial Integrity: Negative rent rejected (400)');

    // TEST 5: Landlord A lists invoices + summary
    const llInvoicesRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    assert(llInvoicesRes.statusCode === 200, 'Landlord A retrieves invoices (200)');
    assert(
      llInvoicesRes.body.invoices.some((inv) => inv.id === invoiceId),
      'Landlord A invoices list contains newly created invoice',
    );
    assert(
      llInvoicesRes.body.summary.outstanding_total >= 760.00,
      `Landlord summary outstanding_total includes 760.00 (${llInvoicesRes.body.summary.outstanding_total})`,
    );

    // TEST 6: Renter A lists invoices + summary
    const rtInvoicesRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterAToken}` },
    });
    assert(rtInvoicesRes.statusCode === 200, 'Renter A retrieves invoices (200)');
    assert(
      rtInvoicesRes.body.invoices.some((inv) => inv.id === invoiceId),
      'Renter A invoices list contains newly created invoice',
    );
    assert(
      rtInvoicesRes.body.summary.outstanding_total >= 760.00,
      `Renter summary outstanding_total matches 760.00 (${rtInvoicesRes.body.summary.outstanding_total})`,
    );

    // TEST 7: Landlord B does NOT see Landlord A's invoice
    const llBInvoicesRes = await httpRequest(`${BASE_URL}/invoices`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordBToken}` },
    });
    assert(
      !llBInvoicesRes.body.invoices.some((inv) => inv.id === invoiceId),
      'IDOR: Landlord B cannot see Landlord A invoice in list',
    );

    // TEST 8: Single invoice retrieval & IDOR check
    const singleInvRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterAToken}` },
    });
    assert(singleInvRes.statusCode === 200, 'Renter A can view single invoice details (200)');

    const idorSingleRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${renterBToken}` },
    });
    assert(idorSingleRes.statusCode === 403, 'IDOR: Renter B rejected from viewing Renter A invoice (403)');

    // TEST 9: Payment slip upload RBAC & IDOR
    const llUploadSlipRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/payment-slips`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      receipt_image_url: '/uploads/fake_receipt.png',
    });
    assert(llUploadSlipRes.statusCode === 403, 'RBAC: Landlord rejected from uploading payment slips (403)');

    const idorUploadSlipRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/payment-slips`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterBToken}` },
    }, {
      receipt_image_url: '/uploads/fake_receipt.png',
    });
    assert(idorUploadSlipRes.statusCode === 403, 'IDOR: Renter B rejected from uploading slip for Renter A invoice (403)');

    // TEST 10: Renter A successfully uploads payment slip
    const uploadSlipRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/payment-slips`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      receipt_image_url: '/uploads/receipt_inv_1048_test.png',
    });
    assert(uploadSlipRes.statusCode === 201, 'Renter A uploads payment slip (201)');
    assert(
      uploadSlipRes.body.paymentSlip.status === 'PENDING_REVIEW',
      'Uploaded payment slip is marked PENDING_REVIEW',
    );
    const slipId = uploadSlipRes.body.paymentSlip.id;

    // TEST 11: Landlord checks payments slips list
    const slipsListRes = await httpRequest(`${BASE_URL}/payments/slips`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    assert(slipsListRes.statusCode === 200, 'Landlord A retrieves payment slips list (200)');
    assert(
      slipsListRes.body.some((s) => s.id === slipId),
      'Payment slips list includes submitted slip',
    );

    // TEST 12: Landlord B cannot verify payment for Landlord A invoice (IDOR)
    const idorVerifyRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/verify-payment`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordBToken}` },
    }, {
      status: 'PAID',
    });
    assert(idorVerifyRes.statusCode === 403, 'IDOR: Landlord B cannot verify Landlord A invoice payment (403)');

    // TEST 13: Landlord A approves payment atomically
    const verifyRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/verify-payment`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    }, {
      status: 'PAID',
    });
    assert(verifyRes.statusCode === 200, 'Landlord A verifies and marks invoice PAID (200)');
    assert(verifyRes.body.status === 'PAID', 'Invoice status updated to PAID');
    assert(
      verifyRes.body.paymentSlips[0].status === 'APPROVED',
      'Associated payment slip atomically marked APPROVED',
    );

    // TEST 14: Renter cannot upload new slip for already PAID invoice
    const duplicateSlipRes = await httpRequest(`${BASE_URL}/invoices/${invoiceId}/payment-slips`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${renterAToken}` },
    }, {
      receipt_image_url: '/uploads/another_receipt.png',
    });
    assert(duplicateSlipRes.statusCode === 400, 'Renter cannot submit payment slip for already paid invoice (400)');

    // TEST 15: Landlord summary metrics after payment
    const finalSummaryRes = await httpRequest(`${BASE_URL}/payments/summary`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${landlordAToken}` },
    });
    assert(finalSummaryRes.statusCode === 200, 'Landlord retrieves payments summary (200)');
    assert(
      finalSummaryRes.body.collected_total >= 760.00,
      `Collected total reflects verified 760.00 payment (${finalSummaryRes.body.collected_total})`,
    );

  } catch (err) {
    console.error('Unhandled error during testing:', err);
    failed++;
  }

  console.log(`\n========================================`);
  console.log(`Invoices & Payments Tests: ${passed} Passed, ${failed} Failed`);
  console.log(`========================================\n`);

  if (failed > 0) process.exit(1);
}

runTests();
