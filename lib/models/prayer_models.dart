import 'package:cloud_firestore/cloud_firestore.dart';

// Global variable for the current logged-in user.
// This should be initialized upon successful login.
// For development/testing, you might set a default.
User currentUser = User(id: 'guest_user', name: 'Guest', prayerCount: 0, experience: false);

class User {
  final String id;
  String name;
  int prayerCount;
  bool experience;
  // Note: Password should NOT be stored in the User model for Firestore.
  // It's only used for authentication.

  User({
    required this.id,
    required this.name,
    this.prayerCount = 0,
    this.experience = false,
  });

  factory User.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return User(
      id: doc.id,
      name: data['name'] as String,
      prayerCount: data['prayerCount'] as int? ?? 0,
      experience: data['experience'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'prayerCount': prayerCount,
      'experience': experience,
      // Do not include 'id' here as it's the document ID in Firestore
    };
  }
}

class PrayerEvent {
  final String id;
  String title;
  DateTime dateTime;
  final String creatorId;
  final String hostName;
  List<String> participantIds;
  int highlightCount;
  int expHighlightCount;
  DateTime? expireAt; // New field for TTL

  PrayerEvent({
    required this.id,
    required this.title,
    required this.dateTime,
    required this.creatorId,
    required this.hostName,
    this.participantIds = const [],
    this.highlightCount = 0,
    this.expHighlightCount = 0,
    this.expireAt, // Initialize expireAt
  });

  factory PrayerEvent.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PrayerEvent(
      id: doc.id,
      title: data['title'] as String,
      dateTime: (data['dateTime'] as Timestamp).toDate(),
      creatorId: data['creatorId'] as String,
      hostName: data['hostName'] as String,
      participantIds: List<String>.from(data['participantIds'] ?? []),
      highlightCount: data['highlightCount'] as int? ?? 0,
      expHighlightCount: data['expHighlightCount'] as int? ?? 0,
      expireAt: (data['expireAt'] as Timestamp?)?.toDate(), // Read expireAt
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'dateTime': Timestamp.fromDate(dateTime),
      'creatorId': creatorId,
      'hostName': hostName,
      'participantIds': participantIds,
      'highlightCount': highlightCount,
      'expHighlightCount': expHighlightCount,
      'expireAt': expireAt != null ? Timestamp.fromDate(expireAt!) : null, // Write expireAt
    };
  }
}