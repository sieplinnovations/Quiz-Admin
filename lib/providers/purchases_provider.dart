import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/purchases.dart';

// Provider for purchases query
final purchasesQueryProvider = StateProvider<Query<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('purchases').orderBy('purchase_at', descending: true);
});

// State for purchases list with pagination
class PurchasesListState {
  final List<PurchaseModel> purchases;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  PurchasesListState({
    this.purchases = const [],
    this.lastDocument,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });

  PurchasesListState copyWith({
    List<PurchaseModel>? purchases,
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return PurchasesListState(
      purchases: purchases ?? this.purchases,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class PurchasesListNotifier extends StateNotifier<PurchasesListState> {
  PurchasesListNotifier(this.ref) : super(PurchasesListState()) {
    _loadInitial();
  }

  final Ref ref;
  static const int pageSize = 11; // Load 11 purchases at a time

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(purchasesQueryProvider);
      final QuerySnapshot snapshot = await query.limit(pageSize).get();
      
      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          purchases: [],
          lastDocument: null,
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final purchases = snapshot.docs.map((doc) => PurchaseModel.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        purchases: purchases,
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
      final query = ref.read(purchasesQueryProvider);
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

      final newPurchases = snapshot.docs.map((doc) => PurchaseModel.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        purchases: [...state.purchases, ...newPurchases],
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
    state = PurchasesListState();
    await _loadInitial();
  }
}

final purchasesListNotifierProvider = StateNotifierProvider.autoDispose<PurchasesListNotifier, PurchasesListState>((ref) {
  return PurchasesListNotifier(ref);
});

// Watch for query changes and refresh
final purchasesQueryWatcherProvider = Provider.autoDispose<void>((ref) {
  // When query changes, refresh the list
  ref.listen<Query<Map<String, dynamic>>>(purchasesQueryProvider, (previous, next) {
    if (previous != next) {
      ref.read(purchasesListNotifierProvider.notifier).refresh();
    }
  });
  // Watch the provider to trigger the listener
  ref.watch(purchasesQueryProvider);
});

