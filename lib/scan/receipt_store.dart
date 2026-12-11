import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

abstract class ReceiptStore {
  /// Copies the photo into app storage as `receipts/<txnId>.jpg` and returns the new path.
  Future<String> keep(String sourcePath, String txnId);
}

class DeviceReceiptStore implements ReceiptStore {
  @override
  Future<String> keep(String sourcePath, String txnId) async {
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/receipts',
    );
    await dir.create(recursive: true);
    return (await File(sourcePath).copy('${dir.path}/$txnId.jpg')).path;
  }
}

final receiptStoreProvider = Provider<ReceiptStore>(
  (ref) => DeviceReceiptStore(),
);
