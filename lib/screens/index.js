const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

/**
 * Scheduled function that runs every 5 minutes to:
 * 1. Find prayers that expired more than 2 hours after their start (using expireAt).
 * 2. Increment the prayerCount for all participants.
 * 3. Delete the expired prayer event.
 */
exports.processExpiredPrayers = functions.pubsub
  .schedule('every 5 minutes')
  .onRun(async (context) => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();

    // Find all events where the calculated expireAt time has passed
    const expiredSnapshot = await db.collection('events')
      .where('expireAt', '<=', now)
      .get();

    if (expiredSnapshot.empty) return null;

    const batch = db.batch();

    expiredSnapshot.docs.forEach(eventDoc => {
      const eventData = eventDoc.data();
      const participants = eventData.participantIds || [];

      // Increment prayerCount for every participant
      participants.forEach(userId => {
        const userRef = db.collection('users').doc(userId);
        batch.update(userRef, {
          prayerCount: admin.firestore.FieldValue.increment(1)
        });
      });

      // Delete the event
      batch.delete(eventDoc.ref);
    });

    await batch.commit();
    console.log(`Processed ${expiredSnapshot.size} expired prayers.`);
    return null;
  });