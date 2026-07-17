const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

// Send FCM push when a shiftRequest is created or updated
exports.onShiftRequestWrite = functions.firestore
  .document('shiftRequests/{requestId}')
  .onWrite(async (change, context) => {
    const before = change.before.exists ? change.before.data() : null;
    const after = change.after.exists ? change.after.data() : null;

    if (!after) return null;

    // New pending request → notify manager
    if (after.status === 'pending' && (!before || before.status !== 'pending')) {
      const managerDoc = await db.collection('employees').doc(after.managerUid).get();
      const cashierDoc = await db.collection('employees').doc(after.cashierUid).get();

      if (!managerDoc.exists) return null;

      const managerToken = managerDoc.data().fcmToken;
      const cashierName = cashierDoc.exists ? cashierDoc.data().name : 'A cashier';

      if (!managerToken) {
        console.log(`Manager ${after.managerUid} has no FCM token`);
        return null;
      }

      const message = {
        token: managerToken,
        notification: {
          title: '🔔 Shift Approval Needed',
          body: `${cashierName} wants to open a shift. Tap to approve or deny.`,
        },
        data: {
          type: 'shift_request',
          requestId: context.params.requestId,
          cashierUid: after.cashierUid,
        },
        android: {
          priority: 'high',
          notification: { channelId: 'ae_grilling_channel' },
        },
      };

      try {
        await admin.messaging().send(message);
        console.log(`Sent shift request notification to manager ${after.managerUid}`);
      } catch (err) {
        console.error('FCM send failed:', err);
      }
    }

    // Approved/denied → notify cashier
    if ((after.status === 'approved' || after.status === 'denied') &&
        before && before.status === 'pending') {
      const cashierDoc = await db.collection('employees').doc(after.cashierUid).get();
      if (!cashierDoc.exists) return null;

      const cashierToken = cashierDoc.data().fcmToken;
      if (!cashierToken) return null;

      const statusLabel = after.status === 'approved' ? 'approved ✅' : 'denied ❌';
      const message = {
        token: cashierToken,
        notification: {
          title: `Shift Request ${after.status === 'approved' ? 'Approved' : 'Denied'}`,
          body: `Your shift request has been ${statusLabel}.`,
        },
        data: {
          type: 'shift_response',
          status: after.status,
          requestId: context.params.requestId,
        },
        android: {
          priority: 'high',
          notification: { channelId: 'ae_grilling_channel' },
        },
      };

      try {
        await admin.messaging().send(message);
      } catch (err) {
        console.error('FCM send failed:', err);
      }
    }

    return null;
  });

// Flag unconfirmed shifts for review (triggered when shift is created)
exports.onShiftCreated = functions.firestore
  .document('shifts/{shiftId}')
  .onCreate(async (snap, context) => {
    const shift = snap.data();
    if (shift.status !== 'opened_unconfirmed') return null;

    // Notify all managers about the unconfirmed shift
    const managersSnap = await db.collection('employees')
      .where('role', '==', 'manager')
      .where('active', '==', true)
      .get();

    const cashierDoc = await db.collection('employees').doc(shift.cashierUid).get();
    const cashierName = cashierDoc.exists ? cashierDoc.data().name : 'A cashier';

    const tokens = managersSnap.docs
      .map(d => d.data().fcmToken)
      .filter(t => !!t);

    if (tokens.length === 0) return null;

    const messages = tokens.map(token => ({
      token,
      notification: {
        title: '⚠️ Unconfirmed Shift Opened',
        body: `${cashierName} opened a shift without approval. Please review in Cash Sessions.`,
      },
      data: { type: 'unconfirmed_shift', shiftId: context.params.shiftId },
      android: {
        priority: 'high',
        notification: { channelId: 'ae_grilling_channel' },
      },
    }));

    for (const msg of messages) {
      try {
        await admin.messaging().send(msg);
      } catch (err) {
        console.error('FCM send failed:', err);
      }
    }

    return null;
  });
