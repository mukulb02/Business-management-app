const { onSchedule } = require('firebase-functions/v2/scheduler');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();

// ---- Business config -------------------------------------------------
// Change this when reusing the template for a different business — it's
// the only business-specific string in this file.
const BUSINESS_NAME = 'Himachal Photo House';
// ------------------------------------------------------------------------

/** Collects FCM tokens for every admin user. */
async function getAdminTokens() {
  const snap = await db.collection('users').where('isAdmin', '==', true).get();
  const tokens = [];
  snap.forEach((doc) => {
    const t = doc.data().fcmTokens || [];
    tokens.push(...t);
  });
  return tokens;
}

async function getUserTokens(uid) {
  const doc = await db.collection('users').doc(uid).get();
  if (!doc.exists) return [];
  return doc.data().fcmTokens || [];
}

async function sendToTokens(tokens, notification) {
  if (!tokens.length) return;
  await messaging.sendEachForMulticast({
    tokens,
    notification,
  });
}

/**
 * Runs every hour. Sends the admin a reminder for:
 *   1. Any raw-material inventory item at/below its low-stock threshold.
 *   2. Any order whose admin-set dispatch deadline is within the next 24
 *      hours and which hasn't shipped yet.
 */
exports.hourlyReminders = onSchedule('every 60 minutes', async () => {
  const adminTokens = await getAdminTokens();
  if (!adminTokens.length) return;

  // --- Low stock check ---
  const inventorySnap = await db.collection('inventory').get();
  const lowStockNames = [];
  inventorySnap.forEach((doc) => {
    const data = doc.data();
    if ((data.quantityAvailable ?? 0) <= (data.lowStockThreshold ?? 0)) {
      lowStockNames.push(data.name);
    }
  });
  if (lowStockNames.length > 0) {
    await sendToTokens(adminTokens, {
      title: '⚠️ Low stock alert',
      body: `Running low on: ${lowStockNames.slice(0, 5).join(', ')}${lowStockNames.length > 5 ? '…' : ''}`,
    });
  }

  // --- Dispatch deadline check ---
  const cutoff = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString();
  const ordersSnap = await db.collection('orders').get();

  const dueSoon = [];
  ordersSnap.forEach((doc) => {
    const data = doc.data();
    const notShipped = !['dispatched', 'outForDelivery', 'delivered', 'cancelled'].includes(data.status);
    if (notShipped && data.dispatchDeadline && data.dispatchDeadline <= cutoff) {
      dueSoon.push(doc.id.substring(0, 6).toUpperCase());
    }
  });
  if (dueSoon.length > 0) {
    await sendToTokens(adminTokens, {
      title: '📦 Orders due to ship soon',
      body: `${dueSoon.length} order(s) must be dispatched within 24h: #${dueSoon.slice(0, 5).join(', #')}`,
    });
  }
});

/** Notify all admins immediately when a new order comes in. */
exports.onNewOrder = onDocumentCreated('orders/{orderId}', async (event) => {
  const order = event.data.data();
  const adminTokens = await getAdminTokens();
  await sendToTokens(adminTokens, {
    title: '🛒 New order received',
    body: `${order.userName} placed an order for ₹${order.totalAmount}`,
  });
});

/** Notify the customer whenever their order status or tracking ID changes. */
exports.onOrderUpdated = onDocumentUpdated('orders/{orderId}', async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();

  if (before.status === after.status && before.indiaPostTrackingId === after.indiaPostTrackingId) {
    return; // nothing customer-relevant changed
  }

  const tokens = await getUserTokens(after.userId);
  if (!tokens.length) return;

  let body = `Your order status is now: ${after.status}`;
  if (after.indiaPostTrackingId && before.indiaPostTrackingId !== after.indiaPostTrackingId) {
    body = `Your order has been dispatched! Tracking ID: ${after.indiaPostTrackingId}`;
  }

  await sendToTokens(tokens, {
    title: `Order update — ${BUSINESS_NAME}`,
    body,
  });
});
