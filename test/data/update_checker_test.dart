import 'dart:io';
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

  group('download', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('centsy_update'));
    tearDown(() => dir.deleteSync(recursive: true));

    final uri = Uri.parse(
      'https://github.com/jshmlnd/centsy/releases/download/v1.1.0/a.apk',
    );
    UpdateChecker checker(int declared) => UpdateChecker(
      client: MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.fromIterable([
            [1, 2],
            [3, 4],
          ]),
          200,
          contentLength: declared,
        ),
      ),
      downloadDirectory: () async => dir,
    );

    test('saves the APK and reports progress', () async {
      final progress = <double>[];
      final file = await checker(4).download(uri, onProgress: progress.add);
      expect(file.readAsBytesSync(), [1, 2, 3, 4]);
      expect(progress, [0.5, 1.0]);
    });

    test('a cut-off download leaves no file', () async {
      await expectLater(
        checker(9).download(uri),
        throwsA(isA<HttpException>()),
      );
      expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('cancelling stops and leaves no file', () async {
      await expectLater(
        checker(4).download(uri, cancelled: () => true),
        throwsA(isA<HttpException>()),
      );
      expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
    });
  });
}
