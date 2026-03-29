import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/user.dart';
import '../services/firebase_service.dart';

final userDataProvider = StateNotifierProvider<UserData, UserModel?>((ref) {
  return UserData();
});

class UserData extends StateNotifier<UserModel?> {
  UserData() : super(null);

  Future getData() async {
    state = await FirebaseService().getUserData();
    debugPrint('Got User Data');
  }
}

// Provider for users query
final usersQueryProvider = StateProvider<Query<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('users').orderBy('created_at', descending: true);
});

// State for users list with pagination
class UsersListState {
  final List<UserModel> users;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  UsersListState({
    this.users = const [],
    this.lastDocument,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });

  UsersListState copyWith({
    List<UserModel>? users,
    DocumentSnapshot? lastDocument,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return UsersListState(
      users: users ?? this.users,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class UsersListNotifier extends StateNotifier<UsersListState> {
  UsersListNotifier(this.ref) : super(UsersListState()) {
    _loadInitial();
  }

  final Ref ref;
  static const int pageSize = 11; // Load 10 users at a time

  Future<void> _loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final query = ref.read(usersQueryProvider);
      final QuerySnapshot snapshot = await query.limit(pageSize).get();
      
      if (snapshot.docs.isEmpty) {
        state = state.copyWith(
          users: [],
          lastDocument: null,
          hasMore: false,
          isLoading: false,
        );
        return;
      }

      final users = snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        users: users,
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
      final query = ref.read(usersQueryProvider);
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

      final newUsers = snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
      final lastDoc = snapshot.docs.last;

      state = state.copyWith(
        users: [...state.users, ...newUsers],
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
    state = UsersListState();
    await _loadInitial();
  }

  // Update a specific user in the list
  void updateUser(UserModel updatedUser) {
    final updatedUsers = state.users.map((user) {
      if (user.uid == updatedUser.uid) {
        return updatedUser;
      }
      return user;
    }).toList();
    
    state = state.copyWith(users: updatedUsers);
  }

  // Refresh a specific user by fetching from Firestore
  Future<void> refreshUser(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (doc.exists) {
        final updatedUser = UserModel.fromFirestore(doc);
        updateUser(updatedUser);
      }
    } catch (e) {
      debugPrint('Error refreshing user: $e');
    }
  }
}

final usersListNotifierProvider = StateNotifierProvider.autoDispose<UsersListNotifier, UsersListState>((ref) {
  return UsersListNotifier(ref);
});

// Watch for query changes and refresh
final usersQueryWatcherProvider = Provider.autoDispose<void>((ref) {
  // When query changes, refresh the list
  ref.listen<Query<Map<String, dynamic>>>(usersQueryProvider, (previous, next) {
    if (previous != next) {
      ref.read(usersListNotifierProvider.notifier).refresh();
    }
  });
  // Watch the provider to trigger the listener
  ref.watch(usersQueryProvider);
});