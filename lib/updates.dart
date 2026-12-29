import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

const appVersion = '0.4.4';
const appBuild = 8;
const updateKey = 'cFmvIwmrkPhMTzUmgq+yjunKh33X5MMz+lN/UeruDHM=';
const _repo = 'h0ng95/pocket-time';
const _maxArchive = 512 * 1024 * 1024;

List<int> _components(String version) {
  if (!RegExp(r'^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$')
      .hasMatch(version)) {
    throw const FormatException('Invalid release version');
  }
  return version.split('.').map(int.parse).toList();
}

bool newerVersion(String candidate, [String current = appVersion]) {
  final a = _components(candidate), b = _components(current);
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

class UpdateRelease {
  const UpdateRelease._(
    this.version,
    this.build,
    this.size,
    this.digest,
    this.macSize,
  );
  final String version, build, digest;
  final int size, macSize;
  String get installer => 'PocketTime-$version-windows-x64.exe';

  static Future<UpdateRelease> verify(
    String version,
    List<int> bytes, {
    String publicKey = updateKey,
  }) async {
    final envelope = jsonDecode(utf8.decode(bytes)) as Map;
    final data = base64Decode(envelope['data'] as String);
    final signature = Signature(
      base64Decode(envelope['signature'] as String),
      publicKey: SimplePublicKey(
        base64Decode(publicKey),
        type: KeyPairType.ed25519,
      ),
    );
    if (!await Ed25519().verify(data, signature: signature)) {
      throw const FormatException('Invalid release signature');
    }
    final metadata = jsonDecode(utf8.decode(data)) as Map;
    final size = metadata['size'] as int;
    final macSize = metadata['macSize'] as int;
    final digest = metadata['sha256'] as String;
    final build = metadata['build'] as String;
    if (metadata['version'] != version ||
        !newerVersion(version) ||
        !RegExp(r'^[1-9]\d{0,8}$').hasMatch(build) ||
        int.parse(build) <= appBuild ||
        size <= 0 ||
        size > _maxArchive ||
        macSize <= 0 ||
        macSize > _maxArchive ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('Unexpected release metadata');
    }
    return UpdateRelease._(version, build, size, digest, macSize);
  }

  Future<void> verifyInstaller(File file) async {
    if (await file.length() != size ||
        (await sha256.bind(file.openRead()).single).toString() != digest) {
      throw const FormatException('Installer did not match signed release');
    }
  }
}

Uri _asset(String version, String file) =>
    Uri.https('github.com', '/$_repo/releases/download/v$version/$file');

/// Use fixed project URLs only. Never execute a URL supplied by a release.
class GitHubUpdates {
  GitHubUpdates({this.clientFactory = HttpClient.new});
  final HttpClient Function() clientFactory;

  Future<T> _request<T>(
    Duration timeout,
    Future<T> Function(HttpClient) run,
  ) async {
    final client = clientFactory()
      ..connectionTimeout = const Duration(seconds: 5)
      ..userAgent = 'Pocket-Time/$appVersion';
    try {
      return await run(client).timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }

  Stream<List<int>> _read(HttpClient client, Uri url, int limit) async* {
    for (var i = 0; i <= 4; i++) {
      final req = await client.getUrl(url);
      req.followRedirects = false;
      final response = await req.close();
      if (response.isRedirect) {
        final target = url.resolve(
          response.headers.value(HttpHeaders.locationHeader)!,
        );
        if (target.scheme != 'https' ||
            target.userInfo.isNotEmpty ||
            target.port != 443 ||
            !const {
              'github.com',
              'release-assets.githubusercontent.com',
              'objects.githubusercontent.com',
            }.contains(target.host)) {
          throw const FormatException('Unexpected redirect');
        }
        url = target;
        await response.drain<void>();
        continue;
      }
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      if (response.contentLength > limit) {
        throw const FormatException('Response too large');
      }
      var received = 0;
      await for (final chunk in response.timeout(const Duration(seconds: 20))) {
        received += chunk.length;
        if (received > limit) throw const FormatException('Response too large');
        yield chunk;
      }
      return;
    }
    throw const FormatException('Too many redirects');
  }

  Future<Uint8List> _bytes(HttpClient client, Uri url, int limit) async {
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in _read(client, url, limit)) {
      buffer.add(chunk);
    }
    return buffer.takeBytes();
  }

  Future<UpdateRelease?> latest() => _request(const Duration(seconds: 10), (
    client,
  ) async {
    final uri = Uri.https('api.github.com', '/repos/$_repo/releases/latest');
    final release =
        jsonDecode(utf8.decode(await _bytes(client, uri, 512 * 1024))) as Map;
    if (release['draft'] != false || release['prerelease'] != false) {
      return null;
    }
    final tag = release['tag_name'] as String;
    if (!tag.startsWith('v')) {
      throw const FormatException('Expected a version tag');
    }
    final version = tag.substring(1);
    if (!newerVersion(version)) return null;
    final files = {
      for (final item in release['assets'] as List) item['name']: item['size'],
    };
    const manifest = 'PocketTime-update.json';
    if (!files.containsKey(manifest)) {
      throw const FormatException('Missing signed release');
    }
    final result = await UpdateRelease.verify(
      version,
      await _bytes(client, _asset(version, manifest), 8192),
    );
    if (Platform.isMacOS
        ? files['PocketTime-$version-macos.dmg'] != result.macSize ||
              !files.containsKey('appcast.xml')
        : files[result.installer] != result.size) {
      throw const FormatException('Incomplete release');
    }
    return result;
  });

  Future<File> download(
    UpdateRelease release,
    Directory folder,
    ValueChanged<int> progress,
  ) async {
    final target = File(path.join(folder.path, release.installer));
    await target.create(exclusive: true);
    await _request(const Duration(minutes: 15), (client) async {
      var received = 0;
      final stream = _read(
        client,
        _asset(release.version, release.installer),
        release.size,
      );
      await stream
          .map((bytes) {
            received += bytes.length;
            progress(100 * received ~/ release.size);
            return bytes;
          })
          .pipe(target.openWrite());
    });
    await release.verifyInstaller(target);
    return target;
  }
}

enum UpdateStatus {
  idle,
  checking,
  current,
  available,
  offline,
  invalid,
  backup,
  installing,
  failed,
  backupFailed,
}

/// The game clock drives this even with the window closed. Compare wall time
/// on wake and coalesce manual, startup and automatic checks.
class Updates extends ChangeNotifier {
  Updates(this.latest, {this.now = DateTime.now});
  final Future<UpdateRelease?> Function() latest;
  final DateTime Function() now;
  static const interval = Duration(hours: 6);
  DateTime? lastAttempt;
  UpdateRelease? release;
  UpdateStatus status = UpdateStatus.idle;
  bool get busy => status == UpdateStatus.checking || installing;
  bool get installing =>
      status == UpdateStatus.backup || status == UpdateStatus.installing;
  bool _disposed = false;
  int? progress;

  void _set(UpdateStatus next) {
    if (_disposed) return;
    status = next;
    notifyListeners();
  }

  Future<void> check({bool manual = false}) async {
    if (busy || _disposed) return;
    final time = now();
    final last = lastAttempt;
    if (!manual &&
        last != null &&
        !time.isBefore(last) &&
        time.difference(last) < interval) {
      return;
    }
    lastAttempt = time;
    _set(UpdateStatus.checking);
    try {
      release = await latest();
      _set(release == null ? UpdateStatus.current : UpdateStatus.available);
    } on FormatException {
      release = null;
      _set(UpdateStatus.invalid);
    } catch (_) {
      _set(UpdateStatus.offline);
    }
  }

  Future<void> install({
    required Future<void> Function() backup,
    required Future<void> Function(UpdateRelease, ValueChanged<int>) launch,
  }) async {
    final target = release;
    if (_disposed || busy || target == null) return;
    progress = null;
    _set(UpdateStatus.backup);
    try {
      await backup();
    } catch (_) {
      _set(UpdateStatus.backupFailed);
      return;
    }
    if (_disposed) return;
    _set(UpdateStatus.installing);
    try {
      await launch(target, reportProgress);
    } on FormatException {
      release = null;
      _set(UpdateStatus.invalid);
    } catch (_) {
      _set(UpdateStatus.failed);
    }
  }

  void reportProgress(int percent) {
    if (status != UpdateStatus.installing || progress == percent || _disposed) {
      return;
    }
    progress = percent;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
