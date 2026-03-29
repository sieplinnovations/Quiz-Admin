import 'package:app_admin/components/card_wrapper.dart';
import 'package:app_admin/components/responsive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/custom_dialogs.dart';
import '../components/user_data_source.dart';
import '../forms/user_form.dart';
import '../providers/user_data_provider.dart';
import '../utils/styles.dart';

class Users extends ConsumerStatefulWidget {
  const Users({Key? key}) : super(key: key);

  @override
  ConsumerState<Users> createState() => _UsersState();
}

class _UsersState extends ConsumerState<Users> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final String collectionName = 'users';
  final int _itemPerPage = 11;

  final _searchCtlr = TextEditingController();
  String? _sortByText;

  @override
  void initState() {
    _sortByText = 'Newest First';
    super.initState();
  }

  final List<DataColumn> _columns = const [
    DataColumn(
      label: Text('Name'),
    ),
    DataColumn(
      label: Text('Points'),
    ),
    DataColumn(
      label: Text('Strength'),
    ),
    DataColumn(
      label: Text('Email'),
    ),
    DataColumn(
      label: Text('User Access'),
    ),
    DataColumn(
      label: Text('Role'),
    ),
    DataColumn(
      label: Text('Actions'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Watch for query changes to trigger refresh
    ref.watch(usersQueryWatcherProvider);
    
    final usersState = ref.watch(usersListNotifierProvider);
    final usersNotifier = ref.read(usersListNotifierProvider.notifier);

    if (usersState.error != null) {
      return Scaffold(
        body: CardWrapper(
          child: Center(child: Text('Error: ${usersState.error}')),
        ),
      );
    }

    DataTableSource source = UsersDataSource(
      usersState.users, 
      context, 
      ref,
      onUserUpdated: (userId) {
        // Refresh the specific user that was updated
        usersNotifier.refreshUser(userId);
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
                header: Text('All Users', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                empty: const Center(child: Text('No Users Found')),
                minWidth: 1200,
                wrapInCard: false,
                horizontalMargin: 20,
                columnSpacing: 20,
                fit: FlexFit.tight,
                dataRowHeight: Responsive.isMobile(context) ? 90 : 65,
                actions: [
                  _addUserBtn(),
                  Visibility(visible: !Responsive.isMobile(context), child: _serachBox()),
                  _sortButton(),
                ],
                onPageChanged: (pageIndex) {
                  // Load more data if needed when user navigates to a new page
                  final currentPage = pageIndex ~/ (_itemPerPage - 1);
                  final loadedPages = (usersState.users.length / (_itemPerPage - 1)).ceil();
                  
                  // If we're near the end of loaded data and there's more to load, fetch more
                  if (currentPage >= loadedPages - 2 && usersState.hasMore && !usersState.isLoading) {
                    usersNotifier.loadMore();
                  }
                },
                columns: _columns,
              ),
              if (usersState.isLoading)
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

  Padding _addUserBtn() {
    final usersNotifier = ref.read(usersListNotifierProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: TextButton.icon(
        icon: const Icon(
          Icons.add,
        ),
        label: Visibility(
          visible: !Responsive.isMobile(context),
          child: Text("Add User", style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
        ),
        style: buttonStyle(Theme.of(context).primaryColor),
        onPressed: () => CustomDialogs.openResponsiveDialog(
          context,
          widget: UserForm(
            onUserCreated: () {
              // Refresh the users list after creating a user
              usersNotifier.refresh();
            },
          ),
          horizontalPaddingPercentage: 0.15,
          verticalPaddingPercentage: 0.05,
        ),
      ),
    );
  }

  Widget _serachBox() {
    return SizedBox(
        height: 40,
        width: 250,
        child: TextField(
          controller: _searchCtlr,
          decoration: InputDecoration(
              hintText: 'Search by name',
              contentPadding: const EdgeInsets.only(left: 10, right: 10),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchCtlr.clear();
                  setState(() {
                    _sortByText = 'Newest First';
                    ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('created_at', descending: true);
                  });
                },
              )),
          onSubmitted: (String value) {
            if (value.isNotEmpty) {
              setState(() {
                _sortByText = 'None';
                ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('name').startAt([_searchCtlr.text]).endAt(['${_searchCtlr.text}\uf8ff']);
              });
            }
          },
        ));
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
              visible: !Responsive.isMobile(context),
              child: Row(
                children: [
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Sort By - $_sortByText',
                    style: Theme.of(context).textTheme.titleMedium,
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
            value: 'new',
            child: Text('Newest First'),
          ),
          const PopupMenuItem(
            value: 'old',
            child: Text('Oldest First'),
          ),
          const PopupMenuItem(
            value: 'top',
            child: Text('Top Rank'),
          ),
          const PopupMenuItem(
            value: 'low',
            child: Text('Low Rank'),
          ),
          const PopupMenuItem(
            value: 'disabled',
            child: Text('Disabled'),
          ),
          const PopupMenuItem(
            value: 'admin',
            child: Text('Admins'),
          ),
          const PopupMenuItem(
            value: 'editor',
            child: Text('Editors'),
          ),
        ];
      },
      onSelected: (dynamic value) {
        if (value == 'new') {
          setState(() {
            _sortByText = 'Newest First';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('created_at', descending: true);
          });
        } else if (value == 'old') {
          setState(() {
            _sortByText = 'Oldest First';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('created_at', descending: false);
          });
        } else if (value == 'top') {
          setState(() {
            _sortByText = 'Top Ranks';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('points', descending: true);
          });
        } else if (value == 'low') {
          setState(() {
            _sortByText = 'Low Rank';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).orderBy('points', descending: false);
          });
        } else if (value == 'disabled') {
          setState(() {
            _sortByText = 'Disabled';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).where('disabled', isEqualTo: true);
          });
        } else if (value == 'admin') {
          setState(() {
            _sortByText = 'Admins';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).where('role', arrayContains: 'admin');
          });
        } else if (value == 'editor') {
          setState(() {
            _sortByText = 'Editors';
            ref.read(usersQueryProvider.notifier).state = firestore.collection(collectionName).where('role', arrayContains: 'editor');
          });
        }
      },
    );
  }
}
