import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sonora_models.dart';

/// Legal offline Download Manager.
/// Only downloads tracks that are explicitly authorized for download:
///  - Audius tracks with `is_downloadable == true && !is_download_gated`
///  - Bundled studio tracks (already offline)
/// Never bypasses HTTP 403 or scrapes/rips YouTube streams.
class DownloadManager {
  static const _prefsKey = 'downloaded_tracks_v2';

  final Map<String, DownloadedTrackRecord> _downloads = {};
  final Map<String, double> _progress = {}; // 0.0..1.0 active downloads
  final Map<String, http.Client> _activeClients = {};
  void Function()? onChanged;

  List<DownloadedTrackRecord> get downloads {
    final list = _downloads.values.toList()
      ..sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return list;
  }

  Map<String, double> get activeProgress => Map.unmodifiable(_progress);

  bool isDownloaded(String trackId) => _downloads.containsKey(trackId);
  bool isDownloading(String trackId) => _progress.containsKey(trackId);
  DownloadedTrackRecord? getRecord(String trackId) => _downloads[trackId];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final e in list) {
        final rec = DownloadedTrackRecord.fromJson(e as Map<String, dynamic>);
        if (File(rec.localPath).existsSync()) {
          _downloads[rec.track.id] = rec;
        }
      }
      onChanged?.call();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_downloads.values.map((r) => r.toJson()).toList()),
    );
  }

  Future<Directory> _downloadsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/sonora_downloads');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  Future<DownloadedTrackRecord> startDownload(SonoraTrack track) async {
    if (track.isYouTube) {
      throw Exception('YouTube ToS prohibits downloading videos. Stream via the official player.');
    }
    if (!track.isAudius || !track.isDownloadable || track.downloadUrl == null) {
      throw Exception('Artist has not enabled direct download for this track.');
    }
    if (_downloads.containsKey(track.id)) {
      return _downloads[track.id]!;
    }
    if (_progress.containsKey(track.id)) {
      throw Exception('Already downloading...');
    }

    _progress[track.id] = 0.02;
    onChanged?.call();

    final client = http.Client();
    _activeClients[track.id] = client;
    File? tempFile;

    try {
      final req = http.Request('GET', Uri.parse(track.downloadUrl!));
      final resp = await client.send(req).timeout(const Duration(seconds: 30));

      if (resp.statusCode != 200 && resp.statusCode != 206) {
        throw Exception(
          resp.statusCode == 403
              ? 'Artist disabled direct download for this track.'
              : 'Download failed (HTTP ${resp.statusCode}).',
        );
      }

      final ct = (resp.headers['content-type'] ?? '').toLowerCase();
      if (ct.contains('json') || ct.contains('html')) {
        throw Exception('Server refused download authorization.');
      }

      final ext = _extFromContentType(ct);
      final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final dir = await _downloadsDir();
      final finalPath = '${dir.path}/$safeId.$ext';
      tempFile = File('$finalPath.part');
      final sink = tempFile.openWrite();

      final total = resp.contentLength ?? 0;
      int received = 0;
      int lastEmit = 0;

      await for (final chunk in resp.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          final p = (received / total).clamp(0.02, 0.99);
          // Throttle UI updates for silky 120fps scrolling
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastEmit > 120) {
            lastEmit = now;
            _progress[track.id] = p;
            onChanged?.call();
          }
        }
      }
      await sink.flush();
      await sink.close();

      if (received < 1024) {
        throw Exception('Downloaded file was empty.');
      }

      final finalFile = await tempFile.rename(finalPath);
      final offlineTrack = track.copyWith(
        sourceType: SonoraSourceType.localFile,
        localFilePath: finalFile.path,
      );
      final record = DownloadedTrackRecord(
        track: offlineTrack,
        localPath: finalFile.path,
        fileBytes: received,
        downloadedAt: DateTime.now().toIso8601String(),
      );
      _downloads[track.id] = record;
      await _persist();
      return record;
    } catch (e) {
      if (tempFile != null && tempFile.existsSync()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      _activeClients.remove(track.id)?.close();
      _progress.remove(track.id);
      onChanged?.call();
    }
  }

  void cancelDownload(String trackId) {
    _activeClients.remove(trackId)?.close();
    _progress.remove(trackId);
    onChanged?.call();
  }

  Future<void> deleteDownload(String trackId) async {
    final rec = _downloads.remove(trackId);
    if (rec != null) {
      final f = File(rec.localPath);
      if (f.existsSync()) {
        try {
          await f.delete();
        } catch (_) {}
      }
      await _persist();
      onChanged?.call();
    }
  }

  String _extFromContentType(String ct) {
    if (ct.contains('wav') || ct.contains('wave')) return 'wav';
    if (ct.contains('flac')) return 'flac';
    if (ct.contains('mp4') || ct.contains('m4a') || ct.contains('aac')) return 'm4a';
    if (ct.contains('ogg')) return 'ogg';
    return 'mp3';
  }
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
