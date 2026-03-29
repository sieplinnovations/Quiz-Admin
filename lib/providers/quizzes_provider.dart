import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/quiz.dart';

// Provider for quizzes query
final quizzesQueryProvider = StateProvider<Query<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('quizes');
});

// State for quizzes list with pagination
class QuizzesListState {
  final List<Quiz> quizzes;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  QuizzesListState({
    this.quizzes = const [],
    this.lastDocument,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });

  QuizzesListState copyWith({
    List<Quiz>? quizzes,
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return QuizzesListState(
      quizzes: quizzes ?? this.quizzes,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class QuizzesListNotifier extends StateNotifier<QuizzesListState> {
  QuizzesListNotifier(this.ref) : super(QuizzesListState()) {
    _loadInitial();
  }

  final Ref ref;
  static const int pageSize = 11; // Load 11 quizzes at a time

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(quizzesQueryProvider);
      final QuerySnapshot snapshot = await query.limit(pageSize).get();
      
      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          quizzes: [],
          lastDocument: null,
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final quizzes = snapshot.docs.map((doc) => Quiz.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        quizzes: quizzes,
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
      final query = ref.read(quizzesQueryProvider);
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

      final newQuizzes = snapshot.docs.map((doc) => Quiz.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        quizzes: [...state.quizzes, ...newQuizzes],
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
    state = QuizzesListState();
    await _loadInitial();
  }
}

final quizzesListNotifierProvider = StateNotifierProvider.autoDispose<QuizzesListNotifier, QuizzesListState>((ref) {
  return QuizzesListNotifier(ref);
});

// Watch for query changes and refresh
final quizzesQueryWatcherProvider = Provider.autoDispose<void>((ref) {
  // When query changes, refresh the list
  ref.listen<Query<Map<String, dynamic>>>(quizzesQueryProvider, (previous, next) {
    if (previous != next) {
      ref.read(quizzesListNotifierProvider.notifier).refresh();
    }
  });
  // Watch the provider to trigger the listener
  ref.watch(quizzesQueryProvider);
});

