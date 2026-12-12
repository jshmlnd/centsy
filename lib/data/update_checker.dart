import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

final _latestReleaseUri = Uri.https(
  'api.github.com',
  '/repos/jshmlnd/centsy/releases/latest',
);

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.apkUri,
    required this.updateAvailable,
  });

  final String currentVersion;
  final String latestVersion;
  final Uri apkUri;
  final bool updateAvailable;
}

class UpdateChecker {
  UpdateChecker({
    http.Client? client,
    Future<String> Function()? currentVersion,
  }) : _client = client ?? http.Client(),
       _currentVersion = currentVersion ?? _installedVersion;

  final http.Client _client;
  final Future<String> Function() _currentVersion;

  Future<UpdateCheckResult> check() async {
    final currentVersion = _normalizeVersion(await _currentVersion());
    final response = await _client
        .get(
          _latestReleaseUri,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Centsy',
          },
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'GitHub returned HTTP ${response.statusCode}.',
        uri: _latestReleaseUri,
      );
    }

    final release = jsonDecode(response.body);
    if (release is! Map<String, dynamic>) {
      throw const FormatException('Invalid GitHub release response.');
    }
    final tag = release['tag_name'];
    if (tag is! String) {
      throw const FormatException('Release tag is missing.');
    }
    final latestVersion = _normalizeVersion(tag);
    final assets = release['assets'];
    if (assets is! List) {
      throw const FormatException('Release assets are missing.');
    }
    final apkAssets = assets
        .whereType<Map<String, dynamic>>()
        .where(
          (asset) =>
              asset['name'] is String &&
              (asset['name'] as String).toLowerCase().endsWith('.apk'),
        )
        .toList();
    if (apkAssets.length != 1) {
      throw const FormatException('The latest release must contain one APK.');
    }
    final downloadUrl = apkAssets.single['browser_download_url'];
    if (downloadUrl is! String) {
      throw const FormatException('APK download link is missing.');
    }
    final apkUri = Uri.tryParse(downloadUrl);
    if (apkUri == null ||
        apkUri.scheme != 'https' ||
        apkUri.host != 'github.com' ||
        !apkUri.path.startsWith('/jshmlnd/centsy/releases/download/')) {
      throw const FormatException('APK download link is invalid.');
    }

    return UpdateCheckResult(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      apkUri: apkUri,
      updateAvailable: _compareVersions(latestVersion, currentVersion) > 0,
    );
  }

  void close() => _client.close();
}

Future<String> _installedVersion() async =>
    (await PackageInfo.fromPlatform()).version;

String _normalizeVersion(String version) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+\d+)?$')
      .firstMatch(version);
  if (match == null) {
    throw FormatException('Unsupported app version: $version');
  }
  return '${match[1]}.${match[2]}.${match[3]}';
}

int _compareVersions(String left, String right) {
  final leftParts = left.split('.').map(int.parse).toList();
  final rightParts = right.split('.').map(int.parse).toList();
  for (var i = 0; i < leftParts.length; i++) {
    final comparison = leftParts[i].compareTo(rightParts[i]);
    if (comparison != 0) return comparison;
  }
  return 0;
}
