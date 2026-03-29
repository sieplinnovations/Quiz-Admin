import 'package:app_admin/components/card_wrapper.dart';
import 'package:app_admin/components/custom_dialogs.dart';
import 'package:app_admin/components/responsive.dart';
import 'package:app_admin/components/top_title.dart';
import 'package:app_admin/models/quiz.dart';
import 'package:app_admin/providers/questions_provider.dart';
import 'package:app_admin/providers/user_role_provider.dart';
import 'package:app_admin/services/app_service.dart';
import 'package:app_admin/services/firebase_service.dart';
import 'package:app_admin/utils/user_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import 'comment.dart';
import 'discussions_provider.dart';
import 'reply.dart';

class Discussions extends ConsumerStatefulWidget {
  const Discussions({Key? key}) : super(key: key);

  @override
  ConsumerState<Discussions> createState() => _DiscussionsState();
}

class _DiscussionsState extends ConsumerState<Discussions> {
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  String? _selectedQuizName;
  final Map<String, List<Reply>> _repliesMap = {};
  final Map<String, bool> _repliesExpandedMap = {};
  final _deleteBtnCtlr = RoundedLoadingButtonController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final discussionsState = ref.read(discussionsListNotifierProvider);
      final discussionsNotifier = ref.read(discussionsListNotifierProvider.notifier);
      
      if (discussionsState.hasMore && !discussionsState.isLoading) {
        discussionsNotifier.loadMore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch for query changes to trigger refresh
    ref.watch(discussionsQueryWatcherProvider);
    
    final discussionsState = ref.watch(discussionsListNotifierProvider);
    final discussionsNotifier = ref.read(discussionsListNotifierProvider.notifier);

    if (discussionsState.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text('Error: ${discussionsState.error}'),
        ),
      );
    }

    return Scaffold(
      body: CardWrapper(
        child: Column(
          children: [
            Row(
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 10),
                  child: TopTitle(title: 'Discussions'),
                ),
                const Spacer(),
                _quizSelector(),
              ],
            ),
            Expanded(
              child: discussionsState.comments.isEmpty && !discussionsState.isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Text('No Discussions Found'),
                      ),
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: discussionsState.comments.length + (discussionsState.isLoading ? 1 : 0),
                      separatorBuilder: (context, index) {
                        if (index >= discussionsState.comments.length) return const SizedBox.shrink();
                        return const Divider();
                      },
                      itemBuilder: (context, index) {
                        if (index >= discussionsState.comments.length) {
                          return const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return _buildCommentItem(discussionsState.comments[index], discussionsNotifier);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentItem(Comment comment, DiscussionsListNotifier notifier) {
    final hasReplies = comment.replyCount != null && comment.replyCount! > 0;
    final commentId = comment.id ?? '';
    final isExpanded = _repliesExpandedMap[commentId] ?? false;
    final replies = _repliesMap[commentId] ?? [];

    return ListTile(
      minVerticalPadding: 15,
      horizontalTitleGap: 15,
      leading: GetUserAvatar(
        imageUrl: comment.userImageUrl,
        assetString: comment.userAvatar,
        cirlceSize: 40,
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            comment.userName ?? 'Unknown User',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Consumer(
            builder: (context, ref, child) {
              final quizNameAsync = ref.watch(quizNameProvider(comment.quizId ?? ''));
              return quizNameAsync.when(
                data: (quizName) => Text(
                  quizName ?? 'Unknown Quiz',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
                loading: () => const Text('Loading...', style: TextStyle(fontSize: 12)),
                error: (_, __) => const Text('Unknown Quiz', style: TextStyle(fontSize: 12)),
              );
            },
          ),
        ],
      ),
      subtitle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            comment.text ?? '',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                comment.createdAt != null
                    ? AppService.getDateTime(comment.createdAt!.toDate())
                    : 'Unknown time',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
              if (comment.likes != null && comment.likes! > 0) ...[
                const SizedBox(width: 16),
                Icon(Icons.thumb_up, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${comment.likes}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
              if (comment.dislikes != null && comment.dislikes! > 0) ...[
                const SizedBox(width: 16),
                Icon(Icons.thumb_down, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${comment.dislikes}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
              if (hasReplies) ...[
                const SizedBox(width: 16),
                Icon(Icons.reply, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: comment.id != null ? () => _toggleReplies(comment) : null,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    '${comment.replyCount} ${isExpanded ? 'replies (hide)' : 'replies (show)'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ],
          ),
          // Replies section
          if (isExpanded && hasReplies) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            if (replies.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...replies.map((reply) => _buildReplyItem(reply, notifier)),
          ],
        ],
      ),
      trailing: hasAdminAccess(ref)
          ? IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteComment(comment, notifier),
              tooltip: 'Delete Comment',
            )
          : null,
      isThreeLine: true,
    );
  }

  Widget _buildReplyItem(Reply reply, DiscussionsListNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
      child: ListTile(
        minVerticalPadding: 8,
        horizontalTitleGap: 12,
        contentPadding: EdgeInsets.zero,
        leading: GetUserAvatar(
          imageUrl: reply.userImageUrl,
          assetString: reply.userAvatar,
          cirlceSize: 30,
        ),
        title: Text(
          reply.userName ?? 'Unknown User',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              reply.text ?? '',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  reply.createdAt != null
                      ? AppService.getDateTime(reply.createdAt!.toDate())
                      : 'Unknown time',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: hasAdminAccess(ref)
            ? IconButton(
                icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                onPressed: () => _deleteReply(reply, notifier),
                tooltip: 'Delete Reply',
              )
            : null,
        isThreeLine: true,
      ),
    );
  }

  Future<void> _toggleReplies(Comment comment) async {
    if (comment.id == null) return;
    
    setState(() {
      final isExpanded = _repliesExpandedMap[comment.id] ?? false;
      _repliesExpandedMap[comment.id!] = !isExpanded;
    });

    // Load replies if not already loaded
    if (_repliesExpandedMap[comment.id] == true && !_repliesMap.containsKey(comment.id)) {
      await _loadReplies(comment.id!);
    }
  }

  Future<void> _loadReplies(String commentId) async {
    try {
      final repliesSnapshot = await firestore
          .collection('quiz_comments')
          .doc(commentId)
          .collection('replies')
          .orderBy('created_at', descending: true)
          .get();

      final replies = repliesSnapshot.docs.map((doc) => Reply.fromFirestore(doc)).toList();
      
      setState(() {
        _repliesMap[commentId] = replies;
      });
    } catch (e) {
      debugPrint('Error loading replies: $e');
    }
  }

  Widget _quizSelector() {
    return PopupMenuButton(
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 20, right: 20),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            const Icon(
              CupertinoIcons.search,
              color: Colors.grey,
              size: 18,
            ),
            Visibility(
              visible: Responsive.isMobile(context) ? false : true,
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  Text(
                    _selectedQuizName ?? 'All Discussions',
                    style: const TextStyle(color: Colors.blueGrey, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
      itemBuilder: (BuildContext context) {
        return <PopupMenuItem>[
          const PopupMenuItem(
            value: 'all',
            child: Text('All Discussions'),
          ),
          const PopupMenuItem(
            value: 'select',
            child: Text('Select Quiz'),
          ),
        ];
      },
      onSelected: (dynamic value) {
        if (value == 'all') {
          setState(() {
            _selectedQuizName = null;
            ref.read(discussionsQueryProvider.notifier).state = firestore
                .collection('quiz_comments')
                .orderBy('created_at', descending: true);
          });
        } else if (value == 'select') {
          _openQuizDialog();
        }
      },
    );
  }

  _openQuizDialog() async {
    await FirebaseService().getQuizes().then((List<Quiz> qList) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Select Quiz'),
            content: SizedBox(
              height: 300,
              width: 300,
              child: ListView.separated(
                itemCount: qList.length,
                shrinkWrap: true,
                separatorBuilder: (BuildContext context, int index) => const Divider(),
                itemBuilder: (BuildContext context, int index) {
                  return ListTile(
                    contentPadding: const EdgeInsets.all(0),
                    title: Text('${index + 1}. ${qList[index].name!}'),
                    onTap: () {
                      setState(() {
                        _selectedQuizName = qList[index].name;
                        ref.read(discussionsQueryProvider.notifier).state = firestore
                            .collection('quiz_comments')
                            .where('quiz_id', isEqualTo: qList[index].id)
                            .orderBy('created_at', descending: true);
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          );
        },
      );
    });
  }

  _deleteComment(Comment comment, DiscussionsListNotifier notifier) {
    CustomDialogs.openActionDialog(
      context,
      title: 'Delete This Comment?',
      message: "Do you really want to delete this comment?\nWarning: This action can't be undone!",
      actionButtonText: 'Delete',
      actionBtnController: _deleteBtnCtlr,
      onAction: () => _handleDeleteComment(comment, notifier),
    );
  }

  Future<void> _handleDeleteComment(Comment comment, DiscussionsListNotifier notifier) async {
    _deleteBtnCtlr.start();
    await FirebaseService().deleteContent('quiz_comments', comment.id!);
    _deleteBtnCtlr.success();
    notifier.refresh();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Comment deleted successfully')),
    );
  }

  _deleteReply(Reply reply, DiscussionsListNotifier notifier) {
    final deleteReplyBtnCtlr = RoundedLoadingButtonController();
    CustomDialogs.openActionDialog(
      context,
      title: 'Delete This Reply?',
      message: "Do you really want to delete this reply?\nWarning: This action can't be undone!",
      actionButtonText: 'Delete',
      actionBtnController: deleteReplyBtnCtlr,
      onAction: () => _handleDeleteReply(reply, notifier, deleteReplyBtnCtlr),
    );
  }

  Future<void> _handleDeleteReply(Reply reply, DiscussionsListNotifier notifier, RoundedLoadingButtonController btnCtlr) async {
    btnCtlr.start();
    if (reply.commentId != null && reply.id != null) {
      await firestore
          .collection('quiz_comments')
          .doc(reply.commentId)
          .collection('replies')
          .doc(reply.id)
          .delete();
      
      // Update reply count in comment
      await firestore.collection('quiz_comments').doc(reply.commentId).get().then((doc) async {
        if (doc.exists) {
          final currentCount = doc.get('reply_count') ?? 0;
          await firestore.collection('quiz_comments').doc(reply.commentId).update({
            'reply_count': (currentCount as int) - 1,
          });
        }
      });
    }
    btnCtlr.success();
    notifier.refresh();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reply deleted successfully')),
    );
  }
}

