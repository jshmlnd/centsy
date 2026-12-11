import 'package:expense_tracker/platform/notifications.dart';

class FakeNotifier implements AlertNotifier {
  final shown = <(String, String)>[];
  final ids = <int>[];
  int permissionRequests = 0;

  @override
  Future<void> show(String title, String body, {required int id}) async {
    shown.add((title, body));
    ids.add(id);
  }

  @override
  Future<void> requestPermission() async => permissionRequests++;
}
