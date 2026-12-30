import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';

enum BackupDelivery { save, share }

class DatabaseBackupException implements Exception {
  final String message;
  const DatabaseBackupException(this.message);

  @override
  String toString() => message;
}

class DatabaseBackupOutcome {
  final bool cancelled;
  final BackupDelivery delivery;
  final String fileName;
  final String? savedPath;
  final int fileSizeBytes;

  const DatabaseBackupOutcome._({
    required this.cancelled,
    required this.delivery,
    required this.fileName,
    required this.fileSizeBytes,
    this.savedPath,
  });

  factory DatabaseBackupOutcome.saved({
    required String fileName,
    required String path,
    required int fileSizeBytes,
  }) =>
      DatabaseBackupOutcome._(
        cancelled: false,
        delivery: BackupDelivery.save,
        fileName: fileName,
        savedPath: path,
        fileSizeBytes: fileSizeBytes,
      );

  factory DatabaseBackupOutcome.shared({
    required String fileName,
    required int fileSizeBytes,
  }) =>
      DatabaseBackupOutcome._(
        cancelled: false,
        delivery: BackupDelivery.share,
        fileName: fileName,
        fileSizeBytes: fileSizeBytes,
      );

  factory DatabaseBackupOutcome.cancelled({
    required BackupDelivery delivery,
    required String fileName,
  }) =>
      DatabaseBackupOutcome._(
        cancelled: true,
        delivery: delivery,
        fileName: fileName,
        fileSizeBytes: 0,
      );
}

class DatabaseBackupInspection {
  final String stagedFilePath;
  final String originalFileName;
  final int fileSizeBytes;
  final int schemaVersion;
  final int barangCount;
  final int transaksiCount;
  final int kategoriCount;

  const DatabaseBackupInspection({
    required this.stagedFilePath,
    required this.originalFileName,
    required this.fileSizeBytes,
    required this.schemaVersion,
    required this.barangCount,
    required this.transaksiCount,
    required this.kategoriCount,
  });
}

typedef SaveBackupFileFn = Future<String?> Function({
  required String fileName,
  required Uint8List bytes,
});

typedef PickBackupFileFn = Future<({String name, String? path, Uint8List? bytes})?>
    Function();

typedef ShareBackupFileFn = Future<void> Function({
  required String filePath,
  required String mimeType,
  required String subject,
  required String text,
});

class DatabaseBackupService {
  static const MethodChannel _shareChannel =
      MethodChannel('aplikasi_kasir/file_share');

  static const List<int> _sqliteMagicHeader = [
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66, // "SQLite f"
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00, // "ormat 3\0"
  ];

  static const Set<String> _requiredTables = {
    'barang',
    'kategori',
    'transaksi',
    'detail_transaksi',
  };

  final SaveBackupFileFn? _saveFileOverride;
  final PickBackupFileFn? _pickFileOverride;
  final ShareBackupFileFn? _shareFileOverride;
  final Future<Directory> Function()? _tempDirOverride;
  final Future<Directory> Function()? _dbDirOverride;

  const DatabaseBackupService({
    SaveBackupFileFn? saveFileOverride,
    PickBackupFileFn? pickFileOverride,
    ShareBackupFileFn? shareFileOverride,
    Future<Directory> Function()? tempDirOverride,
    Future<Directory> Function()? dbDirOverride,
  })  : _saveFileOverride = saveFileOverride,
        _pickFileOverride = pickFileOverride,
        _shareFileOverride = shareFileOverride,
        _tempDirOverride = tempDirOverride,
        _dbDirOverride = dbDirOverride;

  static String suggestedFileName([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return 'backup_kasir_$y-$m-${d}_$hh$mm.sqlite';
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  /// Membuat snapshot SQLite konsisten via `VACUUM INTO`, lalu simpan ke
  /// perangkat atau bagikan lewat Android native share sheet.
  Future<DatabaseBackupOutcome> createAndDeliverBackup({
    required AppDatabase db,
    required BackupDelivery delivery,
    DateTime? now,
  }) async {
    final fileName = suggestedFileName(now);
    final tempDir = await _resolveTempDir();
    final exportDir = Directory(p.join(tempDir.path, 'exports'));
    await _prepareCleanDirectory(exportDir);

    final stagedFile = File(p.join(exportDir.path, fileName));
    try {
      await db.exportBackupToFile(stagedFile.path);
    } catch (e) {
      throw DatabaseBackupException('Gagal membuat snapshot database: $e');
    }

    if (!await stagedFile.exists()) {
      throw const DatabaseBackupException('Berkas backup gagal dibuat.');
    }

    final bytes = await stagedFile.readAsBytes();
    final size = bytes.length;

    if (delivery == BackupDelivery.save) {
      final savedPath = await _saveFile(fileName: fileName, bytes: bytes);
      try {
        await stagedFile.delete();
      } catch (_) {}

      if (savedPath == null || savedPath.isEmpty) {
        return DatabaseBackupOutcome.cancelled(
          delivery: delivery,
          fileName: fileName,
        );
      }
      return DatabaseBackupOutcome.saved(
        fileName: fileName,
        path: savedPath,
        fileSizeBytes: size,
      );
    }

    await _shareFile(
      filePath: stagedFile.path,
      mimeType: 'application/octet-stream',
      subject: 'Backup Database Kasir Kulo',
      text: 'Backup database Kasir Kulo ($fileName · ${formatFileSize(size)})',
    );

    return DatabaseBackupOutcome.shared(
      fileName: fileName,
      fileSizeBytes: size,
    );
  }

  /// Membuka pemilih file, menyalin berkas ke ruang staging sementara, lalu
  /// memvalidasi integritas & struktur SQLite sebelum konfirmasi restore.
  Future<DatabaseBackupInspection?> pickAndInspectBackup() async {
    final picked = await _pickFile();
    if (picked == null) return null;

    final tempDir = await _resolveTempDir();
    final stagingDir = Directory(p.join(tempDir.path, 'restore_staging'));
    await _prepareCleanDirectory(stagingDir);

    final stagedFile = File(
      p.join(
        stagingDir.path,
        'candidate_${DateTime.now().millisecondsSinceEpoch}.sqlite',
      ),
    );

    if (picked.bytes != null && picked.bytes!.isNotEmpty) {
      await stagedFile.writeAsBytes(picked.bytes!, flush: true);
    } else if (picked.path != null && picked.path!.isNotEmpty) {
      final source = File(picked.path!);
      if (!await source.exists()) {
        throw const DatabaseBackupException(
          'Berkas backup tidak dapat dibaca dari perangkat.',
        );
      }
      await source.copy(stagedFile.path);
    } else {
      throw const DatabaseBackupException(
        'Berkas backup kosong atau gagal dibaca.',
      );
    }

    return inspectStagedFile(stagedFile, originalFileName: picked.name);
  }

  /// Memvalidasi file backup SQLite secara ketat (header, integrity_check,
  /// user_version, tabel wajib, dan jumlah data) pada salinan staging.
  Future<DatabaseBackupInspection> inspectStagedFile(
    File stagedFile, {
    String? originalFileName,
  }) async {
    final name = originalFileName ?? p.basename(stagedFile.path);

    if (!await stagedFile.exists()) {
      throw const DatabaseBackupException('Berkas backup tidak ditemukan.');
    }

    final size = await stagedFile.length();
    if (size < 100) {
      await _safeDelete(stagedFile);
      throw const DatabaseBackupException(
        'File yang dipilih bukan berkas database SQLite yang valid.',
      );
    }

    final header = await stagedFile.openRead(0, 68).fold<List<int>>(
      <int>[],
      (prev, chunk) => prev..addAll(chunk),
    );
    if (header.length < 68 || !_matchesMagicHeader(header)) {
      await _safeDelete(stagedFile);
      throw const DatabaseBackupException(
        'Format file tidak dikenali. Pilih berkas backup .sqlite dari Kasir Kulo.',
      );
    }

    // Baca SQLite `user_version` langsung dari offset 60..63 (big-endian int32)
    // sebelum membuka NativeDatabase agar ensureOpen tidak menimpa versi skema.
    final version = ByteData.sublistView(Uint8List.fromList(header))
        .getInt32(60, Endian.big);
    if (version <= 0) {
      await _safeDelete(stagedFile);
      throw const DatabaseBackupException(
        'Berkas SQLite ini bukan database aplikasi Kasir Kulo.',
      );
    }
    if (version > AppDatabase.currentSchemaVersion) {
      await _safeDelete(stagedFile);
      throw DatabaseBackupException(
        'Berkas backup berasal dari versi aplikasi yang lebih baru '
        '(skema v$version). Perbarui aplikasi terlebih dahulu.',
      );
    }

    final executor = NativeDatabase(stagedFile);
    try {
      await executor.ensureOpen(_ReadOnlyInspectorUser(version));

      final integrityRows =
          await executor.runSelect('PRAGMA integrity_check', const []);
      final integrityVal = integrityRows.isNotEmpty
          ? integrityRows.first.values.first?.toString().toLowerCase()
          : null;
      if (integrityVal != 'ok') {
        throw const DatabaseBackupException(
          'Berkas backup rusak (gagal pemeriksaan integritas SQLite).',
        );
      }

      final tableRows = await executor.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
        const [],
      );
      final tables = tableRows
          .map((row) => row['name']?.toString().toLowerCase() ?? '')
          .toSet();
      if (!_requiredTables.every(tables.contains)) {
        throw const DatabaseBackupException(
          'Struktur tabel tidak lengkap. Pastikan file berasal dari backup Kasir Kulo.',
        );
      }

      final barangCount = await _countTable(executor, 'barang');
      final transaksiCount = await _countTable(executor, 'transaksi');
      final kategoriCount = await _countTable(executor, 'kategori');

      return DatabaseBackupInspection(
        stagedFilePath: stagedFile.path,
        originalFileName: name,
        fileSizeBytes: size,
        schemaVersion: version,
        barangCount: barangCount,
        transaksiCount: transaksiCount,
        kategoriCount: kategoriCount,
      );
    } on DatabaseBackupException {
      await _safeDelete(stagedFile);
      rethrow;
    } catch (e) {
      await _safeDelete(stagedFile);
      throw DatabaseBackupException('Gagal membaca berkas backup: $e');
    } finally {
      await executor.close();
      await _deleteJournalSiblings(stagedFile);
    }
  }

  /// Menutup DB aktif, membuat safety snapshot, menimpa `pos_offline.sqlite`
  /// secara atomis, dan melakukan rollback otomatis jika terjadi kegagalan.
  Future<void> restoreFromInspection({
    required AppDatabase currentDb,
    required DatabaseBackupInspection inspection,
  }) async {
    final stagedFile = File(inspection.stagedFilePath);
    if (!await stagedFile.exists()) {
      throw const DatabaseBackupException(
        'File backup sementara sudah tidak tersedia. Silakan pilih file lagi.',
      );
    }

    final dbDir = _dbDirOverride != null ? await _dbDirOverride() : null;
    final liveFile = await AppDatabase.resolveDatabaseFile(directory: dbDir);
    final safetyBak = File('${liveFile.path}.bak');

    // 1. Buat safety snapshot sebelum menutup & menimpa database aktif.
    var hasSafetyBackup = false;
    try {
      await currentDb.exportBackupToFile(safetyBak.path);
      hasSafetyBackup = await safetyBak.exists();
    } catch (_) {
      if (await liveFile.exists()) {
        await liveFile.copy(safetyBak.path);
        hasSafetyBackup = true;
      }
    }

    // 2. Tutup koneksi database lama agar file bebas kunci.
    await currentDb.close();

    final incomingFile = File('${liveFile.path}.incoming');
    try {
      await liveFile.parent.create(recursive: true);
      await _deleteJournalSiblings(liveFile);
      await _safeDelete(incomingFile);

      await stagedFile.copy(incomingFile.path);
      await _safeDelete(liveFile);
      await incomingFile.rename(liveFile.path);

      await _safeDelete(safetyBak);
      await _safeDelete(stagedFile);
    } catch (e) {
      // Rollback otomatis ke safety snapshot bila proses timpa gagal.
      await _safeDelete(incomingFile);
      await _deleteJournalSiblings(liveFile);
      if (hasSafetyBackup && await safetyBak.exists()) {
        try {
          await _safeDelete(liveFile);
          await safetyBak.rename(liveFile.path);
        } catch (_) {}
      }
      throw DatabaseBackupException(
        'Gagal memulihkan database. Data sebelumnya telah dipertahankan. ($e)',
      );
    }
  }

  Future<void> discardStagedInspection(
    DatabaseBackupInspection inspection,
  ) async {
    await _safeDelete(File(inspection.stagedFilePath));
  }

  Future<Directory> _resolveTempDir() async {
    return _tempDirOverride != null
        ? _tempDirOverride()
        : getTemporaryDirectory();
  }

  Future<void> _prepareCleanDirectory(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
      return;
    }
    await for (final entity in dir.list()) {
      if (entity is File) {
        await _safeDelete(entity);
      }
    }
  }

  Future<String?> _saveFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (_saveFileOverride != null) {
      return _saveFileOverride(fileName: fileName, bytes: bytes);
    }

    final isMobile = Platform.isAndroid || Platform.isIOS;
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Simpan Backup Database',
      fileName: fileName,
      type: FileType.any,
      bytes: isMobile ? bytes : null,
    );

    if (savedPath != null && savedPath.isNotEmpty && !isMobile) {
      await File(savedPath).writeAsBytes(bytes, flush: true);
    }
    return savedPath;
  }

  Future<({String name, String? path, Uint8List? bytes})?> _pickFile() async {
    if (_pickFileOverride != null) {
      return _pickFileOverride();
    }

    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return null;
    final f = result.files.first;
    return (name: f.name, path: f.path, bytes: f.bytes);
  }

  Future<void> _shareFile({
    required String filePath,
    required String mimeType,
    required String subject,
    required String text,
  }) async {
    if (_shareFileOverride != null) {
      return _shareFileOverride(
        filePath: filePath,
        mimeType: mimeType,
        subject: subject,
        text: text,
      );
    }

    try {
      await _shareChannel.invokeMethod<void>('shareFile', {
        'filePath': filePath,
        'mimeType': mimeType,
        'subject': subject,
        'text': text,
      });
    } on PlatformException catch (e) {
      throw DatabaseBackupException(
        e.message ?? 'Gagal membuka menu bagikan perangkat.',
      );
    } on MissingPluginException {
      throw const DatabaseBackupException(
        'Fitur bagikan langsung hanya didukung pada perangkat Android.',
      );
    }
  }

  static bool _matchesMagicHeader(List<int> bytes) {
    for (var i = 0; i < _sqliteMagicHeader.length; i++) {
      if (bytes[i] != _sqliteMagicHeader[i]) return false;
    }
    return true;
  }

  static Future<int> _countTable(NativeDatabase executor, String table) async {
    final rows = await executor.runSelect('SELECT COUNT(*) AS c FROM $table', const []);
    if (rows.isEmpty) return 0;
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  static Future<void> _deleteJournalSiblings(File dbFile) async {
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      await _safeDelete(File('${dbFile.path}$suffix'));
    }
  }

  static Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}

class _ReadOnlyInspectorUser extends QueryExecutorUser {
  _ReadOnlyInspectorUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

final databaseBackupServiceProvider = Provider<DatabaseBackupService>((ref) {
  return const DatabaseBackupService();
});
