import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'models/prayer_models.dart';

// Initialize Firestore
final FirebaseFirestore _firestore = FirebaseFirestore.instance;

class Database {
  // --- User Operations ---

  static Future<User?> getUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint("Error getting user $userId: $e");
      return null;
    }
  }

  static Future<void> insertUser(User user) async {
    try {
      await _firestore.collection('users').doc(user.id).set(user.toFirestore());
    } catch (e) {
      debugPrint("Error inserting user ${user.id}: $e");
    }
  }

  static Future<void> updateUser(User user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toFirestore());
    } catch (e) {
      debugPrint("Error updating user ${user.id}: $e");
    }
  }

  // --- Prayer Event Operations ---

  static Future<PrayerEvent?> getEvent(String eventId) async {
    try {
      final doc = await _firestore.collection('events').doc(eventId).get();
      if (doc.exists) {
        return PrayerEvent.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint("Error getting event $eventId: $e");
      return null;
    }
  }

  static Future<List<PrayerEvent>> getAllEvents() async {
    try {
      final querySnapshot = await _firestore.collection('events').get();
      return querySnapshot.docs.map((doc) => PrayerEvent.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint("Error getting all events: $e");
      return [];
    }
  }

  static Future<void> insertEvent(PrayerEvent event) async {
    try {
      // Calculate expireAt: 2 hours after the event's scheduled dateTime
      event.expireAt = event.dateTime.add(const Duration(hours: 2));
      await _firestore.collection('events').doc(event.id).set(event.toFirestore());
    } catch (e) {
      debugPrint("Error inserting event ${event.id}: $e");
    }
  }

  static Future<void> updateEvent(PrayerEvent event) async {
    try {
      // If dateTime is updated, expireAt should also be recalculated.
      event.expireAt = event.dateTime.add(const Duration(hours: 2));
      await _firestore.collection('events').doc(event.id).update(event.toFirestore());
    } catch (e) {
      debugPrint("Error updating event ${event.id}: $e");
    }
  }

  static Future<void> deleteEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).delete();
    } catch (e) {
      debugPrint("Error deleting event $eventId: $e");
    }
  }

  // --- Expired prayer processing (every 15 minutes in-app) ---

  /// Finds all expired events (expireAt <= now), increments `prayerCount`
  /// for every participant in that event, then deletes the event.
  ///
  /// Returns number of events processed.
  static Future<int> processExpiredPrayers() async {
    try {
      final now = Timestamp.now();

      final expiredSnapshot = await _firestore
          .collection('events')
          .where('expireAt', isLessThanOrEqualTo: now)
          .get();

      if (expiredSnapshot.docs.isEmpty) return 0;

      final batch = _firestore.batch();

      for (final eventDoc in expiredSnapshot.docs) {
        final data = eventDoc.data();
        final participants = (data['participantIds'] ?? []) as List<dynamic>;

        for (final userIdRaw in participants) {
          final userId = userIdRaw.toString();
          final userRef = _firestore.collection('users').doc(userId);

          batch.update(userRef, {
            'prayerCount': FieldValue.increment(1),
          });
        }

        batch.delete(eventDoc.reference);
      }

      await batch.commit();
      return expiredSnapshot.docs.length;
    } catch (e) {
      debugPrint("Error processing expired prayers: $e");
      return 0;
    }
  }
}
