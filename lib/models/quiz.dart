import 'package:cloud_firestore/cloud_firestore.dart';
import 'live_quiz_data.dart';

class Quiz {
  String? name;
  String? id;
  String? thumbnailUrl;
  String? parentId;
  bool? timer;
  int? quizTime;
  int? questionCount;
  String? description;
  bool? featured;
  int? pointsRequired;
  String? questionOrder;
  int? index;
  LiveQuizData? liveQuiz;
  bool? canPlayAgain;
  bool? canSkipQuestion;
  bool? showInstantAnswer;

  Quiz({
    required this.name,
    required this.id,
    required this.thumbnailUrl,
    required this.parentId,
    required this.timer,
    this.quizTime,
    this.questionCount,
    required this.description,
    this.featured,
    required this.pointsRequired,
    this.questionOrder,
    this.index,
    this.liveQuiz,
    this.canPlayAgain,
    this.canSkipQuestion,
    this.showInstantAnswer
  });

  factory Quiz.fromFirestore(DocumentSnapshot snap) {
    Map d = snap.data() as Map<dynamic, dynamic>;
    LiveQuizData? liveQuizData;
    if (d['live_quiz'] != null) {
      liveQuizData = LiveQuizData.fromMap(Map<String, dynamic>.from(d['live_quiz'] as Map));
    } else if (d['is_live'] != null || d['start_at'] != null || d['end_at'] != null) {
      // Support legacy flat structure for backward compatibility
      liveQuizData = LiveQuizData.fromMap({
        'is_live': d['is_live'] ?? true,
        'start_at': d['start_at'],
        'end_at': d['end_at'],
      });
    }
    return Quiz(
        name: d['name'],
        id: d['id'],
        thumbnailUrl: d['image_url'],
        parentId: d['parent_id'],
        timer: d['timer'],
        quizTime: d['quiz_time'],
        questionCount: d['question_count'],
        description: d['description'],
        featured: d['featured'],
        pointsRequired: d['points_required'],
        questionOrder: d['question_order'],
        index: d['index'],
        liveQuiz: liveQuizData,
        canPlayAgain: d['can_play_again'] ?? true,
        canSkipQuestion: d['can_skip_question'] ?? true,
        showInstantAnswer: d['show_instant_answer'] ?? false
    );
  }

  static Map<String, dynamic> getMap(Quiz d) {
    Map<String, dynamic> data = {
      'name': d.name,
      'id': d.id,
      'image_url': d.thumbnailUrl,
      'parent_id': d.parentId,
      'timer': d.timer,
      'quiz_time': d.quizTime,
      'question_count': d.questionCount,
      'description': d.description,
      'featured': d.featured,
      'points_required': d.pointsRequired,
      'question_order': d.questionOrder,
      'index': d.index,
      'can_play_again': d.canPlayAgain ?? true,
      'can_skip_question': d.canSkipQuestion ?? true,
      'show_instant_answer': d.showInstantAnswer ?? false,
    };
    if (d.liveQuiz != null) {
      data['live_quiz'] = d.liveQuiz!.toMap();
    }
    return data;
  }

  // Helper getters for easy access to live quiz data
  bool? get isLive => liveQuiz?.isLive;
  dynamic get startAt => liveQuiz?.startAt;
  dynamic get endAt => liveQuiz?.endAt;
  String? get status => liveQuiz?.status;
}
