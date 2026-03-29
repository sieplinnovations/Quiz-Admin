import 'package:cloud_firestore/cloud_firestore.dart';

class PointHistory {
  String? id;
  String? title;
  int? points;
  DateTime? timestamp;
  String? quizName;
  int? currentPoints;

  PointHistory({
    this.id,
    this.title,
    this.points,
    this.timestamp,
    this.quizName,
    this.currentPoints,
  });

  factory PointHistory.fromFirestore(DocumentSnapshot snap) {
    Map d = snap.data() as Map<dynamic, dynamic>;
    return PointHistory(
      id: snap.id,
      title: d['title'],
      points: d['points'],
      timestamp: d['timestamp'] != null
          ? (d['timestamp'] is Timestamp
              ? (d['timestamp'] as Timestamp).toDate()
              : d['timestamp'] as DateTime)
          : null,
      quizName: d['quiz_name'],
      currentPoints: d['current_points'],
    );
  }

  static Map<String, dynamic> toMap(PointHistory pointHistory) {
    final Map<String, dynamic> data = {
      'title': pointHistory.title,
      'points': pointHistory.points,
      'timestamp': pointHistory.timestamp ?? FieldValue.serverTimestamp(),
    };
    
    if (pointHistory.quizName != null) {
      data['quiz_name'] = pointHistory.quizName;
    }
    
    if (pointHistory.currentPoints != null) {
      data['current_points'] = pointHistory.currentPoints;
    }
    
    return data;
  }
}

