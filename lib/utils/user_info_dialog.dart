import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/question.dart';
import '../models/point_history.dart';
import '../services/firebase_service.dart';
import 'user_image.dart';

Widget userInfoDialog(BuildContext context, UserModel user, bool hasAccess) {
  return _UserInfoDialogWidget(user: user, hasAccess: hasAccess);
}

class _UserInfoDialogWidget extends StatefulWidget {
  final UserModel user;
  final bool hasAccess;

  const _UserInfoDialogWidget({
    required this.user,
    required this.hasAccess,
  });

  @override
  State<_UserInfoDialogWidget> createState() => _UserInfoDialogWidgetState();
}

class _UserInfoDialogWidgetState extends State<_UserInfoDialogWidget> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String regDate = DateFormat('MM/dd/yy hh:mm a').format(widget.user.createdAt!.toDate());
    final List completedQuizzes = widget.user.completedQuizzes ?? [];

    return AlertDialog(
      contentPadding: const EdgeInsets.all(0),
      content: SizedBox(
        width: 1000,
        // height: 600,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 50),
                  width: double.infinity,
                  color: Theme.of(context).primaryColor,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GetUserAvatar(imageUrl: widget.user.imageurl, assetString: widget.user.avatarString, cirlceSize: 60),
                      const SizedBox(height: 12),
                      Text(
                        widget.user.name.toString(),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.hasAccess ? widget.user.email.toString() : '******@mail.com',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Account Created: $regDate',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Points: ${widget.user.points}', style: const TextStyle(fontSize: 12))),
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Strength: ${widget.user.strength!.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12))),
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Quiz Played: ${widget.user.totalQuizPlayed}', style: const TextStyle(fontSize: 12))),
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Question Answered: ${widget.user.totalQuestionAnswered}', style: const TextStyle(fontSize: 12))),
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Correct Answer: ${widget.user.totalCorrectAns}', style: const TextStyle(fontSize: 12))),
                          Chip(
                              backgroundColor: Colors.white,
                              labelPadding: const EdgeInsets.only(left: 10, right: 10, top: 2, bottom: 2),
                              label: Text('Incorrect Answer: ${widget.user.totalIncorrectAns}', style: const TextStyle(fontSize: 12)))
                        ],
                      )
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      child: const CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: 20,
                        child: Icon(
                          Icons.close,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
            TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(text: 'Completed Quizzes'),
                Tab(text: 'Points History'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Completed Quizzes Tab
                  completedQuizzes.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(30.0),
                            child: Text('No completed quizzes found!'),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(30),
                          itemCount: completedQuizzes.length,
                          itemBuilder: (BuildContext context, int index) {
                            final String quizId = completedQuizzes[index].toString();
                            return _QuizResultItem(
                              userId: widget.user.uid!,
                              quizId: quizId,
                              hasAccess: widget.hasAccess,
                            );
                          },
                        ),
                  // Points History Tab
                  _PointsHistoryWidget(userId: widget.user.uid!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizResultItem extends StatefulWidget {
  final String userId;
  final String quizId;
  final bool hasAccess;

  const _QuizResultItem({
    required this.userId,
    required this.quizId,
    required this.hasAccess,
  });

  @override
  State<_QuizResultItem> createState() => _QuizResultItemState();
}

class _QuizResultItemState extends State<_QuizResultItem> {
  final FirebaseService _firebaseService = FirebaseService();
  Map<String, dynamic>? _quizResults;
  Map<String, Question> _questions = {};
  String? _quizName;
  bool _isLoadingQuizName = true;
  bool _isLoadingResults = false;
  bool _hasLoadedResults = false;

  @override
  void initState() {
    super.initState();
    _loadQuizName();
  }

  Future<void> _loadQuizName() async {
    try {
      final quizName = await _firebaseService.getQuizName(widget.quizId);
      if (mounted) {
        setState(() {
          _quizName = quizName;
          _isLoadingQuizName = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingQuizName = false;
        });
      }
    }
  }

  Future<void> _loadQuizResults() async {
    if (_hasLoadedResults) return; // Already loaded

    setState(() {
      _isLoadingResults = true;
    });

    try {
      // Get quiz results
      final results = await _firebaseService.getQuizResults(widget.userId, widget.quizId);

      if (results != null && mounted) {
        setState(() {
          _quizResults = results;
        });

        // Load questions
        final List<String> questionIds = List<String>.from(results['question_ids'] ?? []);
        final Map<String, Question> questions = {};

        for (String questionId in questionIds) {
          final question = await _firebaseService.getQuestion(questionId);
          if (question != null) {
            questions[questionId] = question;
          }
        }

        if (mounted) {
          setState(() {
            _questions = questions;
            _isLoadingResults = false;
            _hasLoadedResults = true;
          });
        }
      } else if (mounted) {
        setState(() {
          _isLoadingResults = false;
          _hasLoadedResults = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingResults = false;
          _hasLoadedResults = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingQuizName) {
      return const ListTile(
        leading: CircularProgressIndicator(),
        title: Text('Loading...'),
      );
    }

    if (_quizName == null) {
      return const SizedBox.shrink();
    }

    // Calculate score if results are loaded
    int? correctCount;
    int? totalQuestions;
    if (_quizResults != null) {
      final List<int> selectedAnswers = List<int>.from(_quizResults!['selected_answers'] ?? []);
      final List<String> questionIds = List<String>.from(_quizResults!['question_ids'] ?? []);
      totalQuestions = questionIds.length;
      int count = 0;
      for (int i = 0; i < questionIds.length && i < selectedAnswers.length; i++) {
        final question = _questions[questionIds[i]];
        if (question != null && question.correctAnswerIndex == selectedAnswers[i]) {
          count++;
        }
      }
      correctCount = count;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        title: Text(
          _quizName!,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: _quizResults != null && correctCount != null && totalQuestions != null
            ? Text(
                'Score: $correctCount / $totalQuestions',
                style: TextStyle(
                  color: correctCount == totalQuestions ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.w500,
                ),
              )
            : const Text('Click to view results'),
        leading: _quizResults != null && correctCount != null && totalQuestions != null
            ? CircleAvatar(
                backgroundColor: correctCount == totalQuestions ? Colors.green : Colors.orange,
                child: Text(
                  '${((correctCount / totalQuestions) * 100).toInt()}%',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              )
            : const CircleAvatar(
                backgroundColor: Colors.grey,
                child: Icon(Icons.quiz, color: Colors.white, size: 18),
              ),
        onExpansionChanged: (expanded) {
          if (expanded && !_hasLoadedResults) {
            _loadQuizResults();
          }
        },
        children: [
          if (_isLoadingResults)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_quizResults == null)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(child: Text('No results found for this quiz.')),
            )
          else
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: () {
                  final List<int> selectedAnswers = List<int>.from(_quizResults!['selected_answers'] ?? []);
                  final List<String> questionIds = List<String>.from(_quizResults!['question_ids'] ?? []);
                  return questionIds.asMap().entries.map((entry) {
                    final int index = entry.key;
                    final String questionId = entry.value;
                    final Question? question = _questions[questionId];
                    final int selectedAnswer = index < selectedAnswers.length ? selectedAnswers[index] : -1;

                    if (question == null) {
                      return const SizedBox.shrink();
                    }

                    final bool isCorrect = question.correctAnswerIndex == selectedAnswer;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isCorrect ? Icons.check_circle : Icons.cancel,
                                  color: isCorrect ? Colors.green : Colors.red,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Q${index + 1}: ${question.questionTitle ?? "No question title"}',
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (question.options != null && question.options!.isNotEmpty) ...[
                              ...question.options!.asMap().entries.map((optionEntry) {
                                final int optionIndex = optionEntry.key;
                                final String optionText = optionEntry.value.toString();
                                final bool isSelected = selectedAnswer == optionIndex;
                                final bool isCorrectAnswer = question.correctAnswerIndex == optionIndex;

                                Color? backgroundColor;
                                Color? textColor;
                                IconData? icon;

                                if (isCorrectAnswer) {
                                  backgroundColor = Colors.green.shade100;
                                  textColor = Colors.green.shade900;
                                  icon = Icons.check_circle;
                                } else if (isSelected && !isCorrectAnswer) {
                                  backgroundColor = Colors.red.shade100;
                                  textColor = Colors.red.shade900;
                                  icon = Icons.cancel;
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: backgroundColor,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: isSelected || isCorrectAnswer ? (isCorrectAnswer ? Colors.green : Colors.red) : Colors.grey.shade300,
                                      width: isSelected || isCorrectAnswer ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      if (icon != null) Icon(icon, size: 16, color: textColor),
                                      if (icon != null) const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${String.fromCharCode(65 + optionIndex)}. $optionText',
                                          style: TextStyle(
                                            color: textColor ?? Colors.black87,
                                            fontWeight: isSelected || isCorrectAnswer ? FontWeight.w600 : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList();
                }(),
              ),
            ),
        ],
      ),
    );
  }
}

class _PointsHistoryWidget extends StatefulWidget {
  final String userId;

  const _PointsHistoryWidget({
    required this.userId,
  });

  @override
  State<_PointsHistoryWidget> createState() => _PointsHistoryWidgetState();
}

class _PointsHistoryWidgetState extends State<_PointsHistoryWidget> {
  final ScrollController _scrollController = ScrollController();
  final List<PointHistory> _pointsHistory = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  final FirebaseService _firebaseService = FirebaseService();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _firebaseService.getPointsHistory(widget.userId);

      if (mounted) {
        setState(() {
          _pointsHistory.clear();
          _pointsHistory.addAll(result.items);
          _lastDocument = result.lastDocument;
          _hasMore = result.items.length >= 10;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _firebaseService.getPointsHistory(
        widget.userId,
        lastDocument: _lastDocument,
      );

      if (mounted) {
        setState(() {
          _pointsHistory.addAll(result.items);
          _lastDocument = result.lastDocument;
          _hasMore = result.items.length >= 10;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pointsHistory.isEmpty && !_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30.0),
          child: Text('No history found!'),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      itemCount: _pointsHistory.length + (_isLoading ? 1 : 0),
      separatorBuilder: (BuildContext context, int index) => const Divider(),
      itemBuilder: (BuildContext context, int index) {
        if (index == _pointsHistory.length) {
          return const Padding(
            padding: EdgeInsets.all(30.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final pointHistory = _pointsHistory[index];
        final String date = pointHistory.timestamp != null ? DateFormat('MM/dd/yyyy hh:mm a').format(pointHistory.timestamp!) : '';
        final String pointsText =
            pointHistory.points != null ? (pointHistory.points! >= 0 ? '+${pointHistory.points}' : '${pointHistory.points}') : '0';

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
            leading: const Icon(Icons.history),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pointHistory.title ?? '',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (pointHistory.quizName != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    pointHistory.quizName!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                  ),
                ],
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(date),
                if (pointHistory.currentPoints != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Current Points: ${pointHistory.currentPoints}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
            trailing: CircleAvatar(
              radius: 25,
              child: Text(
                pointsText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}
