import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'comment.dart';

// Provider for discussions query
final discussionsQueryProvider = StateProvider<Query<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('quiz_comments').orderBy('created_at', descending: true);
});

// State for discussions list with pagination
class DiscussionsListState {
  final List<Comment> comments;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  DiscussionsListState({
    this.comments = const [],
    this.lastDocument,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });

  DiscussionsListState copyWith({
    List<Comment>? comments,
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return DiscussionsListState(
      comments: comments ?? this.comments,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class DiscussionsListNotifier extends StateNotifier<DiscussionsListState> {
  DiscussionsListNotifier(this.ref) : super(DiscussionsListState()) {
    _loadInitial();
  }

  final Ref ref;
  static const int pageSize = 10; // Load 10 comments at a time

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(discussionsQueryProvider);
      final QuerySnapshot snapshot = await query.limit(pageSize).get();
      
      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          comments: [],
          lastDocument: null,
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final comments = snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        comments: comments,
        lastDocument: lastDoc,
        hasMore: snapshot.docs.length == pageSize,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.lastDocument == null) {
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(discussionsQueryProvider);
      final QuerySnapshot snapshot = await query
          .startAfterDocument(state.lastDocument!)
          .limit(pageSize)
          .get();

      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final newComments = snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        comments: [...state.comments, ...newComments],
        lastDocument: lastDoc,
        hasMore: snapshot.docs.length == pageSize,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = DiscussionsListState();
    await _loadInitial();
  }
}

final discussionsListNotifierProvider = StateNotifierProvider.autoDispose<DiscussionsListNotifier, DiscussionsListState>((ref) {
  return DiscussionsListNotifier(ref);
});

// Watch for query changes and refresh
final discussionsQueryWatcherProvider = Provider.autoDispose<void>((ref) {
  // When query changes, refresh the list
  ref.listen<Query<Map<String, dynamic>>>(discussionsQueryProvider, (previous, next) {
    if (previous != next) {
      ref.read(discussionsListNotifierProvider.notifier).refresh();
    }
  });
  // Watch the provider to trigger the listener
  ref.watch(discussionsQueryProvider);
});

