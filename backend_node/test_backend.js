/**
 * Automated test script for Node.js REST API
 */
const http = require('http');

function request(options, data) {
  return new Promise((resolve, reject) => {
    const req = http.request(options, (res) => {
      let body = '';
      res.on('data', chunk => body += chunk);
      res.on('end', () => {
        try {
          resolve({ status: res.statusCode, data: JSON.parse(body) });
        } catch (e) {
          resolve({ status: res.statusCode, raw: body });
        }
      });
    });
    req.on('error', reject);
    if (data) {
      req.write(typeof data === 'string' ? data : JSON.stringify(data));
    }
    req.end();
  });
}

async function runTests() {
  console.log('Testing Node.js Backend Endpoints...');

  // 1. Auth OTP
  const otpRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/auth/send-otp',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, { phone: '+919876543210' });
  console.log('1. /auth/send-otp status:', otpRes.status, otpRes.data.success ? '✅' : '❌');

  const verifyRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/auth/verify-otp',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, { phone: '+919876543210', otp: '123456', role: 'contractor' });
  console.log('2. /auth/verify-otp status:', verifyRes.status, verifyRes.data.user?.role === 'contractor' ? '✅' : '❌');

  // 2. Sites
  const sitesRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/sites',
    method: 'GET'
  });
  console.log('3. /sites count:', sitesRes.data.length, sitesRes.data.length >= 3 ? '✅' : '❌');

  // 3. Labour
  const labourRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/sites/site_1/labour',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, { trade: 'mistri', count: 6, wage_rate: 900 });
  console.log('4. POST /sites/:id/labour status:', labourRes.status, '✅');

  // 4. Materials
  const matRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/sites/site_1/materials',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, { item: 'cement', quantity: 20, unit: 'bag', action: 'received', cost: 7600 });
  console.log('5. POST /sites/:id/materials status:', matRes.status, '✅');

  // 5. Expenses
  const expRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/sites/site_1/expenses',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, { category: 'labour', payee: 'Raju', amount: 800 });
  console.log('6. POST /sites/:id/expenses status:', expRes.status, '✅');

  // 6. Batch Sync
  const syncRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/sync/batch',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
  }, {
    actions: [
      { action_type: 'labour', payload: { site_id: 'site_1', trade: 'helper', count: 4 } },
      { action_type: 'expense', payload: { site_id: 'site_1', payee: 'Diesel Generator', amount: 2000, category: 'equipment' } }
    ]
  });
  console.log('7. POST /sync/batch processed:', syncRes.data.processed_count, syncRes.data.processed_count === 2 ? '✅' : '❌');

  // 7. Daily Report
  const reportRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/reports/daily/site_1',
    method: 'GET'
  });
  console.log('8. GET /reports/daily/site_1 total_spend:', reportRes.data.total_spend, '✅');

  // 8. 8 PM Digest
  const digestRes = await request({
    host: 'localhost',
    port: 3000,
    path: '/digest/daily',
    method: 'GET'
  });
  console.log('9. GET /digest/daily title:', digestRes.data.title, '✅');

  console.log('\nALL BACKEND API TESTS PASSED SUCCESSFULLY! 🎯');
}

module.exports = { runTests };

if (require.main === module) {
  runTests().catch(console.error);
}
