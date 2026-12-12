import 'dart:convert';

import 'package:expense_tracker/data/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _release(String tag) => http.Response(
  jsonEncode({
    'tag_name': tag,
    'assets': [
      {
        'name': 'Centsy-${tag.replaceFirst('v', '')}.apk',
        'browser_download_url':
            'https://github.com/jshmlnd/centsy/releases/download/$tag/'
            'Centsy-${tag.replaceFirst('v', '')}.apk',
      },
    ],
  }),
  200,
);

void main() {
  test('detects and returns a newer release APK', () async {
    final checker = UpdateChecker(
      client: MockClient((request) async {
        expect(request.url.path, '/repos/jshmlnd/centsy/releases/latest');
        return _release('v1.1.0');
      }),
      currentVersion: () async => '1.0.0+1',
    );
    addTearDown(checker.close);

    final result = await checker.check();

    expect(result.updateAvailable, isTrue);
    expect(result.currentVersion, '1.0.0');
    expect(result.latestVersion, '1.1.0');
    expect(result.apkUri.path, contains('/Centsy-1.1.0.apk'));
  });

  test('reports the current version as up to date', () async {
    final checker = UpdateChecker(
      client: MockClient((_) async => _release('v1.0.0')),
      currentVersion: () async => '1.0.0',
    );
    addTearDown(checker.close);

    expect((await checker.check()).updateAvailable, isFalse);
  });

  test('rejects APK download links outside the app release page', () async {
    final checker = UpdateChecker(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'assets': [
              {
                'name': 'Centsy-1.1.0.apk',
                'browser_download_url': 'https://example.com/app.apk',
              },
            ],
          }),
          200,
        ),
      ),
      currentVersion: () async => '1.0.0',
    );
    addTearDown(checker.close);

    expect(checker.check(), throwsFormatException);
  });
}
