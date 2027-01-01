import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';

class CacheCleanupResult {
  final int deletedFiles;
  final int freedBytes;

  const CacheCleanupResult({
    required this.deletedFiles,
    required this.freedBytes,
  });
}

class CacheCleanupService {
  final Future<Directory> Function()? _tempDirOverride;
  final Future<Directory> Function()? _appDirOverride;

  const CacheCleanupService({
    Future<Directory> Function()? tempDirOverride,
    Future<Directory> Function()? appDirOverride,
  })  : _tempDirOverride = tempDirOverride,
        _appDirOverride = appDirOverride;

  /// Menghapus berkas sementara di folder temporary aplikasi (ekspor, staging
  /// restore, cache picker) serta foto `product_*` yatim yang tidak lagi dipakai
  /// oleh barang aktif maupun avatar kasir.
  Future<CacheCleanupResult> clearCache({
    required AppDatabase db,
    String? activeAvatarPath,
  }) async {
    var deletedFiles = 0;
    var freedBytes = 0;

    // 1. Bersihkan isi direktori temporary.
    final tempDir =
        _tempDirOverride != null ? await _tempDirOverride() : await getTemporaryDirectory();
    if (await tempDir.exists()) {
      final tempResult = await _cleanDirectoryContents(tempDir);
      deletedFiles += tempResult.deletedFiles;
      freedBytes += tempResult.freedBytes;
    }

    // 2. Bersihkan foto product_* yatim di direktori dokumen aplikasi.
    final appDir = _appDirOverride != null
        ? await _appDirOverride()
        : await getApplicationDocumentsDirectory();
    if (await appDir.exists()) {
      final allBarang = await db.getAllBarang();
      final activePaths = <String>{
        for (final b in allBarang)
          if (b.gambarPath != null && b.gambarPath!.trim().isNotEmpty)
            p.normalize(b.gambarPath!.trim()),
        if (activeAvatarPath != null && activeAvatarPath.trim().isNotEmpty)
          p.normalize(activeAvatarPath.trim()),
      };

      await for (final entity in appDir.list(followLinks: false)) {
        if (entity is! File) continue;
        final baseName = p.basename(entity.path);
        if (!baseName.startsWith('product_')) continue;
        if (activePaths.contains(p.normalize(entity.path))) continue;

        try {
          final size = await entity.length();
          await entity.delete();
          deletedFiles++;
          freedBytes += size;
        } catch (_) {
          // Lewati file yang sedang terkunci tanpa menggagalkan pembersihan lain.
        }
      }
    }

    return CacheCleanupResult(
      deletedFiles: deletedFiles,
      freedBytes: freedBytes,
    );
  }

  Future<CacheCleanupResult> _cleanDirectoryContents(Directory dir) async {
    var deletedFiles = 0;
    var freedBytes = 0;

    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        try {
          final size = await entity.length();
          await entity.delete();
          deletedFiles++;
          freedBytes += size;
        } catch (_) {}
      } else if (entity is Directory) {
        final nested = await _cleanDirectoryContents(entity);
        deletedFiles += nested.deletedFiles;
        freedBytes += nested.freedBytes;
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    return CacheCleanupResult(
      deletedFiles: deletedFiles,
      freedBytes: freedBytes,
    );
  }
}

final cacheCleanupServiceProvider = Provider<CacheCleanupService>((ref) {
  return const CacheCleanupService();
});
