import 'package:cloud_firestore/cloud_firestore.dart';

class LiveQuizData {
  bool isLive;
  // ignore: prefer_typing_uninitialized_variables
  var startAt;
  // ignore: prefer_typing_uninitialized_variables
  var endAt;

  LiveQuizData({
    required this.isLive,
    this.startAt,
    this.endAt,
  });

  factory LiveQuizData.fromMap(Map<String, dynamic> map) {
    return LiveQuizData(
      isLive: map['is_live'] ?? true,
      startAt: map['start_at'],
      endAt: map['end_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'is_live': isLive,
      'start_at': startAt,
      'end_at': endAt,
      // Status is calculated dynamically, not stored
    };
  }

  // Calculate status based on current time and start/end times
  String get status {
    final now = DateTime.now();
    final start = startAtDateTime;
    final end = endAtDateTime;

    if (start == null || end == null) {
      return 'scheduled';
    }

    if (now.isBefore(start)) {
      return 'scheduled';
    } else if (now.isBefore(end)) {
      return 'live';
    } else {
      return 'ended';
    }
  }

  // Helper getters for easy access
  DateTime? get startAtDateTime {
    if (startAt == null) return null;
    if (startAt is DateTime) return startAt as DateTime;
    if (startAt is Timestamp) return (startAt as Timestamp).toDate();
    return null;
  }

  DateTime? get endAtDateTime {
    if (endAt == null) return null;
    if (endAt is DateTime) return endAt as DateTime;
    if (endAt is Timestamp) return (endAt as Timestamp).toDate();
    return null;
  }
}

