import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../components/responsive.dart';
import '../../configs/constants.dart';
import '../../providers/purchases_provider.dart';
import 'purchases.dart';

class SortPurchasesButton extends StatelessWidget {
  const SortPurchasesButton({Key? key,
    required this.ref,
  }) : super(key: key);

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final String sortText = ref.watch(sortByPurchasesTextProvider);
    return PopupMenuButton(
      child: Container(
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.only(left: 15, right: 15),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(25)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.sort_down,
              color: Colors.grey[800],
            ),
            Visibility(
              visible: Responsive.isMobile(context) ? false : true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Sort By - $sortText',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  const Icon(Icons.keyboard_arrow_down)
                ],
              ),
            )
          ],
        ),
      ),
      itemBuilder: (BuildContext context) {
        return Constants.sortByPurchases.entries.map((e) {
          return PopupMenuItem(
            value: e.key,
            child: Text(e.value),
          );
        }).toList();
      },
      onSelected: (dynamic value) {
        final CollectionReference colRef = FirebaseFirestore.instance.collection('purchases');

        ref.read(sortByPurchasesTextProvider.notifier).state = Constants.sortByPurchases[value].toString();
        final queryNotifier = ref.read(purchasesQueryProvider.notifier);

        if (value == 'all') {
          queryNotifier.state = colRef.orderBy('purchase_at', descending: true) as Query<Map<String, dynamic>>;
        }
        if (value == 'new') {
          queryNotifier.state = colRef.orderBy('purchase_at', descending: true) as Query<Map<String, dynamic>>;
        }
        if (value == 'old') {
          queryNotifier.state = colRef.orderBy('purchase_at', descending: false) as Query<Map<String, dynamic>>;
        }
        if (value == 'android') {
          queryNotifier.state = colRef.where('platform', isEqualTo: 'Android') as Query<Map<String, dynamic>>;
        }
        if (value == 'ios') {
          queryNotifier.state = colRef.where('platform', isEqualTo: 'iOS') as Query<Map<String, dynamic>>;
        }
      },
    );
  }
}