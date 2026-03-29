import 'package:cloud_firestore/cloud_firestore.dart';

class Reply {
  String? id;
  String? commentId;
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

  Reply({
    this.id,
    this.commentId,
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
  });

  factory Reply.fromFirestore(DocumentSnapshot snap) {
    Map d = snap.data() as Map<dynamic, dynamic>;
    return Reply(
      id: snap.id,
      commentId: d['comment_id'] ?? snap.reference.parent.parent?.id,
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
    );
  }

  static Map<String, dynamic> getMap(Reply reply) {
    return {
      'comment_id': reply.commentId,
      'user_id': reply.userId,
      'user_name': reply.userName,
      'user_avatar': reply.userAvatar,
      'user_image_url': reply.userImageUrl,
      'text': reply.text,
      'created_at': reply.createdAt ?? FieldValue.serverTimestamp(),
      'likes': reply.likes ?? 0,
      'dislikes': reply.dislikes ?? 0,
      'liked_by': reply.likedBy ?? [],
      'disliked_by': reply.dislikedBy ?? [],
    };
  }

  bool isLikedBy(String userId) {
    return likedBy?.contains(userId) ?? false;
  }

  bool isDislikedBy(String userId) {
    return dislikedBy?.contains(userId) ?? false;
  }
}

