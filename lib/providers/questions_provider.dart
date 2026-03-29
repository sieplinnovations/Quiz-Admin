import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/question.dart';

// Provider for questions query
final questionsQueryProvider = StateProvider<Query<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('questions').orderBy('created_at', descending: true);
});

// State for questions list with pagination
class QuestionsListState {
  final List<Question> questions;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  QuestionsListState({
    this.questions = const [],
    this.lastDocument,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });

  QuestionsListState copyWith({
    List<Question>? questions,
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return QuestionsListState(
      questions: questions ?? this.questions,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class QuestionsListNotifier extends StateNotifier<QuestionsListState> {
  QuestionsListNotifier(this.ref) : super(QuestionsListState()) {
    _loadInitial();
  }

  final Ref ref;
  static const int pageSize = 11; // Load 11 questions at a time

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(questionsQueryProvider);
      final QuerySnapshot snapshot = await query.limit(pageSize).get();
      
      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          questions: [],
          lastDocument: null,
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final questions = snapshot.docs.map((doc) => Question.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        questions: questions,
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
      final query = ref.read(questionsQueryProvider);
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

      final newQuestions = snapshot.docs.map((doc) => Question.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        questions: [...state.questions, ...newQuestions],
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
    state = QuestionsListState();
    await _loadInitial();
  }
}

final questionsListNotifierProvider = StateNotifierProvider.autoDispose<QuestionsListNotifier, QuestionsListState>((ref) {
  return QuestionsListNotifier(ref);
});

// Watch for query changes and refresh
final questionsQueryWatcherProvider = Provider.autoDispose<void>((ref) {
  // When query changes, refresh the list
  ref.listen<Query<Map<String, dynamic>>>(questionsQueryProvider, (previous, next) {
    if (previous != next) {
      ref.read(questionsListNotifierProvider.notifier).refresh();
    }
  });
  // Watch the provider to trigger the listener
  ref.watch(questionsQueryProvider);
});

// Provider for fetching quiz name by quiz ID
final quizNameProvider = FutureProvider.autoDispose.family<String?, String>((ref, quizId) async {
  final doc = await FirebaseFirestore.instance.collection('quizes').doc(quizId).get();
  if (doc.exists) {
    return doc['name'] as String?;
  }
  return null;
});

