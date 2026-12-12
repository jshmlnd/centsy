import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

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
    Future<Directory> Function()? downloadDirectory,
  }) : _client = client ?? http.Client(),
       _currentVersion = currentVersion ?? _installedVersion,
       _downloadDirectory = downloadDirectory ?? getTemporaryDirectory;

  final http.Client _client;
  final Future<String> Function() _currentVersion;
  final Future<Directory> Function() _downloadDirectory;

  /// Saves the APK in the app's cache. A partial file is never left behind.
  Future<File> download(
    Uri uri, {
    void Function(double progress)? onProgress,
    bool Function()? cancelled,
  }) async {
    // "updates" is the only folder the Android file provider shares.
    final folder = Directory('${(await _downloadDirectory()).path}/updates');
    if (folder.existsSync()) folder.deleteSync(recursive: true);
    folder.createSync(recursive: true);
    final part = File('${folder.path}/centsy.apk.part');

    final response = await _client
        .send(http.Request('GET', uri))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}.', uri: uri);
    }
    final total = response.contentLength;
    var received = 0;
    final sink = part.openWrite();
    try {
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 30),
      )) {
        if (cancelled?.call() ?? false) {
          throw const HttpException('Download cancelled.');
        }
        sink.add(chunk);
        received += chunk.length;
        if (total != null && total > 0) onProgress?.call(received / total);
      }
      await sink.close();
      if (total != null && received != total) {
        throw const HttpException('The download was cut off.');
      }
    } catch (_) {
      await sink.close();
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
    return part.renameSync('${folder.path}/centsy.apk');
  }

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

/// Hands a downloaded APK to Android's installer, which asks the person first.
Future<void> installApk(String path) =>
    const MethodChannel('centsy/update').invokeMethod<void>('install', path);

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
