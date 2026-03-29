import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  String? id;
  String? quizId;
  String? categoryId;
  String? userId;
  String? userName;
  String? userAvatar;
  String? userImageUrl;
  String? text;
  Timestamp? createdAt;
  int? likes;
  int? dislikes;
  List<String>? likedBy;
  List<String>? dislikedBy;
  int? replyCount;

  Comment({
    this.id,
    this.quizId,
    this.categoryId,
    this.userId,
    this.userName,
    this.userAvatar,
    this.userImageUrl,
    this.text,
    this.createdAt,
    this.likes,
    this.dislikes,
    this.likedBy,
    this.dislikedBy,
    this.replyCount,
  });

  factory Comment.fromFirestore(DocumentSnapshot snap) {
    Map d = snap.data() as Map<dynamic, dynamic>;
    return Comment(
      id: snap.id,
      quizId: d['quiz_id'],
      categoryId: d['category_id'],
      userId: d['user_id'],
      userName: d['user_name'],
      userAvatar: d['user_avatar'],
      userImageUrl: d['user_image_url'],
      text: d['text'],
      createdAt: d['created_at'],
      likes: d['likes'] ?? 0,
      dislikes: d['dislikes'] ?? 0,
      likedBy: d['liked_by'] != null ? List<String>.from(d['liked_by']) : [],
      dislikedBy: d['disliked_by'] != null ? List<String>.from(d['disliked_by']) : [],
      replyCount: d['reply_count'] ?? 0,
    );
  }

  static Map<String, dynamic> getMap(Comment comment) {
    return {
      'quiz_id': comment.quizId,
      'category_id': comment.categoryId,
      'user_id': comment.userId,
      'user_name': comment.userName,
      'user_avatar': comment.userAvatar,
      'user_image_url': comment.userImageUrl,
      'text': comment.text,
      'created_at': comment.createdAt ?? FieldValue.serverTimestamp(),
      'likes': comment.likes ?? 0,
      'dislikes': comment.dislikes ?? 0,
      'liked_by': comment.likedBy ?? [],
      'disliked_by': comment.dislikedBy ?? [],
      'reply_count': comment.replyCount ?? 0,
    };
  }

  bool isLikedBy(String userId) {
    return likedBy?.contains(userId) ?? false;
  }

  bool isDislikedBy(String userId) {
    return dislikedBy?.contains(userId) ?? false;
  }
}

