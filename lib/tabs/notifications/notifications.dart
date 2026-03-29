import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:line_icons/line_icons.dart';

import '../../components/custom_buttons.dart';
import '../../components/custom_dialogs.dart';
import '../../components/top_title.dart';
import '../../models/notification.dart';
import '../../services/app_service.dart';
import '../../services/firebase_service.dart';
import '../../forms/notification_form.dart';

class Notifications extends ConsumerStatefulWidget {
  const Notifications({Key? key}) : super(key: key);

  @override
  ConsumerState<Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<Notifications> {
  final ScrollController _scrollController = ScrollController();
  final List<NotificationModel> _notifications = [];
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
      final result = await _firebaseService.getNotifications();

      if (mounted) {
        setState(() {
          _notifications.clear();
          _notifications.addAll(result.items);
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
      final result = await _firebaseService.getNotifications(
        lastDocument: _lastDocument,
      );

      if (mounted) {
        setState(() {
          _notifications.addAll(result.items);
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
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const TopTitle(title: 'All Notifications'),
                    CustomButtons.customOutlineButton(
                      context,
                      icon: Icons.notification_add,
                      text: 'Create Notifications',
                      bgColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      onPressed: () async {
                        final result = await CustomDialogs.openResponsiveDialog(context, widget: const NotificationForm());
                        // Refresh notifications after creating a new one
                        if (result == true) {
                          // Reset scroll position to top to show the new notification
                          if (_scrollController.hasClients) {
                            _scrollController.jumpTo(0);
                          }
                          await _loadInitialData();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _notifications.isEmpty && !_isLoading
                    ? const Center(
                        child: Text('No notifications found'),
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(20),
                        itemCount: _notifications.length + (_isLoading ? 1 : 0),
                        separatorBuilder: (context, index) {
                          if (index == _notifications.length) return const SizedBox.shrink();
                          return const Divider();
                        },
                        itemBuilder: (BuildContext context, int index) {
                          if (index == _notifications.length) {
                            return const Padding(
                              padding: EdgeInsets.all(20.0),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final NotificationModel notification = _notifications[index];
                          return _buildListItem(context, notification, index);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ListTile _buildListItem(BuildContext context, NotificationModel notification, int index) {
    return ListTile(
      minVerticalPadding: 10,
      horizontalTitleGap: 20,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).primaryColor,
        radius: 20,
        child: const Icon(
          LineIcons.bell,
          color: Colors.white,
          size: 20,
        ),
      ),
      title: Text(notification.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 3),
          Text(
            AppService.getNormalText(notification.body),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 5),
          Text(
            AppService.getDateTime(notification.date),
            style: const TextStyle(color: Colors.blueGrey),
          ),
        ],
      ),
      trailing: CustomButtons.circleButton(
        context,
        icon: Icons.remove_red_eye,
        onPressed: () => CustomDialogs().openNotificationDialog(context, notification: notification),
      ),
    );
  }
}
