import 'package:material_ui/material_ui.dart';

/// Cross-tab navigation state (e.g. a notification tap jumps to Today,
/// a month in Spends jumps to that month in Calendar).
class Nav {
  static final tab = ValueNotifier<int>(0);
  static final calendarMonth = ValueNotifier<DateTime>(
    DateTime(DateTime.now().year, DateTime.now().month),
  );
  static final messenger = GlobalKey<ScaffoldMessengerState>();

  static void showSnack(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    Nav.messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          action: actionLabel == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }
}
