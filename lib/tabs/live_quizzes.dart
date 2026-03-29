import 'package:app_admin/components/responsive.dart';
import 'package:app_admin/services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../components/card_wrapper.dart';
import '../components/custom_dialogs.dart';
import '../components/live_quiz_data_source.dart';
import '../forms/quiz_form.dart';
import '../models/category.dart';
import '../providers/quizzes_provider.dart';
import '../utils/styles.dart';

class LiveQuizzes extends ConsumerStatefulWidget {
  const LiveQuizzes({Key? key}) : super(key: key);

  @override
  ConsumerState<LiveQuizzes> createState() => _LiveQuizzesState();
}

class _LiveQuizzesState extends ConsumerState<LiveQuizzes> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final String collectionName = 'quizes';
  String? _sortByText;
  final int _itemPerPage = 11;

  @override
  void initState() {
    super.initState();
    _sortByText = 'All';
    // Set initial query to filter live quizzes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(quizzesQueryProvider.notifier).state = firestore
          .collection(collectionName)
          .where('live_quiz.is_live', isEqualTo: true);
    });
  }

  final List<DataColumn> _columns = [
    const DataColumn(label: Text('Thumbnail')),
    const DataColumn(label: Text('Quiz Name')),
    const DataColumn(label: Text('Start Time')),
    const DataColumn(label: Text('End Time')),
    const DataColumn(label: Text('Status')),
    const DataColumn(label: Text('Questions')),
    const DataColumn(label: Text('Category')),
    const DataColumn(label: Text('Actions')),
  ];

  @override
  Widget build(BuildContext context) {
    // Watch for query changes to trigger refresh
    ref.watch(quizzesQueryWatcherProvider);
    
    final quizzesState = ref.watch(quizzesListNotifierProvider);
    final quizzesNotifier = ref.read(quizzesListNotifierProvider.notifier);

    if (quizzesState.error != null) {
      return Scaffold(
        body: CardWrapper(
          child: Center(child: Text('Error: ${quizzesState.error}')),
        ),
      );
    }

    DataTableSource source = LiveQuizDataSource(
      context, 
      quizzesState.quizzes, 
      ref,
      onQuizUpdated: () {
        // Refresh the quizzes list after update/delete
        quizzesNotifier.refresh();
      },
    );

    return Scaffold(
      body: CardWrapper(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Stack(
            children: [
              PaginatedDataTable2(
                key: ValueKey(_sortByText), // Reset to first page when sort changes
                rowsPerPage: _itemPerPage - 1,
                source: source,
                header: Text('Live Quizzes', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                empty: const Center(child: Text('No Live Quizzes Found')),
                minWidth: 700,
                wrapInCard: false,
                horizontalMargin: 20,
                columnSpacing: 20,
                dataRowHeight: 90,
                onPageChanged: (pageIndex) {
                  // Load more data if needed when user navigates to a new page
                  final currentPage = pageIndex ~/ (_itemPerPage - 1);
                  final loadedPages = (quizzesState.quizzes.length / (_itemPerPage - 1)).ceil();
                  
                  // If we're near the end of loaded data and there's more to load, fetch more
                  if (currentPage >= loadedPages - 2 && quizzesState.hasMore && !quizzesState.isLoading) {
                    quizzesNotifier.loadMore();
                  }
                },
                actions: [
                  _addLiveQuizBtn(),
                  _sortButton(),
                ],
                columns: _columns,
                fixedTopRows: 1,
              ),
              if (quizzesState.isLoading)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.8),
                    padding: const EdgeInsets.all(8),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Padding _addLiveQuizBtn() {
    final quizzesNotifier = ref.read(quizzesListNotifierProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: TextButton.icon(
        icon: const Icon(
          Icons.add,
        ),
        label: Visibility(
          visible: !Responsive.isMobile(context),
          child: Text("Add Live Quiz", style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
        ),
        style: buttonStyle(Theme.of(context).primaryColor),
        onPressed: () => CustomDialogs.openResponsiveDialog(
          context,
          widget: QuizForm(
            quiz: null,
            onQuizUpdated: () {
              quizzesNotifier.refresh();
            },
          ),
          horizontalPaddingPercentage: 0.15,
          verticalPaddingPercentage: 0.05,
        ),
      ),
    );
  }

  Widget _sortButton() {
    return PopupMenuButton(
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 20, right: 20),
        decoration: BoxDecoration(color: Colors.grey[100], border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(30)),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.sort_down,
              color: Colors.grey[800],
            ),
            Visibility(
              visible: Responsive.isMobile(context) ? false : true,
              child: Row(
                children: [
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Sort By - $_sortByText',
                    style: TextStyle(color: Colors.grey.shade800, fontSize: 14),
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
            child: Text('All'),
          ),
          const PopupMenuItem(
            value: 'scheduled',
            child: Text('Scheduled'),
          ),
          const PopupMenuItem(
            value: 'live',
            child: Text('Live'),
          ),
          const PopupMenuItem(
            value: 'ended',
            child: Text('Ended'),
          ),
          const PopupMenuItem(
            value: 'category',
            child: Text('Sort By Category'),
          ),
        ];
      },
      onSelected: (dynamic value) {
        if (value == 'all') {
          setState(() {
            _sortByText = 'All';
            ref.read(quizzesQueryProvider.notifier).state = firestore
                .collection(collectionName)
                .where('live_quiz.is_live', isEqualTo: true);
          });
        } else if (value == 'scheduled') {
          setState(() {
            _sortByText = 'Scheduled';
            ref.read(quizzesQueryProvider.notifier).state = firestore
                .collection(collectionName)
                .where('live_quiz.is_live', isEqualTo: true)
                .where('live_quiz.status', isEqualTo: 'scheduled');
          });
        } else if (value == 'live') {
          setState(() {
            _sortByText = 'Live';
            ref.read(quizzesQueryProvider.notifier).state = firestore
                .collection(collectionName)
                .where('live_quiz.is_live', isEqualTo: true)
                .where('live_quiz.status', isEqualTo: 'live');
          });
        } else if (value == 'ended') {
          setState(() {
            _sortByText = 'Ended';
            ref.read(quizzesQueryProvider.notifier).state = firestore
                .collection(collectionName)
                .where('live_quiz.is_live', isEqualTo: true)
                .where('live_quiz.status', isEqualTo: 'ended');
          });
        } else if (value == 'category') {
          _openCategoryDialog();
        }
      },
    );
  }

  _openCategoryDialog() async {
    await FirebaseService().getCategories().then((List<Category> cList) {
      if(!mounted) return;
      showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Select Category'),
              content: SizedBox(
                height: 300,
                width: 300,
                child: ListView.separated(
                  itemCount: cList.length,
                  shrinkWrap: true,
                  separatorBuilder: (BuildContext context, int index) => const Divider(),
                  itemBuilder: (BuildContext context, int index) {
                    return ListTile(
                      contentPadding: const EdgeInsets.all(0),
                      title: Text('${index + 1}. ${cList[index].name!}'),
                      onTap: () {
                        setState(() {
                          _sortByText = cList[index].name!;
                          ref.read(quizzesQueryProvider.notifier).state = firestore
                              .collection(collectionName)
                              .where('live_quiz.is_live', isEqualTo: true)
                              .where('parent_id', isEqualTo: cList[index].id);
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            );
          });
    });
  }
}

