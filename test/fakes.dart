import 'package:expense_tracker/platform/notifications.dart';

class FakeNotifier implements AlertNotifier {
  final shown = <(String, String)>[];
  int permissionRequests = 0;

  @override
  Future<void> show(String title, String body) async =>
      shown.add((title, body));

  @override
  Future<void> requestPermission() async => permissionRequests++;
}
