import 'package:app_admin/components/responsive.dart';
import 'package:app_admin/tabs/purchases/sort_purchases.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../components/card_wrapper.dart';
import '../../configs/constants.dart';
import '../../providers/purchases_provider.dart';
import 'purchases_data_source.dart';

final sortByPurchasesTextProvider = StateProvider<String>((ref) => Constants.sortByPurchases.entries.first.value);

final List<String> _columns = [
  'User',
  'Product',
  'Price',
  'Platform',
  'Purchased At',
];

const int _itemsPerPage = 10;

class Purchases extends ConsumerWidget {
  const Purchases({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch for query changes to trigger refresh
    ref.watch(purchasesQueryWatcherProvider);
    
    final purchasesState = ref.watch(purchasesListNotifierProvider);
    final purchasesNotifier = ref.read(purchasesListNotifierProvider.notifier);
    final sortByText = ref.watch(sortByPurchasesTextProvider);

    if (purchasesState.error != null) {
      return CardWrapper(
        child: Center(child: Text('Error: ${purchasesState.error}')),
      );
    }

    DataTableSource source = PurchasesDataSource(context, purchasesState.purchases);

    return CardWrapper(
      child: Stack(
        children: [
          PaginatedDataTable2(
            key: ValueKey(sortByText), // Reset to first page when sort changes
            header: Text('Purchase History', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
            empty: const Center(child: Text('No History Found')),
            renderEmptyRowsInTheEnd: false,
            rowsPerPage: _itemsPerPage - 1,
            source: source,
            minWidth: 1200,
            wrapInCard: false,
            horizontalMargin: 20,
            columnSpacing: 20,
            fit: FlexFit.tight,
            lmRatio: 2,
            dataRowHeight: Responsive.isMobile(context) ? 90 : 70,
            onPageChanged: (pageIndex) {
              // Load more data if needed when user navigates to a new page
              final currentPage = pageIndex ~/ (_itemsPerPage - 1);
              final loadedPages = (purchasesState.purchases.length / (_itemsPerPage - 1)).ceil();
              
              // If we're near the end of loaded data and there's more to load, fetch more
              if (currentPage >= loadedPages - 2 && purchasesState.hasMore && !purchasesState.isLoading) {
                purchasesNotifier.loadMore();
              }
            },
            columns: _columns.map((e) => DataColumn(label: Text(e))).toList(),
            actions: [
              SortPurchasesButton(ref: ref),
            ],
          ),
          if (purchasesState.isLoading)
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
    );
  }
}
