// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BarangTable extends Barang with TableInfo<$BarangTable, BarangData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BarangTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
      'nama', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 255),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _kategoriMeta =
      const VerificationMeta('kategori');
  @override
  late final GeneratedColumn<String> kategori = GeneratedColumn<String>(
      'kategori', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _hargaMeta = const VerificationMeta('harga');
  @override
  late final GeneratedColumn<int> harga = GeneratedColumn<int>(
      'harga', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _hargaModalMeta =
      const VerificationMeta('hargaModal');
  @override
  late final GeneratedColumn<int> hargaModal = GeneratedColumn<int>(
      'harga_modal', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _gambarPathMeta =
      const VerificationMeta('gambarPath');
  @override
  late final GeneratedColumn<String> gambarPath = GeneratedColumn<String>(
      'gambar_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _stokMeta = const VerificationMeta('stok');
  @override
  late final GeneratedColumn<int> stok = GeneratedColumn<int>(
      'stok', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _stokMinimalMeta =
      const VerificationMeta('stokMinimal');
  @override
  late final GeneratedColumn<int> stokMinimal = GeneratedColumn<int>(
      'stok_minimal', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(5));
  static const VerificationMeta _kelolaStokMeta =
      const VerificationMeta('kelolaStok');
  @override
  late final GeneratedColumn<bool> kelolaStok = GeneratedColumn<bool>(
      'kelola_stok', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("kelola_stok" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isSyncedMeta =
      const VerificationMeta('isSynced');
  @override
  late final GeneratedColumn<bool> isSynced = GeneratedColumn<bool>(
      'is_synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
      'sync_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        nama,
        kategori,
        harga,
        hargaModal,
        gambarPath,
        stok,
        stokMinimal,
        kelolaStok,
        isSynced,
        createdAt,
        updatedAt,
        syncId
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'barang';
  @override
  VerificationContext validateIntegrity(Insertable<BarangData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('nama')) {
      context.handle(
          _namaMeta, nama.isAcceptableOrUnknown(data['nama']!, _namaMeta));
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('kategori')) {
      context.handle(_kategoriMeta,
          kategori.isAcceptableOrUnknown(data['kategori']!, _kategoriMeta));
    } else if (isInserting) {
      context.missing(_kategoriMeta);
    }
    if (data.containsKey('harga')) {
      context.handle(
          _hargaMeta, harga.isAcceptableOrUnknown(data['harga']!, _hargaMeta));
    } else if (isInserting) {
      context.missing(_hargaMeta);
    }
    if (data.containsKey('harga_modal')) {
      context.handle(
          _hargaModalMeta,
          hargaModal.isAcceptableOrUnknown(
              data['harga_modal']!, _hargaModalMeta));
    }
    if (data.containsKey('gambar_path')) {
      context.handle(
          _gambarPathMeta,
          gambarPath.isAcceptableOrUnknown(
              data['gambar_path']!, _gambarPathMeta));
    }
    if (data.containsKey('stok')) {
      context.handle(
          _stokMeta, stok.isAcceptableOrUnknown(data['stok']!, _stokMeta));
    }
    if (data.containsKey('stok_minimal')) {
      context.handle(
          _stokMinimalMeta,
          stokMinimal.isAcceptableOrUnknown(
              data['stok_minimal']!, _stokMinimalMeta));
    }
    if (data.containsKey('kelola_stok')) {
      context.handle(
          _kelolaStokMeta,
          kelolaStok.isAcceptableOrUnknown(
              data['kelola_stok']!, _kelolaStokMeta));
    }
    if (data.containsKey('is_synced')) {
      context.handle(_isSyncedMeta,
          isSynced.isAcceptableOrUnknown(data['is_synced']!, _isSyncedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(_syncIdMeta,
          syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BarangData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BarangData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      nama: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}nama'])!,
      kategori: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kategori'])!,
      harga: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}harga'])!,
      hargaModal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}harga_modal']),
      gambarPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}gambar_path']),
      stok: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stok'])!,
      stokMinimal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stok_minimal'])!,
      kelolaStok: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}kelola_stok'])!,
      isSynced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_synced'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      syncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_id']),
    );
  }

  @override
  $BarangTable createAlias(String alias) {
    return $BarangTable(attachedDatabase, alias);
  }
}

class BarangData extends DataClass implements Insertable<BarangData> {
  final int id;
  final String nama;
  final String kategori;
  final int harga;
  final int? hargaModal;
  final String? gambarPath;
  final int stok;
  final int stokMinimal;
  final bool kelolaStok;
  final bool isSynced;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncId;
  const BarangData(
      {required this.id,
      required this.nama,
      required this.kategori,
      required this.harga,
      this.hargaModal,
      this.gambarPath,
      required this.stok,
      required this.stokMinimal,
      required this.kelolaStok,
      required this.isSynced,
      required this.createdAt,
      required this.updatedAt,
      this.syncId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['nama'] = Variable<String>(nama);
    map['kategori'] = Variable<String>(kategori);
    map['harga'] = Variable<int>(harga);
    if (!nullToAbsent || hargaModal != null) {
      map['harga_modal'] = Variable<int>(hargaModal);
    }
    if (!nullToAbsent || gambarPath != null) {
      map['gambar_path'] = Variable<String>(gambarPath);
    }
    map['stok'] = Variable<int>(stok);
    map['stok_minimal'] = Variable<int>(stokMinimal);
    map['kelola_stok'] = Variable<bool>(kelolaStok);
    map['is_synced'] = Variable<bool>(isSynced);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    return map;
  }

  BarangCompanion toCompanion(bool nullToAbsent) {
    return BarangCompanion(
      id: Value(id),
      nama: Value(nama),
      kategori: Value(kategori),
      harga: Value(harga),
      hargaModal: hargaModal == null && nullToAbsent
          ? const Value.absent()
          : Value(hargaModal),
      gambarPath: gambarPath == null && nullToAbsent
          ? const Value.absent()
          : Value(gambarPath),
      stok: Value(stok),
      stokMinimal: Value(stokMinimal),
      kelolaStok: Value(kelolaStok),
      isSynced: Value(isSynced),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncId:
          syncId == null && nullToAbsent ? const Value.absent() : Value(syncId),
    );
  }

  factory BarangData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BarangData(
      id: serializer.fromJson<int>(json['id']),
      nama: serializer.fromJson<String>(json['nama']),
      kategori: serializer.fromJson<String>(json['kategori']),
      harga: serializer.fromJson<int>(json['harga']),
      hargaModal: serializer.fromJson<int?>(json['hargaModal']),
      gambarPath: serializer.fromJson<String?>(json['gambarPath']),
      stok: serializer.fromJson<int>(json['stok']),
      stokMinimal: serializer.fromJson<int>(json['stokMinimal']),
      kelolaStok: serializer.fromJson<bool>(json['kelolaStok']),
      isSynced: serializer.fromJson<bool>(json['isSynced']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncId: serializer.fromJson<String?>(json['syncId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'nama': serializer.toJson<String>(nama),
      'kategori': serializer.toJson<String>(kategori),
      'harga': serializer.toJson<int>(harga),
      'hargaModal': serializer.toJson<int?>(hargaModal),
      'gambarPath': serializer.toJson<String?>(gambarPath),
      'stok': serializer.toJson<int>(stok),
      'stokMinimal': serializer.toJson<int>(stokMinimal),
      'kelolaStok': serializer.toJson<bool>(kelolaStok),
      'isSynced': serializer.toJson<bool>(isSynced),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncId': serializer.toJson<String?>(syncId),
    };
  }

  BarangData copyWith(
          {int? id,
          String? nama,
          String? kategori,
          int? harga,
          Value<int?> hargaModal = const Value.absent(),
          Value<String?> gambarPath = const Value.absent(),
          int? stok,
          int? stokMinimal,
          bool? kelolaStok,
          bool? isSynced,
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<String?> syncId = const Value.absent()}) =>
      BarangData(
        id: id ?? this.id,
        nama: nama ?? this.nama,
        kategori: kategori ?? this.kategori,
        harga: harga ?? this.harga,
        hargaModal: hargaModal.present ? hargaModal.value : this.hargaModal,
        gambarPath: gambarPath.present ? gambarPath.value : this.gambarPath,
        stok: stok ?? this.stok,
        stokMinimal: stokMinimal ?? this.stokMinimal,
        kelolaStok: kelolaStok ?? this.kelolaStok,
        isSynced: isSynced ?? this.isSynced,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        syncId: syncId.present ? syncId.value : this.syncId,
      );
  BarangData copyWithCompanion(BarangCompanion data) {
    return BarangData(
      id: data.id.present ? data.id.value : this.id,
      nama: data.nama.present ? data.nama.value : this.nama,
      kategori: data.kategori.present ? data.kategori.value : this.kategori,
      harga: data.harga.present ? data.harga.value : this.harga,
      hargaModal:
          data.hargaModal.present ? data.hargaModal.value : this.hargaModal,
      gambarPath:
          data.gambarPath.present ? data.gambarPath.value : this.gambarPath,
      stok: data.stok.present ? data.stok.value : this.stok,
      stokMinimal:
          data.stokMinimal.present ? data.stokMinimal.value : this.stokMinimal,
      kelolaStok:
          data.kelolaStok.present ? data.kelolaStok.value : this.kelolaStok,
      isSynced: data.isSynced.present ? data.isSynced.value : this.isSynced,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BarangData(')
          ..write('id: $id, ')
          ..write('nama: $nama, ')
          ..write('kategori: $kategori, ')
          ..write('harga: $harga, ')
          ..write('hargaModal: $hargaModal, ')
          ..write('gambarPath: $gambarPath, ')
          ..write('stok: $stok, ')
          ..write('stokMinimal: $stokMinimal, ')
          ..write('kelolaStok: $kelolaStok, ')
          ..write('isSynced: $isSynced, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      nama,
      kategori,
      harga,
      hargaModal,
      gambarPath,
      stok,
      stokMinimal,
      kelolaStok,
      isSynced,
      createdAt,
      updatedAt,
      syncId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BarangData &&
          other.id == this.id &&
          other.nama == this.nama &&
          other.kategori == this.kategori &&
          other.harga == this.harga &&
          other.hargaModal == this.hargaModal &&
          other.gambarPath == this.gambarPath &&
          other.stok == this.stok &&
          other.stokMinimal == this.stokMinimal &&
          other.kelolaStok == this.kelolaStok &&
          other.isSynced == this.isSynced &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncId == this.syncId);
}

class BarangCompanion extends UpdateCompanion<BarangData> {
  final Value<int> id;
  final Value<String> nama;
  final Value<String> kategori;
  final Value<int> harga;
  final Value<int?> hargaModal;
  final Value<String?> gambarPath;
  final Value<int> stok;
  final Value<int> stokMinimal;
  final Value<bool> kelolaStok;
  final Value<bool> isSynced;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> syncId;
  const BarangCompanion({
    this.id = const Value.absent(),
    this.nama = const Value.absent(),
    this.kategori = const Value.absent(),
    this.harga = const Value.absent(),
    this.hargaModal = const Value.absent(),
    this.gambarPath = const Value.absent(),
    this.stok = const Value.absent(),
    this.stokMinimal = const Value.absent(),
    this.kelolaStok = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
  });
  BarangCompanion.insert({
    this.id = const Value.absent(),
    required String nama,
    required String kategori,
    required int harga,
    this.hargaModal = const Value.absent(),
    this.gambarPath = const Value.absent(),
    this.stok = const Value.absent(),
    this.stokMinimal = const Value.absent(),
    this.kelolaStok = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
  })  : nama = Value(nama),
        kategori = Value(kategori),
        harga = Value(harga);
  static Insertable<BarangData> custom({
    Expression<int>? id,
    Expression<String>? nama,
    Expression<String>? kategori,
    Expression<int>? harga,
    Expression<int>? hargaModal,
    Expression<String>? gambarPath,
    Expression<int>? stok,
    Expression<int>? stokMinimal,
    Expression<bool>? kelolaStok,
    Expression<bool>? isSynced,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? syncId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nama != null) 'nama': nama,
      if (kategori != null) 'kategori': kategori,
      if (harga != null) 'harga': harga,
      if (hargaModal != null) 'harga_modal': hargaModal,
      if (gambarPath != null) 'gambar_path': gambarPath,
      if (stok != null) 'stok': stok,
      if (stokMinimal != null) 'stok_minimal': stokMinimal,
      if (kelolaStok != null) 'kelola_stok': kelolaStok,
      if (isSynced != null) 'is_synced': isSynced,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncId != null) 'sync_id': syncId,
    });
  }

  BarangCompanion copyWith(
      {Value<int>? id,
      Value<String>? nama,
      Value<String>? kategori,
      Value<int>? harga,
      Value<int?>? hargaModal,
      Value<String?>? gambarPath,
      Value<int>? stok,
      Value<int>? stokMinimal,
      Value<bool>? kelolaStok,
      Value<bool>? isSynced,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<String?>? syncId}) {
    return BarangCompanion(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      harga: harga ?? this.harga,
      hargaModal: hargaModal ?? this.hargaModal,
      gambarPath: gambarPath ?? this.gambarPath,
      stok: stok ?? this.stok,
      stokMinimal: stokMinimal ?? this.stokMinimal,
      kelolaStok: kelolaStok ?? this.kelolaStok,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncId: syncId ?? this.syncId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (kategori.present) {
      map['kategori'] = Variable<String>(kategori.value);
    }
    if (harga.present) {
      map['harga'] = Variable<int>(harga.value);
    }
    if (hargaModal.present) {
      map['harga_modal'] = Variable<int>(hargaModal.value);
    }
    if (gambarPath.present) {
      map['gambar_path'] = Variable<String>(gambarPath.value);
    }
    if (stok.present) {
      map['stok'] = Variable<int>(stok.value);
    }
    if (stokMinimal.present) {
      map['stok_minimal'] = Variable<int>(stokMinimal.value);
    }
    if (kelolaStok.present) {
      map['kelola_stok'] = Variable<bool>(kelolaStok.value);
    }
    if (isSynced.present) {
      map['is_synced'] = Variable<bool>(isSynced.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BarangCompanion(')
          ..write('id: $id, ')
          ..write('nama: $nama, ')
          ..write('kategori: $kategori, ')
          ..write('harga: $harga, ')
          ..write('hargaModal: $hargaModal, ')
          ..write('gambarPath: $gambarPath, ')
          ..write('stok: $stok, ')
          ..write('stokMinimal: $stokMinimal, ')
          ..write('kelolaStok: $kelolaStok, ')
          ..write('isSynced: $isSynced, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId')
          ..write(')'))
        .toString();
  }
}

class $TransaksiTable extends Transaksi
    with TableInfo<$TransaksiTable, TransaksiData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransaksiTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _totalHargaMeta =
      const VerificationMeta('totalHarga');
  @override
  late final GeneratedColumn<int> totalHarga = GeneratedColumn<int>(
      'total_harga', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _tanggalTransaksiMeta =
      const VerificationMeta('tanggalTransaksi');
  @override
  late final GeneratedColumn<DateTime> tanggalTransaksi =
      GeneratedColumn<DateTime>('tanggal_transaksi', aliasedName, false,
          type: DriftSqlType.dateTime,
          requiredDuringInsert: false,
          defaultValue: currentDateAndTime);
  static const VerificationMeta _isSyncedMeta =
      const VerificationMeta('isSynced');
  @override
  late final GeneratedColumn<bool> isSynced = GeneratedColumn<bool>(
      'is_synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _subtotalMeta =
      const VerificationMeta('subtotal');
  @override
  late final GeneratedColumn<int> subtotal = GeneratedColumn<int>(
      'subtotal', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _diskonMeta = const VerificationMeta('diskon');
  @override
  late final GeneratedColumn<int> diskon = GeneratedColumn<int>(
      'diskon', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _pajakMeta = const VerificationMeta('pajak');
  @override
  late final GeneratedColumn<int> pajak = GeneratedColumn<int>(
      'pajak', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _persentasePajakMeta =
      const VerificationMeta('persentasePajak');
  @override
  late final GeneratedColumn<double> persentasePajak = GeneratedColumn<double>(
      'persentase_pajak', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _metodePembayaranMeta =
      const VerificationMeta('metodePembayaran');
  @override
  late final GeneratedColumn<String> metodePembayaran = GeneratedColumn<String>(
      'metode_pembayaran', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nominalBayarMeta =
      const VerificationMeta('nominalBayar');
  @override
  late final GeneratedColumn<int> nominalBayar = GeneratedColumn<int>(
      'nominal_bayar', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _kembalianMeta =
      const VerificationMeta('kembalian');
  @override
  late final GeneratedColumn<int> kembalian = GeneratedColumn<int>(
      'kembalian', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _namaKasirMeta =
      const VerificationMeta('namaKasir');
  @override
  late final GeneratedColumn<String> namaKasir = GeneratedColumn<String>(
      'nama_kasir', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _catatanMeta =
      const VerificationMeta('catatan');
  @override
  late final GeneratedColumn<String> catatan = GeneratedColumn<String>(
      'catatan', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('selesai'));
  static const VerificationMeta _dibatalkanPadaMeta =
      const VerificationMeta('dibatalkanPada');
  @override
  late final GeneratedColumn<DateTime> dibatalkanPada =
      GeneratedColumn<DateTime>('dibatalkan_pada', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
      'sync_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        totalHarga,
        tanggalTransaksi,
        isSynced,
        subtotal,
        diskon,
        pajak,
        persentasePajak,
        metodePembayaran,
        nominalBayar,
        kembalian,
        namaKasir,
        catatan,
        status,
        dibatalkanPada,
        syncId,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaksi';
  @override
  VerificationContext validateIntegrity(Insertable<TransaksiData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('total_harga')) {
      context.handle(
          _totalHargaMeta,
          totalHarga.isAcceptableOrUnknown(
              data['total_harga']!, _totalHargaMeta));
    } else if (isInserting) {
      context.missing(_totalHargaMeta);
    }
    if (data.containsKey('tanggal_transaksi')) {
      context.handle(
          _tanggalTransaksiMeta,
          tanggalTransaksi.isAcceptableOrUnknown(
              data['tanggal_transaksi']!, _tanggalTransaksiMeta));
    }
    if (data.containsKey('is_synced')) {
      context.handle(_isSyncedMeta,
          isSynced.isAcceptableOrUnknown(data['is_synced']!, _isSyncedMeta));
    }
    if (data.containsKey('subtotal')) {
      context.handle(_subtotalMeta,
          subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta));
    }
    if (data.containsKey('diskon')) {
      context.handle(_diskonMeta,
          diskon.isAcceptableOrUnknown(data['diskon']!, _diskonMeta));
    }
    if (data.containsKey('pajak')) {
      context.handle(
          _pajakMeta, pajak.isAcceptableOrUnknown(data['pajak']!, _pajakMeta));
    }
    if (data.containsKey('persentase_pajak')) {
      context.handle(
          _persentasePajakMeta,
          persentasePajak.isAcceptableOrUnknown(
              data['persentase_pajak']!, _persentasePajakMeta));
    }
    if (data.containsKey('metode_pembayaran')) {
      context.handle(
          _metodePembayaranMeta,
          metodePembayaran.isAcceptableOrUnknown(
              data['metode_pembayaran']!, _metodePembayaranMeta));
    }
    if (data.containsKey('nominal_bayar')) {
      context.handle(
          _nominalBayarMeta,
          nominalBayar.isAcceptableOrUnknown(
              data['nominal_bayar']!, _nominalBayarMeta));
    }
    if (data.containsKey('kembalian')) {
      context.handle(_kembalianMeta,
          kembalian.isAcceptableOrUnknown(data['kembalian']!, _kembalianMeta));
    }
    if (data.containsKey('nama_kasir')) {
      context.handle(_namaKasirMeta,
          namaKasir.isAcceptableOrUnknown(data['nama_kasir']!, _namaKasirMeta));
    }
    if (data.containsKey('catatan')) {
      context.handle(_catatanMeta,
          catatan.isAcceptableOrUnknown(data['catatan']!, _catatanMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('dibatalkan_pada')) {
      context.handle(
          _dibatalkanPadaMeta,
          dibatalkanPada.isAcceptableOrUnknown(
              data['dibatalkan_pada']!, _dibatalkanPadaMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(_syncIdMeta,
          syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransaksiData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransaksiData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      totalHarga: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_harga'])!,
      tanggalTransaksi: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}tanggal_transaksi'])!,
      isSynced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_synced'])!,
      subtotal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subtotal']),
      diskon: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}diskon']),
      pajak: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pajak']),
      persentasePajak: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}persentase_pajak']),
      metodePembayaran: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}metode_pembayaran']),
      nominalBayar: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}nominal_bayar']),
      kembalian: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}kembalian']),
      namaKasir: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}nama_kasir']),
      catatan: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}catatan']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      dibatalkanPada: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}dibatalkan_pada']),
      syncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_id']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $TransaksiTable createAlias(String alias) {
    return $TransaksiTable(attachedDatabase, alias);
  }
}

class TransaksiData extends DataClass implements Insertable<TransaksiData> {
  final int id;
  final int totalHarga;
  final DateTime tanggalTransaksi;
  final bool isSynced;
  final int? subtotal;
  final int? diskon;
  final int? pajak;
  final double? persentasePajak;
  final String? metodePembayaran;
  final int? nominalBayar;
  final int? kembalian;
  final String? namaKasir;
  final String? catatan;
  final String status;
  final DateTime? dibatalkanPada;
  final String? syncId;
  final DateTime? updatedAt;
  const TransaksiData(
      {required this.id,
      required this.totalHarga,
      required this.tanggalTransaksi,
      required this.isSynced,
      this.subtotal,
      this.diskon,
      this.pajak,
      this.persentasePajak,
      this.metodePembayaran,
      this.nominalBayar,
      this.kembalian,
      this.namaKasir,
      this.catatan,
      required this.status,
      this.dibatalkanPada,
      this.syncId,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['total_harga'] = Variable<int>(totalHarga);
    map['tanggal_transaksi'] = Variable<DateTime>(tanggalTransaksi);
    map['is_synced'] = Variable<bool>(isSynced);
    if (!nullToAbsent || subtotal != null) {
      map['subtotal'] = Variable<int>(subtotal);
    }
    if (!nullToAbsent || diskon != null) {
      map['diskon'] = Variable<int>(diskon);
    }
    if (!nullToAbsent || pajak != null) {
      map['pajak'] = Variable<int>(pajak);
    }
    if (!nullToAbsent || persentasePajak != null) {
      map['persentase_pajak'] = Variable<double>(persentasePajak);
    }
    if (!nullToAbsent || metodePembayaran != null) {
      map['metode_pembayaran'] = Variable<String>(metodePembayaran);
    }
    if (!nullToAbsent || nominalBayar != null) {
      map['nominal_bayar'] = Variable<int>(nominalBayar);
    }
    if (!nullToAbsent || kembalian != null) {
      map['kembalian'] = Variable<int>(kembalian);
    }
    if (!nullToAbsent || namaKasir != null) {
      map['nama_kasir'] = Variable<String>(namaKasir);
    }
    if (!nullToAbsent || catatan != null) {
      map['catatan'] = Variable<String>(catatan);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || dibatalkanPada != null) {
      map['dibatalkan_pada'] = Variable<DateTime>(dibatalkanPada);
    }
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  TransaksiCompanion toCompanion(bool nullToAbsent) {
    return TransaksiCompanion(
      id: Value(id),
      totalHarga: Value(totalHarga),
      tanggalTransaksi: Value(tanggalTransaksi),
      isSynced: Value(isSynced),
      subtotal: subtotal == null && nullToAbsent
          ? const Value.absent()
          : Value(subtotal),
      diskon:
          diskon == null && nullToAbsent ? const Value.absent() : Value(diskon),
      pajak:
          pajak == null && nullToAbsent ? const Value.absent() : Value(pajak),
      persentasePajak: persentasePajak == null && nullToAbsent
          ? const Value.absent()
          : Value(persentasePajak),
      metodePembayaran: metodePembayaran == null && nullToAbsent
          ? const Value.absent()
          : Value(metodePembayaran),
      nominalBayar: nominalBayar == null && nullToAbsent
          ? const Value.absent()
          : Value(nominalBayar),
      kembalian: kembalian == null && nullToAbsent
          ? const Value.absent()
          : Value(kembalian),
      namaKasir: namaKasir == null && nullToAbsent
          ? const Value.absent()
          : Value(namaKasir),
      catatan: catatan == null && nullToAbsent
          ? const Value.absent()
          : Value(catatan),
      status: Value(status),
      dibatalkanPada: dibatalkanPada == null && nullToAbsent
          ? const Value.absent()
          : Value(dibatalkanPada),
      syncId:
          syncId == null && nullToAbsent ? const Value.absent() : Value(syncId),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory TransaksiData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransaksiData(
      id: serializer.fromJson<int>(json['id']),
      totalHarga: serializer.fromJson<int>(json['totalHarga']),
      tanggalTransaksi: serializer.fromJson<DateTime>(json['tanggalTransaksi']),
      isSynced: serializer.fromJson<bool>(json['isSynced']),
      subtotal: serializer.fromJson<int?>(json['subtotal']),
      diskon: serializer.fromJson<int?>(json['diskon']),
      pajak: serializer.fromJson<int?>(json['pajak']),
      persentasePajak: serializer.fromJson<double?>(json['persentasePajak']),
      metodePembayaran: serializer.fromJson<String?>(json['metodePembayaran']),
      nominalBayar: serializer.fromJson<int?>(json['nominalBayar']),
      kembalian: serializer.fromJson<int?>(json['kembalian']),
      namaKasir: serializer.fromJson<String?>(json['namaKasir']),
      catatan: serializer.fromJson<String?>(json['catatan']),
      status: serializer.fromJson<String>(json['status']),
      dibatalkanPada: serializer.fromJson<DateTime?>(json['dibatalkanPada']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'totalHarga': serializer.toJson<int>(totalHarga),
      'tanggalTransaksi': serializer.toJson<DateTime>(tanggalTransaksi),
      'isSynced': serializer.toJson<bool>(isSynced),
      'subtotal': serializer.toJson<int?>(subtotal),
      'diskon': serializer.toJson<int?>(diskon),
      'pajak': serializer.toJson<int?>(pajak),
      'persentasePajak': serializer.toJson<double?>(persentasePajak),
      'metodePembayaran': serializer.toJson<String?>(metodePembayaran),
      'nominalBayar': serializer.toJson<int?>(nominalBayar),
      'kembalian': serializer.toJson<int?>(kembalian),
      'namaKasir': serializer.toJson<String?>(namaKasir),
      'catatan': serializer.toJson<String?>(catatan),
      'status': serializer.toJson<String>(status),
      'dibatalkanPada': serializer.toJson<DateTime?>(dibatalkanPada),
      'syncId': serializer.toJson<String?>(syncId),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  TransaksiData copyWith(
          {int? id,
          int? totalHarga,
          DateTime? tanggalTransaksi,
          bool? isSynced,
          Value<int?> subtotal = const Value.absent(),
          Value<int?> diskon = const Value.absent(),
          Value<int?> pajak = const Value.absent(),
          Value<double?> persentasePajak = const Value.absent(),
          Value<String?> metodePembayaran = const Value.absent(),
          Value<int?> nominalBayar = const Value.absent(),
          Value<int?> kembalian = const Value.absent(),
          Value<String?> namaKasir = const Value.absent(),
          Value<String?> catatan = const Value.absent(),
          String? status,
          Value<DateTime?> dibatalkanPada = const Value.absent(),
          Value<String?> syncId = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      TransaksiData(
        id: id ?? this.id,
        totalHarga: totalHarga ?? this.totalHarga,
        tanggalTransaksi: tanggalTransaksi ?? this.tanggalTransaksi,
        isSynced: isSynced ?? this.isSynced,
        subtotal: subtotal.present ? subtotal.value : this.subtotal,
        diskon: diskon.present ? diskon.value : this.diskon,
        pajak: pajak.present ? pajak.value : this.pajak,
        persentasePajak: persentasePajak.present
            ? persentasePajak.value
            : this.persentasePajak,
        metodePembayaran: metodePembayaran.present
            ? metodePembayaran.value
            : this.metodePembayaran,
        nominalBayar:
            nominalBayar.present ? nominalBayar.value : this.nominalBayar,
        kembalian: kembalian.present ? kembalian.value : this.kembalian,
        namaKasir: namaKasir.present ? namaKasir.value : this.namaKasir,
        catatan: catatan.present ? catatan.value : this.catatan,
        status: status ?? this.status,
        dibatalkanPada:
            dibatalkanPada.present ? dibatalkanPada.value : this.dibatalkanPada,
        syncId: syncId.present ? syncId.value : this.syncId,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  TransaksiData copyWithCompanion(TransaksiCompanion data) {
    return TransaksiData(
      id: data.id.present ? data.id.value : this.id,
      totalHarga:
          data.totalHarga.present ? data.totalHarga.value : this.totalHarga,
      tanggalTransaksi: data.tanggalTransaksi.present
          ? data.tanggalTransaksi.value
          : this.tanggalTransaksi,
      isSynced: data.isSynced.present ? data.isSynced.value : this.isSynced,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      diskon: data.diskon.present ? data.diskon.value : this.diskon,
      pajak: data.pajak.present ? data.pajak.value : this.pajak,
      persentasePajak: data.persentasePajak.present
          ? data.persentasePajak.value
          : this.persentasePajak,
      metodePembayaran: data.metodePembayaran.present
          ? data.metodePembayaran.value
          : this.metodePembayaran,
      nominalBayar: data.nominalBayar.present
          ? data.nominalBayar.value
          : this.nominalBayar,
      kembalian: data.kembalian.present ? data.kembalian.value : this.kembalian,
      namaKasir: data.namaKasir.present ? data.namaKasir.value : this.namaKasir,
      catatan: data.catatan.present ? data.catatan.value : this.catatan,
      status: data.status.present ? data.status.value : this.status,
      dibatalkanPada: data.dibatalkanPada.present
          ? data.dibatalkanPada.value
          : this.dibatalkanPada,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransaksiData(')
          ..write('id: $id, ')
          ..write('totalHarga: $totalHarga, ')
          ..write('tanggalTransaksi: $tanggalTransaksi, ')
          ..write('isSynced: $isSynced, ')
          ..write('subtotal: $subtotal, ')
          ..write('diskon: $diskon, ')
          ..write('pajak: $pajak, ')
          ..write('persentasePajak: $persentasePajak, ')
          ..write('metodePembayaran: $metodePembayaran, ')
          ..write('nominalBayar: $nominalBayar, ')
          ..write('kembalian: $kembalian, ')
          ..write('namaKasir: $namaKasir, ')
          ..write('catatan: $catatan, ')
          ..write('status: $status, ')
          ..write('dibatalkanPada: $dibatalkanPada, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      totalHarga,
      tanggalTransaksi,
      isSynced,
      subtotal,
      diskon,
      pajak,
      persentasePajak,
      metodePembayaran,
      nominalBayar,
      kembalian,
      namaKasir,
      catatan,
      status,
      dibatalkanPada,
      syncId,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransaksiData &&
          other.id == this.id &&
          other.totalHarga == this.totalHarga &&
          other.tanggalTransaksi == this.tanggalTransaksi &&
          other.isSynced == this.isSynced &&
          other.subtotal == this.subtotal &&
          other.diskon == this.diskon &&
          other.pajak == this.pajak &&
          other.persentasePajak == this.persentasePajak &&
          other.metodePembayaran == this.metodePembayaran &&
          other.nominalBayar == this.nominalBayar &&
          other.kembalian == this.kembalian &&
          other.namaKasir == this.namaKasir &&
          other.catatan == this.catatan &&
          other.status == this.status &&
          other.dibatalkanPada == this.dibatalkanPada &&
          other.syncId == this.syncId &&
          other.updatedAt == this.updatedAt);
}

class TransaksiCompanion extends UpdateCompanion<TransaksiData> {
  final Value<int> id;
  final Value<int> totalHarga;
  final Value<DateTime> tanggalTransaksi;
  final Value<bool> isSynced;
  final Value<int?> subtotal;
  final Value<int?> diskon;
  final Value<int?> pajak;
  final Value<double?> persentasePajak;
  final Value<String?> metodePembayaran;
  final Value<int?> nominalBayar;
  final Value<int?> kembalian;
  final Value<String?> namaKasir;
  final Value<String?> catatan;
  final Value<String> status;
  final Value<DateTime?> dibatalkanPada;
  final Value<String?> syncId;
  final Value<DateTime?> updatedAt;
  const TransaksiCompanion({
    this.id = const Value.absent(),
    this.totalHarga = const Value.absent(),
    this.tanggalTransaksi = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.diskon = const Value.absent(),
    this.pajak = const Value.absent(),
    this.persentasePajak = const Value.absent(),
    this.metodePembayaran = const Value.absent(),
    this.nominalBayar = const Value.absent(),
    this.kembalian = const Value.absent(),
    this.namaKasir = const Value.absent(),
    this.catatan = const Value.absent(),
    this.status = const Value.absent(),
    this.dibatalkanPada = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TransaksiCompanion.insert({
    this.id = const Value.absent(),
    required int totalHarga,
    this.tanggalTransaksi = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.diskon = const Value.absent(),
    this.pajak = const Value.absent(),
    this.persentasePajak = const Value.absent(),
    this.metodePembayaran = const Value.absent(),
    this.nominalBayar = const Value.absent(),
    this.kembalian = const Value.absent(),
    this.namaKasir = const Value.absent(),
    this.catatan = const Value.absent(),
    this.status = const Value.absent(),
    this.dibatalkanPada = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : totalHarga = Value(totalHarga);
  static Insertable<TransaksiData> custom({
    Expression<int>? id,
    Expression<int>? totalHarga,
    Expression<DateTime>? tanggalTransaksi,
    Expression<bool>? isSynced,
    Expression<int>? subtotal,
    Expression<int>? diskon,
    Expression<int>? pajak,
    Expression<double>? persentasePajak,
    Expression<String>? metodePembayaran,
    Expression<int>? nominalBayar,
    Expression<int>? kembalian,
    Expression<String>? namaKasir,
    Expression<String>? catatan,
    Expression<String>? status,
    Expression<DateTime>? dibatalkanPada,
    Expression<String>? syncId,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (totalHarga != null) 'total_harga': totalHarga,
      if (tanggalTransaksi != null) 'tanggal_transaksi': tanggalTransaksi,
      if (isSynced != null) 'is_synced': isSynced,
      if (subtotal != null) 'subtotal': subtotal,
      if (diskon != null) 'diskon': diskon,
      if (pajak != null) 'pajak': pajak,
      if (persentasePajak != null) 'persentase_pajak': persentasePajak,
      if (metodePembayaran != null) 'metode_pembayaran': metodePembayaran,
      if (nominalBayar != null) 'nominal_bayar': nominalBayar,
      if (kembalian != null) 'kembalian': kembalian,
      if (namaKasir != null) 'nama_kasir': namaKasir,
      if (catatan != null) 'catatan': catatan,
      if (status != null) 'status': status,
      if (dibatalkanPada != null) 'dibatalkan_pada': dibatalkanPada,
      if (syncId != null) 'sync_id': syncId,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TransaksiCompanion copyWith(
      {Value<int>? id,
      Value<int>? totalHarga,
      Value<DateTime>? tanggalTransaksi,
      Value<bool>? isSynced,
      Value<int?>? subtotal,
      Value<int?>? diskon,
      Value<int?>? pajak,
      Value<double?>? persentasePajak,
      Value<String?>? metodePembayaran,
      Value<int?>? nominalBayar,
      Value<int?>? kembalian,
      Value<String?>? namaKasir,
      Value<String?>? catatan,
      Value<String>? status,
      Value<DateTime?>? dibatalkanPada,
      Value<String?>? syncId,
      Value<DateTime?>? updatedAt}) {
    return TransaksiCompanion(
      id: id ?? this.id,
      totalHarga: totalHarga ?? this.totalHarga,
      tanggalTransaksi: tanggalTransaksi ?? this.tanggalTransaksi,
      isSynced: isSynced ?? this.isSynced,
      subtotal: subtotal ?? this.subtotal,
      diskon: diskon ?? this.diskon,
      pajak: pajak ?? this.pajak,
      persentasePajak: persentasePajak ?? this.persentasePajak,
      metodePembayaran: metodePembayaran ?? this.metodePembayaran,
      nominalBayar: nominalBayar ?? this.nominalBayar,
      kembalian: kembalian ?? this.kembalian,
      namaKasir: namaKasir ?? this.namaKasir,
      catatan: catatan ?? this.catatan,
      status: status ?? this.status,
      dibatalkanPada: dibatalkanPada ?? this.dibatalkanPada,
      syncId: syncId ?? this.syncId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (totalHarga.present) {
      map['total_harga'] = Variable<int>(totalHarga.value);
    }
    if (tanggalTransaksi.present) {
      map['tanggal_transaksi'] = Variable<DateTime>(tanggalTransaksi.value);
    }
    if (isSynced.present) {
      map['is_synced'] = Variable<bool>(isSynced.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<int>(subtotal.value);
    }
    if (diskon.present) {
      map['diskon'] = Variable<int>(diskon.value);
    }
    if (pajak.present) {
      map['pajak'] = Variable<int>(pajak.value);
    }
    if (persentasePajak.present) {
      map['persentase_pajak'] = Variable<double>(persentasePajak.value);
    }
    if (metodePembayaran.present) {
      map['metode_pembayaran'] = Variable<String>(metodePembayaran.value);
    }
    if (nominalBayar.present) {
      map['nominal_bayar'] = Variable<int>(nominalBayar.value);
    }
    if (kembalian.present) {
      map['kembalian'] = Variable<int>(kembalian.value);
    }
    if (namaKasir.present) {
      map['nama_kasir'] = Variable<String>(namaKasir.value);
    }
    if (catatan.present) {
      map['catatan'] = Variable<String>(catatan.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (dibatalkanPada.present) {
      map['dibatalkan_pada'] = Variable<DateTime>(dibatalkanPada.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransaksiCompanion(')
          ..write('id: $id, ')
          ..write('totalHarga: $totalHarga, ')
          ..write('tanggalTransaksi: $tanggalTransaksi, ')
          ..write('isSynced: $isSynced, ')
          ..write('subtotal: $subtotal, ')
          ..write('diskon: $diskon, ')
          ..write('pajak: $pajak, ')
          ..write('persentasePajak: $persentasePajak, ')
          ..write('metodePembayaran: $metodePembayaran, ')
          ..write('nominalBayar: $nominalBayar, ')
          ..write('kembalian: $kembalian, ')
          ..write('namaKasir: $namaKasir, ')
          ..write('catatan: $catatan, ')
          ..write('status: $status, ')
          ..write('dibatalkanPada: $dibatalkanPada, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DetailTransaksiTable extends DetailTransaksi
    with TableInfo<$DetailTransaksiTable, DetailTransaksiData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DetailTransaksiTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _idTransaksiMeta =
      const VerificationMeta('idTransaksi');
  @override
  late final GeneratedColumn<int> idTransaksi = GeneratedColumn<int>(
      'id_transaksi', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES transaksi (id)'));
  static const VerificationMeta _idBarangMeta =
      const VerificationMeta('idBarang');
  @override
  late final GeneratedColumn<int> idBarang = GeneratedColumn<int>(
      'id_barang', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _namaBarangMeta =
      const VerificationMeta('namaBarang');
  @override
  late final GeneratedColumn<String> namaBarang = GeneratedColumn<String>(
      'nama_barang', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kuantitasMeta =
      const VerificationMeta('kuantitas');
  @override
  late final GeneratedColumn<int> kuantitas = GeneratedColumn<int>(
      'kuantitas', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _hargaSatuanMeta =
      const VerificationMeta('hargaSatuan');
  @override
  late final GeneratedColumn<int> hargaSatuan = GeneratedColumn<int>(
      'harga_satuan', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _hargaModalMeta =
      const VerificationMeta('hargaModal');
  @override
  late final GeneratedColumn<int> hargaModal = GeneratedColumn<int>(
      'harga_modal', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _subtotalMeta =
      const VerificationMeta('subtotal');
  @override
  late final GeneratedColumn<int> subtotal = GeneratedColumn<int>(
      'subtotal', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        idTransaksi,
        idBarang,
        namaBarang,
        kuantitas,
        hargaSatuan,
        hargaModal,
        subtotal
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'detail_transaksi';
  @override
  VerificationContext validateIntegrity(
      Insertable<DetailTransaksiData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('id_transaksi')) {
      context.handle(
          _idTransaksiMeta,
          idTransaksi.isAcceptableOrUnknown(
              data['id_transaksi']!, _idTransaksiMeta));
    } else if (isInserting) {
      context.missing(_idTransaksiMeta);
    }
    if (data.containsKey('id_barang')) {
      context.handle(_idBarangMeta,
          idBarang.isAcceptableOrUnknown(data['id_barang']!, _idBarangMeta));
    } else if (isInserting) {
      context.missing(_idBarangMeta);
    }
    if (data.containsKey('nama_barang')) {
      context.handle(
          _namaBarangMeta,
          namaBarang.isAcceptableOrUnknown(
              data['nama_barang']!, _namaBarangMeta));
    }
    if (data.containsKey('kuantitas')) {
      context.handle(_kuantitasMeta,
          kuantitas.isAcceptableOrUnknown(data['kuantitas']!, _kuantitasMeta));
    } else if (isInserting) {
      context.missing(_kuantitasMeta);
    }
    if (data.containsKey('harga_satuan')) {
      context.handle(
          _hargaSatuanMeta,
          hargaSatuan.isAcceptableOrUnknown(
              data['harga_satuan']!, _hargaSatuanMeta));
    } else if (isInserting) {
      context.missing(_hargaSatuanMeta);
    }
    if (data.containsKey('harga_modal')) {
      context.handle(
          _hargaModalMeta,
          hargaModal.isAcceptableOrUnknown(
              data['harga_modal']!, _hargaModalMeta));
    }
    if (data.containsKey('subtotal')) {
      context.handle(_subtotalMeta,
          subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta));
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DetailTransaksiData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DetailTransaksiData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      idTransaksi: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id_transaksi'])!,
      idBarang: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id_barang'])!,
      namaBarang: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}nama_barang']),
      kuantitas: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}kuantitas'])!,
      hargaSatuan: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}harga_satuan'])!,
      hargaModal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}harga_modal']),
      subtotal: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subtotal'])!,
    );
  }

  @override
  $DetailTransaksiTable createAlias(String alias) {
    return $DetailTransaksiTable(attachedDatabase, alias);
  }
}

class DetailTransaksiData extends DataClass
    implements Insertable<DetailTransaksiData> {
  final int id;
  final int idTransaksi;
  final int idBarang;
  final String? namaBarang;
  final int kuantitas;
  final int hargaSatuan;
  final int? hargaModal;
  final int subtotal;
  const DetailTransaksiData(
      {required this.id,
      required this.idTransaksi,
      required this.idBarang,
      this.namaBarang,
      required this.kuantitas,
      required this.hargaSatuan,
      this.hargaModal,
      required this.subtotal});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['id_transaksi'] = Variable<int>(idTransaksi);
    map['id_barang'] = Variable<int>(idBarang);
    if (!nullToAbsent || namaBarang != null) {
      map['nama_barang'] = Variable<String>(namaBarang);
    }
    map['kuantitas'] = Variable<int>(kuantitas);
    map['harga_satuan'] = Variable<int>(hargaSatuan);
    if (!nullToAbsent || hargaModal != null) {
      map['harga_modal'] = Variable<int>(hargaModal);
    }
    map['subtotal'] = Variable<int>(subtotal);
    return map;
  }

  DetailTransaksiCompanion toCompanion(bool nullToAbsent) {
    return DetailTransaksiCompanion(
      id: Value(id),
      idTransaksi: Value(idTransaksi),
      idBarang: Value(idBarang),
      namaBarang: namaBarang == null && nullToAbsent
          ? const Value.absent()
          : Value(namaBarang),
      kuantitas: Value(kuantitas),
      hargaSatuan: Value(hargaSatuan),
      hargaModal: hargaModal == null && nullToAbsent
          ? const Value.absent()
          : Value(hargaModal),
      subtotal: Value(subtotal),
    );
  }

  factory DetailTransaksiData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DetailTransaksiData(
      id: serializer.fromJson<int>(json['id']),
      idTransaksi: serializer.fromJson<int>(json['idTransaksi']),
      idBarang: serializer.fromJson<int>(json['idBarang']),
      namaBarang: serializer.fromJson<String?>(json['namaBarang']),
      kuantitas: serializer.fromJson<int>(json['kuantitas']),
      hargaSatuan: serializer.fromJson<int>(json['hargaSatuan']),
      hargaModal: serializer.fromJson<int?>(json['hargaModal']),
      subtotal: serializer.fromJson<int>(json['subtotal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'idTransaksi': serializer.toJson<int>(idTransaksi),
      'idBarang': serializer.toJson<int>(idBarang),
      'namaBarang': serializer.toJson<String?>(namaBarang),
      'kuantitas': serializer.toJson<int>(kuantitas),
      'hargaSatuan': serializer.toJson<int>(hargaSatuan),
      'hargaModal': serializer.toJson<int?>(hargaModal),
      'subtotal': serializer.toJson<int>(subtotal),
    };
  }

  DetailTransaksiData copyWith(
          {int? id,
          int? idTransaksi,
          int? idBarang,
          Value<String?> namaBarang = const Value.absent(),
          int? kuantitas,
          int? hargaSatuan,
          Value<int?> hargaModal = const Value.absent(),
          int? subtotal}) =>
      DetailTransaksiData(
        id: id ?? this.id,
        idTransaksi: idTransaksi ?? this.idTransaksi,
        idBarang: idBarang ?? this.idBarang,
        namaBarang: namaBarang.present ? namaBarang.value : this.namaBarang,
        kuantitas: kuantitas ?? this.kuantitas,
        hargaSatuan: hargaSatuan ?? this.hargaSatuan,
        hargaModal: hargaModal.present ? hargaModal.value : this.hargaModal,
        subtotal: subtotal ?? this.subtotal,
      );
  DetailTransaksiData copyWithCompanion(DetailTransaksiCompanion data) {
    return DetailTransaksiData(
      id: data.id.present ? data.id.value : this.id,
      idTransaksi:
          data.idTransaksi.present ? data.idTransaksi.value : this.idTransaksi,
      idBarang: data.idBarang.present ? data.idBarang.value : this.idBarang,
      namaBarang:
          data.namaBarang.present ? data.namaBarang.value : this.namaBarang,
      kuantitas: data.kuantitas.present ? data.kuantitas.value : this.kuantitas,
      hargaSatuan:
          data.hargaSatuan.present ? data.hargaSatuan.value : this.hargaSatuan,
      hargaModal:
          data.hargaModal.present ? data.hargaModal.value : this.hargaModal,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DetailTransaksiData(')
          ..write('id: $id, ')
          ..write('idTransaksi: $idTransaksi, ')
          ..write('idBarang: $idBarang, ')
          ..write('namaBarang: $namaBarang, ')
          ..write('kuantitas: $kuantitas, ')
          ..write('hargaSatuan: $hargaSatuan, ')
          ..write('hargaModal: $hargaModal, ')
          ..write('subtotal: $subtotal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, idTransaksi, idBarang, namaBarang,
      kuantitas, hargaSatuan, hargaModal, subtotal);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DetailTransaksiData &&
          other.id == this.id &&
          other.idTransaksi == this.idTransaksi &&
          other.idBarang == this.idBarang &&
          other.namaBarang == this.namaBarang &&
          other.kuantitas == this.kuantitas &&
          other.hargaSatuan == this.hargaSatuan &&
          other.hargaModal == this.hargaModal &&
          other.subtotal == this.subtotal);
}

class DetailTransaksiCompanion extends UpdateCompanion<DetailTransaksiData> {
  final Value<int> id;
  final Value<int> idTransaksi;
  final Value<int> idBarang;
  final Value<String?> namaBarang;
  final Value<int> kuantitas;
  final Value<int> hargaSatuan;
  final Value<int?> hargaModal;
  final Value<int> subtotal;
  const DetailTransaksiCompanion({
    this.id = const Value.absent(),
    this.idTransaksi = const Value.absent(),
    this.idBarang = const Value.absent(),
    this.namaBarang = const Value.absent(),
    this.kuantitas = const Value.absent(),
    this.hargaSatuan = const Value.absent(),
    this.hargaModal = const Value.absent(),
    this.subtotal = const Value.absent(),
  });
  DetailTransaksiCompanion.insert({
    this.id = const Value.absent(),
    required int idTransaksi,
    required int idBarang,
    this.namaBarang = const Value.absent(),
    required int kuantitas,
    required int hargaSatuan,
    this.hargaModal = const Value.absent(),
    required int subtotal,
  })  : idTransaksi = Value(idTransaksi),
        idBarang = Value(idBarang),
        kuantitas = Value(kuantitas),
        hargaSatuan = Value(hargaSatuan),
        subtotal = Value(subtotal);
  static Insertable<DetailTransaksiData> custom({
    Expression<int>? id,
    Expression<int>? idTransaksi,
    Expression<int>? idBarang,
    Expression<String>? namaBarang,
    Expression<int>? kuantitas,
    Expression<int>? hargaSatuan,
    Expression<int>? hargaModal,
    Expression<int>? subtotal,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (idTransaksi != null) 'id_transaksi': idTransaksi,
      if (idBarang != null) 'id_barang': idBarang,
      if (namaBarang != null) 'nama_barang': namaBarang,
      if (kuantitas != null) 'kuantitas': kuantitas,
      if (hargaSatuan != null) 'harga_satuan': hargaSatuan,
      if (hargaModal != null) 'harga_modal': hargaModal,
      if (subtotal != null) 'subtotal': subtotal,
    });
  }

  DetailTransaksiCompanion copyWith(
      {Value<int>? id,
      Value<int>? idTransaksi,
      Value<int>? idBarang,
      Value<String?>? namaBarang,
      Value<int>? kuantitas,
      Value<int>? hargaSatuan,
      Value<int?>? hargaModal,
      Value<int>? subtotal}) {
    return DetailTransaksiCompanion(
      id: id ?? this.id,
      idTransaksi: idTransaksi ?? this.idTransaksi,
      idBarang: idBarang ?? this.idBarang,
      namaBarang: namaBarang ?? this.namaBarang,
      kuantitas: kuantitas ?? this.kuantitas,
      hargaSatuan: hargaSatuan ?? this.hargaSatuan,
      hargaModal: hargaModal ?? this.hargaModal,
      subtotal: subtotal ?? this.subtotal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (idTransaksi.present) {
      map['id_transaksi'] = Variable<int>(idTransaksi.value);
    }
    if (idBarang.present) {
      map['id_barang'] = Variable<int>(idBarang.value);
    }
    if (namaBarang.present) {
      map['nama_barang'] = Variable<String>(namaBarang.value);
    }
    if (kuantitas.present) {
      map['kuantitas'] = Variable<int>(kuantitas.value);
    }
    if (hargaSatuan.present) {
      map['harga_satuan'] = Variable<int>(hargaSatuan.value);
    }
    if (hargaModal.present) {
      map['harga_modal'] = Variable<int>(hargaModal.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<int>(subtotal.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DetailTransaksiCompanion(')
          ..write('id: $id, ')
          ..write('idTransaksi: $idTransaksi, ')
          ..write('idBarang: $idBarang, ')
          ..write('namaBarang: $namaBarang, ')
          ..write('kuantitas: $kuantitas, ')
          ..write('hargaSatuan: $hargaSatuan, ')
          ..write('hargaModal: $hargaModal, ')
          ..write('subtotal: $subtotal')
          ..write(')'))
        .toString();
  }
}

class $KategoriTable extends Kategori
    with TableInfo<$KategoriTable, KategoriData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KategoriTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
      'nama', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
      'sync_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [id, nama, syncId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kategori';
  @override
  VerificationContext validateIntegrity(Insertable<KategoriData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('nama')) {
      context.handle(
          _namaMeta, nama.isAcceptableOrUnknown(data['nama']!, _namaMeta));
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(_syncIdMeta,
          syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KategoriData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KategoriData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      nama: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}nama'])!,
      syncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_id']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $KategoriTable createAlias(String alias) {
    return $KategoriTable(attachedDatabase, alias);
  }
}

class KategoriData extends DataClass implements Insertable<KategoriData> {
  final int id;
  final String nama;
  final String? syncId;
  final DateTime? updatedAt;
  const KategoriData(
      {required this.id, required this.nama, this.syncId, this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['nama'] = Variable<String>(nama);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  KategoriCompanion toCompanion(bool nullToAbsent) {
    return KategoriCompanion(
      id: Value(id),
      nama: Value(nama),
      syncId:
          syncId == null && nullToAbsent ? const Value.absent() : Value(syncId),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory KategoriData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KategoriData(
      id: serializer.fromJson<int>(json['id']),
      nama: serializer.fromJson<String>(json['nama']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'nama': serializer.toJson<String>(nama),
      'syncId': serializer.toJson<String?>(syncId),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  KategoriData copyWith(
          {int? id,
          String? nama,
          Value<String?> syncId = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      KategoriData(
        id: id ?? this.id,
        nama: nama ?? this.nama,
        syncId: syncId.present ? syncId.value : this.syncId,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  KategoriData copyWithCompanion(KategoriCompanion data) {
    return KategoriData(
      id: data.id.present ? data.id.value : this.id,
      nama: data.nama.present ? data.nama.value : this.nama,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KategoriData(')
          ..write('id: $id, ')
          ..write('nama: $nama, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nama, syncId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KategoriData &&
          other.id == this.id &&
          other.nama == this.nama &&
          other.syncId == this.syncId &&
          other.updatedAt == this.updatedAt);
}

class KategoriCompanion extends UpdateCompanion<KategoriData> {
  final Value<int> id;
  final Value<String> nama;
  final Value<String?> syncId;
  final Value<DateTime?> updatedAt;
  const KategoriCompanion({
    this.id = const Value.absent(),
    this.nama = const Value.absent(),
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  KategoriCompanion.insert({
    this.id = const Value.absent(),
    required String nama,
    this.syncId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : nama = Value(nama);
  static Insertable<KategoriData> custom({
    Expression<int>? id,
    Expression<String>? nama,
    Expression<String>? syncId,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nama != null) 'nama': nama,
      if (syncId != null) 'sync_id': syncId,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  KategoriCompanion copyWith(
      {Value<int>? id,
      Value<String>? nama,
      Value<String?>? syncId,
      Value<DateTime?>? updatedAt}) {
    return KategoriCompanion(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      syncId: syncId ?? this.syncId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KategoriCompanion(')
          ..write('id: $id, ')
          ..write('nama: $nama, ')
          ..write('syncId: $syncId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DeletedBarangTable extends DeletedBarang
    with TableInfo<$DeletedBarangTable, DeletedBarangData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeletedBarangTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _barangIdMeta =
      const VerificationMeta('barangId');
  @override
  late final GeneratedColumn<int> barangId = GeneratedColumn<int>(
      'barang_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
      'sync_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [id, barangId, syncId, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'deleted_barang';
  @override
  VerificationContext validateIntegrity(Insertable<DeletedBarangData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('barang_id')) {
      context.handle(_barangIdMeta,
          barangId.isAcceptableOrUnknown(data['barang_id']!, _barangIdMeta));
    } else if (isInserting) {
      context.missing(_barangIdMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(_syncIdMeta,
          syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeletedBarangData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeletedBarangData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      barangId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}barang_id'])!,
      syncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_id']),
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at'])!,
    );
  }

  @override
  $DeletedBarangTable createAlias(String alias) {
    return $DeletedBarangTable(attachedDatabase, alias);
  }
}

class DeletedBarangData extends DataClass
    implements Insertable<DeletedBarangData> {
  final int id;
  final int barangId;
  final String? syncId;
  final DateTime deletedAt;
  const DeletedBarangData(
      {required this.id,
      required this.barangId,
      this.syncId,
      required this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['barang_id'] = Variable<int>(barangId);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    return map;
  }

  DeletedBarangCompanion toCompanion(bool nullToAbsent) {
    return DeletedBarangCompanion(
      id: Value(id),
      barangId: Value(barangId),
      syncId:
          syncId == null && nullToAbsent ? const Value.absent() : Value(syncId),
      deletedAt: Value(deletedAt),
    );
  }

  factory DeletedBarangData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeletedBarangData(
      id: serializer.fromJson<int>(json['id']),
      barangId: serializer.fromJson<int>(json['barangId']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'barangId': serializer.toJson<int>(barangId),
      'syncId': serializer.toJson<String?>(syncId),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
    };
  }

  DeletedBarangData copyWith(
          {int? id,
          int? barangId,
          Value<String?> syncId = const Value.absent(),
          DateTime? deletedAt}) =>
      DeletedBarangData(
        id: id ?? this.id,
        barangId: barangId ?? this.barangId,
        syncId: syncId.present ? syncId.value : this.syncId,
        deletedAt: deletedAt ?? this.deletedAt,
      );
  DeletedBarangData copyWithCompanion(DeletedBarangCompanion data) {
    return DeletedBarangData(
      id: data.id.present ? data.id.value : this.id,
      barangId: data.barangId.present ? data.barangId.value : this.barangId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeletedBarangData(')
          ..write('id: $id, ')
          ..write('barangId: $barangId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, barangId, syncId, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeletedBarangData &&
          other.id == this.id &&
          other.barangId == this.barangId &&
          other.syncId == this.syncId &&
          other.deletedAt == this.deletedAt);
}

class DeletedBarangCompanion extends UpdateCompanion<DeletedBarangData> {
  final Value<int> id;
  final Value<int> barangId;
  final Value<String?> syncId;
  final Value<DateTime> deletedAt;
  const DeletedBarangCompanion({
    this.id = const Value.absent(),
    this.barangId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  DeletedBarangCompanion.insert({
    this.id = const Value.absent(),
    required int barangId,
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  }) : barangId = Value(barangId);
  static Insertable<DeletedBarangData> custom({
    Expression<int>? id,
    Expression<int>? barangId,
    Expression<String>? syncId,
    Expression<DateTime>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (barangId != null) 'barang_id': barangId,
      if (syncId != null) 'sync_id': syncId,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  DeletedBarangCompanion copyWith(
      {Value<int>? id,
      Value<int>? barangId,
      Value<String?>? syncId,
      Value<DateTime>? deletedAt}) {
    return DeletedBarangCompanion(
      id: id ?? this.id,
      barangId: barangId ?? this.barangId,
      syncId: syncId ?? this.syncId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (barangId.present) {
      map['barang_id'] = Variable<int>(barangId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeletedBarangCompanion(')
          ..write('id: $id, ')
          ..write('barangId: $barangId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $DeletedKategoriTable extends DeletedKategori
    with TableInfo<$DeletedKategoriTable, DeletedKategoriData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeletedKategoriTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _kategoriIdMeta =
      const VerificationMeta('kategoriId');
  @override
  late final GeneratedColumn<int> kategoriId = GeneratedColumn<int>(
      'kategori_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
      'sync_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [id, kategoriId, syncId, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'deleted_kategori';
  @override
  VerificationContext validateIntegrity(
      Insertable<DeletedKategoriData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kategori_id')) {
      context.handle(
          _kategoriIdMeta,
          kategoriId.isAcceptableOrUnknown(
              data['kategori_id']!, _kategoriIdMeta));
    } else if (isInserting) {
      context.missing(_kategoriIdMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(_syncIdMeta,
          syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeletedKategoriData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeletedKategoriData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kategoriId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}kategori_id'])!,
      syncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_id']),
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at'])!,
    );
  }

  @override
  $DeletedKategoriTable createAlias(String alias) {
    return $DeletedKategoriTable(attachedDatabase, alias);
  }
}

class DeletedKategoriData extends DataClass
    implements Insertable<DeletedKategoriData> {
  final int id;
  final int kategoriId;
  final String? syncId;
  final DateTime deletedAt;
  const DeletedKategoriData(
      {required this.id,
      required this.kategoriId,
      this.syncId,
      required this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kategori_id'] = Variable<int>(kategoriId);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    return map;
  }

  DeletedKategoriCompanion toCompanion(bool nullToAbsent) {
    return DeletedKategoriCompanion(
      id: Value(id),
      kategoriId: Value(kategoriId),
      syncId:
          syncId == null && nullToAbsent ? const Value.absent() : Value(syncId),
      deletedAt: Value(deletedAt),
    );
  }

  factory DeletedKategoriData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeletedKategoriData(
      id: serializer.fromJson<int>(json['id']),
      kategoriId: serializer.fromJson<int>(json['kategoriId']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kategoriId': serializer.toJson<int>(kategoriId),
      'syncId': serializer.toJson<String?>(syncId),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
    };
  }

  DeletedKategoriData copyWith(
          {int? id,
          int? kategoriId,
          Value<String?> syncId = const Value.absent(),
          DateTime? deletedAt}) =>
      DeletedKategoriData(
        id: id ?? this.id,
        kategoriId: kategoriId ?? this.kategoriId,
        syncId: syncId.present ? syncId.value : this.syncId,
        deletedAt: deletedAt ?? this.deletedAt,
      );
  DeletedKategoriData copyWithCompanion(DeletedKategoriCompanion data) {
    return DeletedKategoriData(
      id: data.id.present ? data.id.value : this.id,
      kategoriId:
          data.kategoriId.present ? data.kategoriId.value : this.kategoriId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeletedKategoriData(')
          ..write('id: $id, ')
          ..write('kategoriId: $kategoriId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kategoriId, syncId, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeletedKategoriData &&
          other.id == this.id &&
          other.kategoriId == this.kategoriId &&
          other.syncId == this.syncId &&
          other.deletedAt == this.deletedAt);
}

class DeletedKategoriCompanion extends UpdateCompanion<DeletedKategoriData> {
  final Value<int> id;
  final Value<int> kategoriId;
  final Value<String?> syncId;
  final Value<DateTime> deletedAt;
  const DeletedKategoriCompanion({
    this.id = const Value.absent(),
    this.kategoriId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  DeletedKategoriCompanion.insert({
    this.id = const Value.absent(),
    required int kategoriId,
    this.syncId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  }) : kategoriId = Value(kategoriId);
  static Insertable<DeletedKategoriData> custom({
    Expression<int>? id,
    Expression<int>? kategoriId,
    Expression<String>? syncId,
    Expression<DateTime>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kategoriId != null) 'kategori_id': kategoriId,
      if (syncId != null) 'sync_id': syncId,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  DeletedKategoriCompanion copyWith(
      {Value<int>? id,
      Value<int>? kategoriId,
      Value<String?>? syncId,
      Value<DateTime>? deletedAt}) {
    return DeletedKategoriCompanion(
      id: id ?? this.id,
      kategoriId: kategoriId ?? this.kategoriId,
      syncId: syncId ?? this.syncId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kategoriId.present) {
      map['kategori_id'] = Variable<int>(kategoriId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeletedKategoriCompanion(')
          ..write('id: $id, ')
          ..write('kategoriId: $kategoriId, ')
          ..write('syncId: $syncId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $PendingStockDeltasTable extends PendingStockDeltas
    with TableInfo<$PendingStockDeltasTable, PendingStockDelta> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingStockDeltasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _barangSyncIdMeta =
      const VerificationMeta('barangSyncId');
  @override
  late final GeneratedColumn<String> barangSyncId = GeneratedColumn<String>(
      'barang_sync_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _deltaMeta = const VerificationMeta('delta');
  @override
  late final GeneratedColumn<int> delta = GeneratedColumn<int>(
      'delta', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deltaIdMeta =
      const VerificationMeta('deltaId');
  @override
  late final GeneratedColumn<String> deltaId = GeneratedColumn<String>(
      'delta_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [barangSyncId, delta, deltaId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_stock_deltas';
  @override
  VerificationContext validateIntegrity(Insertable<PendingStockDelta> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('barang_sync_id')) {
      context.handle(
          _barangSyncIdMeta,
          barangSyncId.isAcceptableOrUnknown(
              data['barang_sync_id']!, _barangSyncIdMeta));
    } else if (isInserting) {
      context.missing(_barangSyncIdMeta);
    }
    if (data.containsKey('delta')) {
      context.handle(
          _deltaMeta, delta.isAcceptableOrUnknown(data['delta']!, _deltaMeta));
    } else if (isInserting) {
      context.missing(_deltaMeta);
    }
    if (data.containsKey('delta_id')) {
      context.handle(_deltaIdMeta,
          deltaId.isAcceptableOrUnknown(data['delta_id']!, _deltaIdMeta));
    } else if (isInserting) {
      context.missing(_deltaIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {barangSyncId};
  @override
  PendingStockDelta map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingStockDelta(
      barangSyncId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}barang_sync_id'])!,
      delta: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}delta'])!,
      deltaId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}delta_id'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $PendingStockDeltasTable createAlias(String alias) {
    return $PendingStockDeltasTable(attachedDatabase, alias);
  }
}

class PendingStockDelta extends DataClass
    implements Insertable<PendingStockDelta> {
  final String barangSyncId;
  final int delta;
  final String deltaId;
  final DateTime updatedAt;
  const PendingStockDelta(
      {required this.barangSyncId,
      required this.delta,
      required this.deltaId,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['barang_sync_id'] = Variable<String>(barangSyncId);
    map['delta'] = Variable<int>(delta);
    map['delta_id'] = Variable<String>(deltaId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PendingStockDeltasCompanion toCompanion(bool nullToAbsent) {
    return PendingStockDeltasCompanion(
      barangSyncId: Value(barangSyncId),
      delta: Value(delta),
      deltaId: Value(deltaId),
      updatedAt: Value(updatedAt),
    );
  }

  factory PendingStockDelta.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingStockDelta(
      barangSyncId: serializer.fromJson<String>(json['barangSyncId']),
      delta: serializer.fromJson<int>(json['delta']),
      deltaId: serializer.fromJson<String>(json['deltaId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'barangSyncId': serializer.toJson<String>(barangSyncId),
      'delta': serializer.toJson<int>(delta),
      'deltaId': serializer.toJson<String>(deltaId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PendingStockDelta copyWith(
          {String? barangSyncId,
          int? delta,
          String? deltaId,
          DateTime? updatedAt}) =>
      PendingStockDelta(
        barangSyncId: barangSyncId ?? this.barangSyncId,
        delta: delta ?? this.delta,
        deltaId: deltaId ?? this.deltaId,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  PendingStockDelta copyWithCompanion(PendingStockDeltasCompanion data) {
    return PendingStockDelta(
      barangSyncId: data.barangSyncId.present
          ? data.barangSyncId.value
          : this.barangSyncId,
      delta: data.delta.present ? data.delta.value : this.delta,
      deltaId: data.deltaId.present ? data.deltaId.value : this.deltaId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingStockDelta(')
          ..write('barangSyncId: $barangSyncId, ')
          ..write('delta: $delta, ')
          ..write('deltaId: $deltaId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(barangSyncId, delta, deltaId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingStockDelta &&
          other.barangSyncId == this.barangSyncId &&
          other.delta == this.delta &&
          other.deltaId == this.deltaId &&
          other.updatedAt == this.updatedAt);
}

class PendingStockDeltasCompanion extends UpdateCompanion<PendingStockDelta> {
  final Value<String> barangSyncId;
  final Value<int> delta;
  final Value<String> deltaId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PendingStockDeltasCompanion({
    this.barangSyncId = const Value.absent(),
    this.delta = const Value.absent(),
    this.deltaId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingStockDeltasCompanion.insert({
    required String barangSyncId,
    required int delta,
    required String deltaId,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : barangSyncId = Value(barangSyncId),
        delta = Value(delta),
        deltaId = Value(deltaId);
  static Insertable<PendingStockDelta> custom({
    Expression<String>? barangSyncId,
    Expression<int>? delta,
    Expression<String>? deltaId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (barangSyncId != null) 'barang_sync_id': barangSyncId,
      if (delta != null) 'delta': delta,
      if (deltaId != null) 'delta_id': deltaId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingStockDeltasCompanion copyWith(
      {Value<String>? barangSyncId,
      Value<int>? delta,
      Value<String>? deltaId,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return PendingStockDeltasCompanion(
      barangSyncId: barangSyncId ?? this.barangSyncId,
      delta: delta ?? this.delta,
      deltaId: deltaId ?? this.deltaId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (barangSyncId.present) {
      map['barang_sync_id'] = Variable<String>(barangSyncId.value);
    }
    if (delta.present) {
      map['delta'] = Variable<int>(delta.value);
    }
    if (deltaId.present) {
      map['delta_id'] = Variable<String>(deltaId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingStockDeltasCompanion(')
          ..write('barangSyncId: $barangSyncId, ')
          ..write('delta: $delta, ')
          ..write('deltaId: $deltaId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoreProfilesTable extends StoreProfiles
    with TableInfo<$StoreProfilesTable, StoreProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoreProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _namaTokoMeta =
      const VerificationMeta('namaToko');
  @override
  late final GeneratedColumn<String> namaToko = GeneratedColumn<String>(
      'nama_toko', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _alamatMeta = const VerificationMeta('alamat');
  @override
  late final GeneratedColumn<String> alamat = GeneratedColumn<String>(
      'alamat', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _teleponMeta =
      const VerificationMeta('telepon');
  @override
  late final GeneratedColumn<String> telepon = GeneratedColumn<String>(
      'telepon', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _pesanFooterMeta =
      const VerificationMeta('pesanFooter');
  @override
  late final GeneratedColumn<String> pesanFooter = GeneratedColumn<String>(
      'pesan_footer', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _tampilkanNamaKasirMeta =
      const VerificationMeta('tampilkanNamaKasir');
  @override
  late final GeneratedColumn<bool> tampilkanNamaKasir = GeneratedColumn<bool>(
      'tampilkan_nama_kasir', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("tampilkan_nama_kasir" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isSyncedMeta =
      const VerificationMeta('isSynced');
  @override
  late final GeneratedColumn<bool> isSynced = GeneratedColumn<bool>(
      'is_synced', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_synced" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        namaToko,
        alamat,
        telepon,
        pesanFooter,
        tampilkanNamaKasir,
        isSynced,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'store_profiles';
  @override
  VerificationContext validateIntegrity(Insertable<StoreProfile> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('nama_toko')) {
      context.handle(_namaTokoMeta,
          namaToko.isAcceptableOrUnknown(data['nama_toko']!, _namaTokoMeta));
    } else if (isInserting) {
      context.missing(_namaTokoMeta);
    }
    if (data.containsKey('alamat')) {
      context.handle(_alamatMeta,
          alamat.isAcceptableOrUnknown(data['alamat']!, _alamatMeta));
    }
    if (data.containsKey('telepon')) {
      context.handle(_teleponMeta,
          telepon.isAcceptableOrUnknown(data['telepon']!, _teleponMeta));
    }
    if (data.containsKey('pesan_footer')) {
      context.handle(
          _pesanFooterMeta,
          pesanFooter.isAcceptableOrUnknown(
              data['pesan_footer']!, _pesanFooterMeta));
    }
    if (data.containsKey('tampilkan_nama_kasir')) {
      context.handle(
          _tampilkanNamaKasirMeta,
          tampilkanNamaKasir.isAcceptableOrUnknown(
              data['tampilkan_nama_kasir']!, _tampilkanNamaKasirMeta));
    }
    if (data.containsKey('is_synced')) {
      context.handle(_isSyncedMeta,
          isSynced.isAcceptableOrUnknown(data['is_synced']!, _isSyncedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoreProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoreProfile(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      namaToko: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}nama_toko'])!,
      alamat: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}alamat'])!,
      telepon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}telepon'])!,
      pesanFooter: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pesan_footer'])!,
      tampilkanNamaKasir: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}tampilkan_nama_kasir'])!,
      isSynced: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_synced'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $StoreProfilesTable createAlias(String alias) {
    return $StoreProfilesTable(attachedDatabase, alias);
  }
}

class StoreProfile extends DataClass implements Insertable<StoreProfile> {
  final int id;
  final String namaToko;
  final String alamat;
  final String telepon;
  final String pesanFooter;
  final bool tampilkanNamaKasir;
  final bool isSynced;
  final DateTime updatedAt;
  const StoreProfile(
      {required this.id,
      required this.namaToko,
      required this.alamat,
      required this.telepon,
      required this.pesanFooter,
      required this.tampilkanNamaKasir,
      required this.isSynced,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['nama_toko'] = Variable<String>(namaToko);
    map['alamat'] = Variable<String>(alamat);
    map['telepon'] = Variable<String>(telepon);
    map['pesan_footer'] = Variable<String>(pesanFooter);
    map['tampilkan_nama_kasir'] = Variable<bool>(tampilkanNamaKasir);
    map['is_synced'] = Variable<bool>(isSynced);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  StoreProfilesCompanion toCompanion(bool nullToAbsent) {
    return StoreProfilesCompanion(
      id: Value(id),
      namaToko: Value(namaToko),
      alamat: Value(alamat),
      telepon: Value(telepon),
      pesanFooter: Value(pesanFooter),
      tampilkanNamaKasir: Value(tampilkanNamaKasir),
      isSynced: Value(isSynced),
      updatedAt: Value(updatedAt),
    );
  }

  factory StoreProfile.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoreProfile(
      id: serializer.fromJson<int>(json['id']),
      namaToko: serializer.fromJson<String>(json['namaToko']),
      alamat: serializer.fromJson<String>(json['alamat']),
      telepon: serializer.fromJson<String>(json['telepon']),
      pesanFooter: serializer.fromJson<String>(json['pesanFooter']),
      tampilkanNamaKasir: serializer.fromJson<bool>(json['tampilkanNamaKasir']),
      isSynced: serializer.fromJson<bool>(json['isSynced']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'namaToko': serializer.toJson<String>(namaToko),
      'alamat': serializer.toJson<String>(alamat),
      'telepon': serializer.toJson<String>(telepon),
      'pesanFooter': serializer.toJson<String>(pesanFooter),
      'tampilkanNamaKasir': serializer.toJson<bool>(tampilkanNamaKasir),
      'isSynced': serializer.toJson<bool>(isSynced),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  StoreProfile copyWith(
          {int? id,
          String? namaToko,
          String? alamat,
          String? telepon,
          String? pesanFooter,
          bool? tampilkanNamaKasir,
          bool? isSynced,
          DateTime? updatedAt}) =>
      StoreProfile(
        id: id ?? this.id,
        namaToko: namaToko ?? this.namaToko,
        alamat: alamat ?? this.alamat,
        telepon: telepon ?? this.telepon,
        pesanFooter: pesanFooter ?? this.pesanFooter,
        tampilkanNamaKasir: tampilkanNamaKasir ?? this.tampilkanNamaKasir,
        isSynced: isSynced ?? this.isSynced,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  StoreProfile copyWithCompanion(StoreProfilesCompanion data) {
    return StoreProfile(
      id: data.id.present ? data.id.value : this.id,
      namaToko: data.namaToko.present ? data.namaToko.value : this.namaToko,
      alamat: data.alamat.present ? data.alamat.value : this.alamat,
      telepon: data.telepon.present ? data.telepon.value : this.telepon,
      pesanFooter:
          data.pesanFooter.present ? data.pesanFooter.value : this.pesanFooter,
      tampilkanNamaKasir: data.tampilkanNamaKasir.present
          ? data.tampilkanNamaKasir.value
          : this.tampilkanNamaKasir,
      isSynced: data.isSynced.present ? data.isSynced.value : this.isSynced,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoreProfile(')
          ..write('id: $id, ')
          ..write('namaToko: $namaToko, ')
          ..write('alamat: $alamat, ')
          ..write('telepon: $telepon, ')
          ..write('pesanFooter: $pesanFooter, ')
          ..write('tampilkanNamaKasir: $tampilkanNamaKasir, ')
          ..write('isSynced: $isSynced, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, namaToko, alamat, telepon, pesanFooter,
      tampilkanNamaKasir, isSynced, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoreProfile &&
          other.id == this.id &&
          other.namaToko == this.namaToko &&
          other.alamat == this.alamat &&
          other.telepon == this.telepon &&
          other.pesanFooter == this.pesanFooter &&
          other.tampilkanNamaKasir == this.tampilkanNamaKasir &&
          other.isSynced == this.isSynced &&
          other.updatedAt == this.updatedAt);
}

class StoreProfilesCompanion extends UpdateCompanion<StoreProfile> {
  final Value<int> id;
  final Value<String> namaToko;
  final Value<String> alamat;
  final Value<String> telepon;
  final Value<String> pesanFooter;
  final Value<bool> tampilkanNamaKasir;
  final Value<bool> isSynced;
  final Value<DateTime> updatedAt;
  const StoreProfilesCompanion({
    this.id = const Value.absent(),
    this.namaToko = const Value.absent(),
    this.alamat = const Value.absent(),
    this.telepon = const Value.absent(),
    this.pesanFooter = const Value.absent(),
    this.tampilkanNamaKasir = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  StoreProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String namaToko,
    this.alamat = const Value.absent(),
    this.telepon = const Value.absent(),
    this.pesanFooter = const Value.absent(),
    this.tampilkanNamaKasir = const Value.absent(),
    this.isSynced = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : namaToko = Value(namaToko);
  static Insertable<StoreProfile> custom({
    Expression<int>? id,
    Expression<String>? namaToko,
    Expression<String>? alamat,
    Expression<String>? telepon,
    Expression<String>? pesanFooter,
    Expression<bool>? tampilkanNamaKasir,
    Expression<bool>? isSynced,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (namaToko != null) 'nama_toko': namaToko,
      if (alamat != null) 'alamat': alamat,
      if (telepon != null) 'telepon': telepon,
      if (pesanFooter != null) 'pesan_footer': pesanFooter,
      if (tampilkanNamaKasir != null)
        'tampilkan_nama_kasir': tampilkanNamaKasir,
      if (isSynced != null) 'is_synced': isSynced,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  StoreProfilesCompanion copyWith(
      {Value<int>? id,
      Value<String>? namaToko,
      Value<String>? alamat,
      Value<String>? telepon,
      Value<String>? pesanFooter,
      Value<bool>? tampilkanNamaKasir,
      Value<bool>? isSynced,
      Value<DateTime>? updatedAt}) {
    return StoreProfilesCompanion(
      id: id ?? this.id,
      namaToko: namaToko ?? this.namaToko,
      alamat: alamat ?? this.alamat,
      telepon: telepon ?? this.telepon,
      pesanFooter: pesanFooter ?? this.pesanFooter,
      tampilkanNamaKasir: tampilkanNamaKasir ?? this.tampilkanNamaKasir,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (namaToko.present) {
      map['nama_toko'] = Variable<String>(namaToko.value);
    }
    if (alamat.present) {
      map['alamat'] = Variable<String>(alamat.value);
    }
    if (telepon.present) {
      map['telepon'] = Variable<String>(telepon.value);
    }
    if (pesanFooter.present) {
      map['pesan_footer'] = Variable<String>(pesanFooter.value);
    }
    if (tampilkanNamaKasir.present) {
      map['tampilkan_nama_kasir'] = Variable<bool>(tampilkanNamaKasir.value);
    }
    if (isSynced.present) {
      map['is_synced'] = Variable<bool>(isSynced.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoreProfilesCompanion(')
          ..write('id: $id, ')
          ..write('namaToko: $namaToko, ')
          ..write('alamat: $alamat, ')
          ..write('telepon: $telepon, ')
          ..write('pesanFooter: $pesanFooter, ')
          ..write('tampilkanNamaKasir: $tampilkanNamaKasir, ')
          ..write('isSynced: $isSynced, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BarangTable barang = $BarangTable(this);
  late final $TransaksiTable transaksi = $TransaksiTable(this);
  late final $DetailTransaksiTable detailTransaksi =
      $DetailTransaksiTable(this);
  late final $KategoriTable kategori = $KategoriTable(this);
  late final $DeletedBarangTable deletedBarang = $DeletedBarangTable(this);
  late final $DeletedKategoriTable deletedKategori =
      $DeletedKategoriTable(this);
  late final $PendingStockDeltasTable pendingStockDeltas =
      $PendingStockDeltasTable(this);
  late final $StoreProfilesTable storeProfiles = $StoreProfilesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        barang,
        transaksi,
        detailTransaksi,
        kategori,
        deletedBarang,
        deletedKategori,
        pendingStockDeltas,
        storeProfiles
      ];
}

typedef $$BarangTableCreateCompanionBuilder = BarangCompanion Function({
  Value<int> id,
  required String nama,
  required String kategori,
  required int harga,
  Value<int?> hargaModal,
  Value<String?> gambarPath,
  Value<int> stok,
  Value<int> stokMinimal,
  Value<bool> kelolaStok,
  Value<bool> isSynced,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> syncId,
});
typedef $$BarangTableUpdateCompanionBuilder = BarangCompanion Function({
  Value<int> id,
  Value<String> nama,
  Value<String> kategori,
  Value<int> harga,
  Value<int?> hargaModal,
  Value<String?> gambarPath,
  Value<int> stok,
  Value<int> stokMinimal,
  Value<bool> kelolaStok,
  Value<bool> isSynced,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String?> syncId,
});

class $$BarangTableFilterComposer
    extends Composer<_$AppDatabase, $BarangTable> {
  $$BarangTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nama => $composableBuilder(
      column: $table.nama, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kategori => $composableBuilder(
      column: $table.kategori, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get harga => $composableBuilder(
      column: $table.harga, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gambarPath => $composableBuilder(
      column: $table.gambarPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stok => $composableBuilder(
      column: $table.stok, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stokMinimal => $composableBuilder(
      column: $table.stokMinimal, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get kelolaStok => $composableBuilder(
      column: $table.kelolaStok, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnFilters(column));
}

class $$BarangTableOrderingComposer
    extends Composer<_$AppDatabase, $BarangTable> {
  $$BarangTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nama => $composableBuilder(
      column: $table.nama, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kategori => $composableBuilder(
      column: $table.kategori, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get harga => $composableBuilder(
      column: $table.harga, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gambarPath => $composableBuilder(
      column: $table.gambarPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stok => $composableBuilder(
      column: $table.stok, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stokMinimal => $composableBuilder(
      column: $table.stokMinimal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get kelolaStok => $composableBuilder(
      column: $table.kelolaStok, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnOrderings(column));
}

class $$BarangTableAnnotationComposer
    extends Composer<_$AppDatabase, $BarangTable> {
  $$BarangTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get kategori =>
      $composableBuilder(column: $table.kategori, builder: (column) => column);

  GeneratedColumn<int> get harga =>
      $composableBuilder(column: $table.harga, builder: (column) => column);

  GeneratedColumn<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => column);

  GeneratedColumn<String> get gambarPath => $composableBuilder(
      column: $table.gambarPath, builder: (column) => column);

  GeneratedColumn<int> get stok =>
      $composableBuilder(column: $table.stok, builder: (column) => column);

  GeneratedColumn<int> get stokMinimal => $composableBuilder(
      column: $table.stokMinimal, builder: (column) => column);

  GeneratedColumn<bool> get kelolaStok => $composableBuilder(
      column: $table.kelolaStok, builder: (column) => column);

  GeneratedColumn<bool> get isSynced =>
      $composableBuilder(column: $table.isSynced, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);
}

class $$BarangTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BarangTable,
    BarangData,
    $$BarangTableFilterComposer,
    $$BarangTableOrderingComposer,
    $$BarangTableAnnotationComposer,
    $$BarangTableCreateCompanionBuilder,
    $$BarangTableUpdateCompanionBuilder,
    (BarangData, BaseReferences<_$AppDatabase, $BarangTable, BarangData>),
    BarangData,
    PrefetchHooks Function()> {
  $$BarangTableTableManager(_$AppDatabase db, $BarangTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BarangTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BarangTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BarangTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> nama = const Value.absent(),
            Value<String> kategori = const Value.absent(),
            Value<int> harga = const Value.absent(),
            Value<int?> hargaModal = const Value.absent(),
            Value<String?> gambarPath = const Value.absent(),
            Value<int> stok = const Value.absent(),
            Value<int> stokMinimal = const Value.absent(),
            Value<bool> kelolaStok = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
          }) =>
              BarangCompanion(
            id: id,
            nama: nama,
            kategori: kategori,
            harga: harga,
            hargaModal: hargaModal,
            gambarPath: gambarPath,
            stok: stok,
            stokMinimal: stokMinimal,
            kelolaStok: kelolaStok,
            isSynced: isSynced,
            createdAt: createdAt,
            updatedAt: updatedAt,
            syncId: syncId,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String nama,
            required String kategori,
            required int harga,
            Value<int?> hargaModal = const Value.absent(),
            Value<String?> gambarPath = const Value.absent(),
            Value<int> stok = const Value.absent(),
            Value<int> stokMinimal = const Value.absent(),
            Value<bool> kelolaStok = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
          }) =>
              BarangCompanion.insert(
            id: id,
            nama: nama,
            kategori: kategori,
            harga: harga,
            hargaModal: hargaModal,
            gambarPath: gambarPath,
            stok: stok,
            stokMinimal: stokMinimal,
            kelolaStok: kelolaStok,
            isSynced: isSynced,
            createdAt: createdAt,
            updatedAt: updatedAt,
            syncId: syncId,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$BarangTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BarangTable,
    BarangData,
    $$BarangTableFilterComposer,
    $$BarangTableOrderingComposer,
    $$BarangTableAnnotationComposer,
    $$BarangTableCreateCompanionBuilder,
    $$BarangTableUpdateCompanionBuilder,
    (BarangData, BaseReferences<_$AppDatabase, $BarangTable, BarangData>),
    BarangData,
    PrefetchHooks Function()>;
typedef $$TransaksiTableCreateCompanionBuilder = TransaksiCompanion Function({
  Value<int> id,
  required int totalHarga,
  Value<DateTime> tanggalTransaksi,
  Value<bool> isSynced,
  Value<int?> subtotal,
  Value<int?> diskon,
  Value<int?> pajak,
  Value<double?> persentasePajak,
  Value<String?> metodePembayaran,
  Value<int?> nominalBayar,
  Value<int?> kembalian,
  Value<String?> namaKasir,
  Value<String?> catatan,
  Value<String> status,
  Value<DateTime?> dibatalkanPada,
  Value<String?> syncId,
  Value<DateTime?> updatedAt,
});
typedef $$TransaksiTableUpdateCompanionBuilder = TransaksiCompanion Function({
  Value<int> id,
  Value<int> totalHarga,
  Value<DateTime> tanggalTransaksi,
  Value<bool> isSynced,
  Value<int?> subtotal,
  Value<int?> diskon,
  Value<int?> pajak,
  Value<double?> persentasePajak,
  Value<String?> metodePembayaran,
  Value<int?> nominalBayar,
  Value<int?> kembalian,
  Value<String?> namaKasir,
  Value<String?> catatan,
  Value<String> status,
  Value<DateTime?> dibatalkanPada,
  Value<String?> syncId,
  Value<DateTime?> updatedAt,
});

final class $$TransaksiTableReferences
    extends BaseReferences<_$AppDatabase, $TransaksiTable, TransaksiData> {
  $$TransaksiTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DetailTransaksiTable, List<DetailTransaksiData>>
      _detailTransaksiRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.detailTransaksi,
              aliasName: $_aliasNameGenerator(
                  db.transaksi.id, db.detailTransaksi.idTransaksi));

  $$DetailTransaksiTableProcessedTableManager get detailTransaksiRefs {
    final manager =
        $$DetailTransaksiTableTableManager($_db, $_db.detailTransaksi)
            .filter((f) => f.idTransaksi.id($_item.id));

    final cache =
        $_typedResult.readTableOrNull(_detailTransaksiRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TransaksiTableFilterComposer
    extends Composer<_$AppDatabase, $TransaksiTable> {
  $$TransaksiTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalHarga => $composableBuilder(
      column: $table.totalHarga, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get tanggalTransaksi => $composableBuilder(
      column: $table.tanggalTransaksi,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get diskon => $composableBuilder(
      column: $table.diskon, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pajak => $composableBuilder(
      column: $table.pajak, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get persentasePajak => $composableBuilder(
      column: $table.persentasePajak,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get metodePembayaran => $composableBuilder(
      column: $table.metodePembayaran,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get nominalBayar => $composableBuilder(
      column: $table.nominalBayar, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get kembalian => $composableBuilder(
      column: $table.kembalian, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get namaKasir => $composableBuilder(
      column: $table.namaKasir, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get catatan => $composableBuilder(
      column: $table.catatan, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dibatalkanPada => $composableBuilder(
      column: $table.dibatalkanPada,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> detailTransaksiRefs(
      Expression<bool> Function($$DetailTransaksiTableFilterComposer f) f) {
    final $$DetailTransaksiTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.detailTransaksi,
        getReferencedColumn: (t) => t.idTransaksi,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DetailTransaksiTableFilterComposer(
              $db: $db,
              $table: $db.detailTransaksi,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TransaksiTableOrderingComposer
    extends Composer<_$AppDatabase, $TransaksiTable> {
  $$TransaksiTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalHarga => $composableBuilder(
      column: $table.totalHarga, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get tanggalTransaksi => $composableBuilder(
      column: $table.tanggalTransaksi,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get diskon => $composableBuilder(
      column: $table.diskon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pajak => $composableBuilder(
      column: $table.pajak, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get persentasePajak => $composableBuilder(
      column: $table.persentasePajak,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get metodePembayaran => $composableBuilder(
      column: $table.metodePembayaran,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nominalBayar => $composableBuilder(
      column: $table.nominalBayar,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get kembalian => $composableBuilder(
      column: $table.kembalian, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get namaKasir => $composableBuilder(
      column: $table.namaKasir, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get catatan => $composableBuilder(
      column: $table.catatan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dibatalkanPada => $composableBuilder(
      column: $table.dibatalkanPada,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TransaksiTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransaksiTable> {
  $$TransaksiTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get totalHarga => $composableBuilder(
      column: $table.totalHarga, builder: (column) => column);

  GeneratedColumn<DateTime> get tanggalTransaksi => $composableBuilder(
      column: $table.tanggalTransaksi, builder: (column) => column);

  GeneratedColumn<bool> get isSynced =>
      $composableBuilder(column: $table.isSynced, builder: (column) => column);

  GeneratedColumn<int> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<int> get diskon =>
      $composableBuilder(column: $table.diskon, builder: (column) => column);

  GeneratedColumn<int> get pajak =>
      $composableBuilder(column: $table.pajak, builder: (column) => column);

  GeneratedColumn<double> get persentasePajak => $composableBuilder(
      column: $table.persentasePajak, builder: (column) => column);

  GeneratedColumn<String> get metodePembayaran => $composableBuilder(
      column: $table.metodePembayaran, builder: (column) => column);

  GeneratedColumn<int> get nominalBayar => $composableBuilder(
      column: $table.nominalBayar, builder: (column) => column);

  GeneratedColumn<int> get kembalian =>
      $composableBuilder(column: $table.kembalian, builder: (column) => column);

  GeneratedColumn<String> get namaKasir =>
      $composableBuilder(column: $table.namaKasir, builder: (column) => column);

  GeneratedColumn<String> get catatan =>
      $composableBuilder(column: $table.catatan, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get dibatalkanPada => $composableBuilder(
      column: $table.dibatalkanPada, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> detailTransaksiRefs<T extends Object>(
      Expression<T> Function($$DetailTransaksiTableAnnotationComposer a) f) {
    final $$DetailTransaksiTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.detailTransaksi,
        getReferencedColumn: (t) => t.idTransaksi,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DetailTransaksiTableAnnotationComposer(
              $db: $db,
              $table: $db.detailTransaksi,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TransaksiTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TransaksiTable,
    TransaksiData,
    $$TransaksiTableFilterComposer,
    $$TransaksiTableOrderingComposer,
    $$TransaksiTableAnnotationComposer,
    $$TransaksiTableCreateCompanionBuilder,
    $$TransaksiTableUpdateCompanionBuilder,
    (TransaksiData, $$TransaksiTableReferences),
    TransaksiData,
    PrefetchHooks Function({bool detailTransaksiRefs})> {
  $$TransaksiTableTableManager(_$AppDatabase db, $TransaksiTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransaksiTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransaksiTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransaksiTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> totalHarga = const Value.absent(),
            Value<DateTime> tanggalTransaksi = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<int?> subtotal = const Value.absent(),
            Value<int?> diskon = const Value.absent(),
            Value<int?> pajak = const Value.absent(),
            Value<double?> persentasePajak = const Value.absent(),
            Value<String?> metodePembayaran = const Value.absent(),
            Value<int?> nominalBayar = const Value.absent(),
            Value<int?> kembalian = const Value.absent(),
            Value<String?> namaKasir = const Value.absent(),
            Value<String?> catatan = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> dibatalkanPada = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              TransaksiCompanion(
            id: id,
            totalHarga: totalHarga,
            tanggalTransaksi: tanggalTransaksi,
            isSynced: isSynced,
            subtotal: subtotal,
            diskon: diskon,
            pajak: pajak,
            persentasePajak: persentasePajak,
            metodePembayaran: metodePembayaran,
            nominalBayar: nominalBayar,
            kembalian: kembalian,
            namaKasir: namaKasir,
            catatan: catatan,
            status: status,
            dibatalkanPada: dibatalkanPada,
            syncId: syncId,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int totalHarga,
            Value<DateTime> tanggalTransaksi = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<int?> subtotal = const Value.absent(),
            Value<int?> diskon = const Value.absent(),
            Value<int?> pajak = const Value.absent(),
            Value<double?> persentasePajak = const Value.absent(),
            Value<String?> metodePembayaran = const Value.absent(),
            Value<int?> nominalBayar = const Value.absent(),
            Value<int?> kembalian = const Value.absent(),
            Value<String?> namaKasir = const Value.absent(),
            Value<String?> catatan = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> dibatalkanPada = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              TransaksiCompanion.insert(
            id: id,
            totalHarga: totalHarga,
            tanggalTransaksi: tanggalTransaksi,
            isSynced: isSynced,
            subtotal: subtotal,
            diskon: diskon,
            pajak: pajak,
            persentasePajak: persentasePajak,
            metodePembayaran: metodePembayaran,
            nominalBayar: nominalBayar,
            kembalian: kembalian,
            namaKasir: namaKasir,
            catatan: catatan,
            status: status,
            dibatalkanPada: dibatalkanPada,
            syncId: syncId,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$TransaksiTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({detailTransaksiRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (detailTransaksiRefs) db.detailTransaksi
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (detailTransaksiRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$TransaksiTableReferences
                            ._detailTransaksiRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TransaksiTableReferences(db, table, p0)
                                .detailTransaksiRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.idTransaksi == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$TransaksiTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TransaksiTable,
    TransaksiData,
    $$TransaksiTableFilterComposer,
    $$TransaksiTableOrderingComposer,
    $$TransaksiTableAnnotationComposer,
    $$TransaksiTableCreateCompanionBuilder,
    $$TransaksiTableUpdateCompanionBuilder,
    (TransaksiData, $$TransaksiTableReferences),
    TransaksiData,
    PrefetchHooks Function({bool detailTransaksiRefs})>;
typedef $$DetailTransaksiTableCreateCompanionBuilder = DetailTransaksiCompanion
    Function({
  Value<int> id,
  required int idTransaksi,
  required int idBarang,
  Value<String?> namaBarang,
  required int kuantitas,
  required int hargaSatuan,
  Value<int?> hargaModal,
  required int subtotal,
});
typedef $$DetailTransaksiTableUpdateCompanionBuilder = DetailTransaksiCompanion
    Function({
  Value<int> id,
  Value<int> idTransaksi,
  Value<int> idBarang,
  Value<String?> namaBarang,
  Value<int> kuantitas,
  Value<int> hargaSatuan,
  Value<int?> hargaModal,
  Value<int> subtotal,
});

final class $$DetailTransaksiTableReferences extends BaseReferences<
    _$AppDatabase, $DetailTransaksiTable, DetailTransaksiData> {
  $$DetailTransaksiTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $TransaksiTable _idTransaksiTable(_$AppDatabase db) =>
      db.transaksi.createAlias($_aliasNameGenerator(
          db.detailTransaksi.idTransaksi, db.transaksi.id));

  $$TransaksiTableProcessedTableManager? get idTransaksi {
    if ($_item.idTransaksi == null) return null;
    final manager = $$TransaksiTableTableManager($_db, $_db.transaksi)
        .filter((f) => f.id($_item.idTransaksi!));
    final item = $_typedResult.readTableOrNull(_idTransaksiTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DetailTransaksiTableFilterComposer
    extends Composer<_$AppDatabase, $DetailTransaksiTable> {
  $$DetailTransaksiTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get idBarang => $composableBuilder(
      column: $table.idBarang, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get namaBarang => $composableBuilder(
      column: $table.namaBarang, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get kuantitas => $composableBuilder(
      column: $table.kuantitas, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hargaSatuan => $composableBuilder(
      column: $table.hargaSatuan, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnFilters(column));

  $$TransaksiTableFilterComposer get idTransaksi {
    final $$TransaksiTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.idTransaksi,
        referencedTable: $db.transaksi,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransaksiTableFilterComposer(
              $db: $db,
              $table: $db.transaksi,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DetailTransaksiTableOrderingComposer
    extends Composer<_$AppDatabase, $DetailTransaksiTable> {
  $$DetailTransaksiTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get idBarang => $composableBuilder(
      column: $table.idBarang, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get namaBarang => $composableBuilder(
      column: $table.namaBarang, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get kuantitas => $composableBuilder(
      column: $table.kuantitas, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hargaSatuan => $composableBuilder(
      column: $table.hargaSatuan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnOrderings(column));

  $$TransaksiTableOrderingComposer get idTransaksi {
    final $$TransaksiTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.idTransaksi,
        referencedTable: $db.transaksi,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransaksiTableOrderingComposer(
              $db: $db,
              $table: $db.transaksi,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DetailTransaksiTableAnnotationComposer
    extends Composer<_$AppDatabase, $DetailTransaksiTable> {
  $$DetailTransaksiTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get idBarang =>
      $composableBuilder(column: $table.idBarang, builder: (column) => column);

  GeneratedColumn<String> get namaBarang => $composableBuilder(
      column: $table.namaBarang, builder: (column) => column);

  GeneratedColumn<int> get kuantitas =>
      $composableBuilder(column: $table.kuantitas, builder: (column) => column);

  GeneratedColumn<int> get hargaSatuan => $composableBuilder(
      column: $table.hargaSatuan, builder: (column) => column);

  GeneratedColumn<int> get hargaModal => $composableBuilder(
      column: $table.hargaModal, builder: (column) => column);

  GeneratedColumn<int> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  $$TransaksiTableAnnotationComposer get idTransaksi {
    final $$TransaksiTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.idTransaksi,
        referencedTable: $db.transaksi,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TransaksiTableAnnotationComposer(
              $db: $db,
              $table: $db.transaksi,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$DetailTransaksiTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DetailTransaksiTable,
    DetailTransaksiData,
    $$DetailTransaksiTableFilterComposer,
    $$DetailTransaksiTableOrderingComposer,
    $$DetailTransaksiTableAnnotationComposer,
    $$DetailTransaksiTableCreateCompanionBuilder,
    $$DetailTransaksiTableUpdateCompanionBuilder,
    (DetailTransaksiData, $$DetailTransaksiTableReferences),
    DetailTransaksiData,
    PrefetchHooks Function({bool idTransaksi})> {
  $$DetailTransaksiTableTableManager(
      _$AppDatabase db, $DetailTransaksiTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DetailTransaksiTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DetailTransaksiTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DetailTransaksiTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> idTransaksi = const Value.absent(),
            Value<int> idBarang = const Value.absent(),
            Value<String?> namaBarang = const Value.absent(),
            Value<int> kuantitas = const Value.absent(),
            Value<int> hargaSatuan = const Value.absent(),
            Value<int?> hargaModal = const Value.absent(),
            Value<int> subtotal = const Value.absent(),
          }) =>
              DetailTransaksiCompanion(
            id: id,
            idTransaksi: idTransaksi,
            idBarang: idBarang,
            namaBarang: namaBarang,
            kuantitas: kuantitas,
            hargaSatuan: hargaSatuan,
            hargaModal: hargaModal,
            subtotal: subtotal,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int idTransaksi,
            required int idBarang,
            Value<String?> namaBarang = const Value.absent(),
            required int kuantitas,
            required int hargaSatuan,
            Value<int?> hargaModal = const Value.absent(),
            required int subtotal,
          }) =>
              DetailTransaksiCompanion.insert(
            id: id,
            idTransaksi: idTransaksi,
            idBarang: idBarang,
            namaBarang: namaBarang,
            kuantitas: kuantitas,
            hargaSatuan: hargaSatuan,
            hargaModal: hargaModal,
            subtotal: subtotal,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$DetailTransaksiTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({idTransaksi = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (idTransaksi) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.idTransaksi,
                    referencedTable:
                        $$DetailTransaksiTableReferences._idTransaksiTable(db),
                    referencedColumn: $$DetailTransaksiTableReferences
                        ._idTransaksiTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$DetailTransaksiTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DetailTransaksiTable,
    DetailTransaksiData,
    $$DetailTransaksiTableFilterComposer,
    $$DetailTransaksiTableOrderingComposer,
    $$DetailTransaksiTableAnnotationComposer,
    $$DetailTransaksiTableCreateCompanionBuilder,
    $$DetailTransaksiTableUpdateCompanionBuilder,
    (DetailTransaksiData, $$DetailTransaksiTableReferences),
    DetailTransaksiData,
    PrefetchHooks Function({bool idTransaksi})>;
typedef $$KategoriTableCreateCompanionBuilder = KategoriCompanion Function({
  Value<int> id,
  required String nama,
  Value<String?> syncId,
  Value<DateTime?> updatedAt,
});
typedef $$KategoriTableUpdateCompanionBuilder = KategoriCompanion Function({
  Value<int> id,
  Value<String> nama,
  Value<String?> syncId,
  Value<DateTime?> updatedAt,
});

class $$KategoriTableFilterComposer
    extends Composer<_$AppDatabase, $KategoriTable> {
  $$KategoriTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nama => $composableBuilder(
      column: $table.nama, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$KategoriTableOrderingComposer
    extends Composer<_$AppDatabase, $KategoriTable> {
  $$KategoriTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nama => $composableBuilder(
      column: $table.nama, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$KategoriTableAnnotationComposer
    extends Composer<_$AppDatabase, $KategoriTable> {
  $$KategoriTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$KategoriTableTableManager extends RootTableManager<
    _$AppDatabase,
    $KategoriTable,
    KategoriData,
    $$KategoriTableFilterComposer,
    $$KategoriTableOrderingComposer,
    $$KategoriTableAnnotationComposer,
    $$KategoriTableCreateCompanionBuilder,
    $$KategoriTableUpdateCompanionBuilder,
    (KategoriData, BaseReferences<_$AppDatabase, $KategoriTable, KategoriData>),
    KategoriData,
    PrefetchHooks Function()> {
  $$KategoriTableTableManager(_$AppDatabase db, $KategoriTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KategoriTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KategoriTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KategoriTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> nama = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              KategoriCompanion(
            id: id,
            nama: nama,
            syncId: syncId,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String nama,
            Value<String?> syncId = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              KategoriCompanion.insert(
            id: id,
            nama: nama,
            syncId: syncId,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$KategoriTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $KategoriTable,
    KategoriData,
    $$KategoriTableFilterComposer,
    $$KategoriTableOrderingComposer,
    $$KategoriTableAnnotationComposer,
    $$KategoriTableCreateCompanionBuilder,
    $$KategoriTableUpdateCompanionBuilder,
    (KategoriData, BaseReferences<_$AppDatabase, $KategoriTable, KategoriData>),
    KategoriData,
    PrefetchHooks Function()>;
typedef $$DeletedBarangTableCreateCompanionBuilder = DeletedBarangCompanion
    Function({
  Value<int> id,
  required int barangId,
  Value<String?> syncId,
  Value<DateTime> deletedAt,
});
typedef $$DeletedBarangTableUpdateCompanionBuilder = DeletedBarangCompanion
    Function({
  Value<int> id,
  Value<int> barangId,
  Value<String?> syncId,
  Value<DateTime> deletedAt,
});

class $$DeletedBarangTableFilterComposer
    extends Composer<_$AppDatabase, $DeletedBarangTable> {
  $$DeletedBarangTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get barangId => $composableBuilder(
      column: $table.barangId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$DeletedBarangTableOrderingComposer
    extends Composer<_$AppDatabase, $DeletedBarangTable> {
  $$DeletedBarangTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get barangId => $composableBuilder(
      column: $table.barangId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$DeletedBarangTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeletedBarangTable> {
  $$DeletedBarangTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get barangId =>
      $composableBuilder(column: $table.barangId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$DeletedBarangTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DeletedBarangTable,
    DeletedBarangData,
    $$DeletedBarangTableFilterComposer,
    $$DeletedBarangTableOrderingComposer,
    $$DeletedBarangTableAnnotationComposer,
    $$DeletedBarangTableCreateCompanionBuilder,
    $$DeletedBarangTableUpdateCompanionBuilder,
    (
      DeletedBarangData,
      BaseReferences<_$AppDatabase, $DeletedBarangTable, DeletedBarangData>
    ),
    DeletedBarangData,
    PrefetchHooks Function()> {
  $$DeletedBarangTableTableManager(_$AppDatabase db, $DeletedBarangTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeletedBarangTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeletedBarangTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeletedBarangTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> barangId = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
            Value<DateTime> deletedAt = const Value.absent(),
          }) =>
              DeletedBarangCompanion(
            id: id,
            barangId: barangId,
            syncId: syncId,
            deletedAt: deletedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int barangId,
            Value<String?> syncId = const Value.absent(),
            Value<DateTime> deletedAt = const Value.absent(),
          }) =>
              DeletedBarangCompanion.insert(
            id: id,
            barangId: barangId,
            syncId: syncId,
            deletedAt: deletedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DeletedBarangTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DeletedBarangTable,
    DeletedBarangData,
    $$DeletedBarangTableFilterComposer,
    $$DeletedBarangTableOrderingComposer,
    $$DeletedBarangTableAnnotationComposer,
    $$DeletedBarangTableCreateCompanionBuilder,
    $$DeletedBarangTableUpdateCompanionBuilder,
    (
      DeletedBarangData,
      BaseReferences<_$AppDatabase, $DeletedBarangTable, DeletedBarangData>
    ),
    DeletedBarangData,
    PrefetchHooks Function()>;
typedef $$DeletedKategoriTableCreateCompanionBuilder = DeletedKategoriCompanion
    Function({
  Value<int> id,
  required int kategoriId,
  Value<String?> syncId,
  Value<DateTime> deletedAt,
});
typedef $$DeletedKategoriTableUpdateCompanionBuilder = DeletedKategoriCompanion
    Function({
  Value<int> id,
  Value<int> kategoriId,
  Value<String?> syncId,
  Value<DateTime> deletedAt,
});

class $$DeletedKategoriTableFilterComposer
    extends Composer<_$AppDatabase, $DeletedKategoriTable> {
  $$DeletedKategoriTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get kategoriId => $composableBuilder(
      column: $table.kategoriId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$DeletedKategoriTableOrderingComposer
    extends Composer<_$AppDatabase, $DeletedKategoriTable> {
  $$DeletedKategoriTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get kategoriId => $composableBuilder(
      column: $table.kategoriId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncId => $composableBuilder(
      column: $table.syncId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$DeletedKategoriTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeletedKategoriTable> {
  $$DeletedKategoriTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get kategoriId => $composableBuilder(
      column: $table.kategoriId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$DeletedKategoriTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DeletedKategoriTable,
    DeletedKategoriData,
    $$DeletedKategoriTableFilterComposer,
    $$DeletedKategoriTableOrderingComposer,
    $$DeletedKategoriTableAnnotationComposer,
    $$DeletedKategoriTableCreateCompanionBuilder,
    $$DeletedKategoriTableUpdateCompanionBuilder,
    (
      DeletedKategoriData,
      BaseReferences<_$AppDatabase, $DeletedKategoriTable, DeletedKategoriData>
    ),
    DeletedKategoriData,
    PrefetchHooks Function()> {
  $$DeletedKategoriTableTableManager(
      _$AppDatabase db, $DeletedKategoriTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeletedKategoriTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeletedKategoriTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeletedKategoriTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> kategoriId = const Value.absent(),
            Value<String?> syncId = const Value.absent(),
            Value<DateTime> deletedAt = const Value.absent(),
          }) =>
              DeletedKategoriCompanion(
            id: id,
            kategoriId: kategoriId,
            syncId: syncId,
            deletedAt: deletedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int kategoriId,
            Value<String?> syncId = const Value.absent(),
            Value<DateTime> deletedAt = const Value.absent(),
          }) =>
              DeletedKategoriCompanion.insert(
            id: id,
            kategoriId: kategoriId,
            syncId: syncId,
            deletedAt: deletedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DeletedKategoriTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DeletedKategoriTable,
    DeletedKategoriData,
    $$DeletedKategoriTableFilterComposer,
    $$DeletedKategoriTableOrderingComposer,
    $$DeletedKategoriTableAnnotationComposer,
    $$DeletedKategoriTableCreateCompanionBuilder,
    $$DeletedKategoriTableUpdateCompanionBuilder,
    (
      DeletedKategoriData,
      BaseReferences<_$AppDatabase, $DeletedKategoriTable, DeletedKategoriData>
    ),
    DeletedKategoriData,
    PrefetchHooks Function()>;
typedef $$PendingStockDeltasTableCreateCompanionBuilder
    = PendingStockDeltasCompanion Function({
  required String barangSyncId,
  required int delta,
  required String deltaId,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$PendingStockDeltasTableUpdateCompanionBuilder
    = PendingStockDeltasCompanion Function({
  Value<String> barangSyncId,
  Value<int> delta,
  Value<String> deltaId,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$PendingStockDeltasTableFilterComposer
    extends Composer<_$AppDatabase, $PendingStockDeltasTable> {
  $$PendingStockDeltasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get barangSyncId => $composableBuilder(
      column: $table.barangSyncId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get delta => $composableBuilder(
      column: $table.delta, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deltaId => $composableBuilder(
      column: $table.deltaId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$PendingStockDeltasTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingStockDeltasTable> {
  $$PendingStockDeltasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get barangSyncId => $composableBuilder(
      column: $table.barangSyncId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get delta => $composableBuilder(
      column: $table.delta, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deltaId => $composableBuilder(
      column: $table.deltaId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$PendingStockDeltasTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingStockDeltasTable> {
  $$PendingStockDeltasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get barangSyncId => $composableBuilder(
      column: $table.barangSyncId, builder: (column) => column);

  GeneratedColumn<int> get delta =>
      $composableBuilder(column: $table.delta, builder: (column) => column);

  GeneratedColumn<String> get deltaId =>
      $composableBuilder(column: $table.deltaId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PendingStockDeltasTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PendingStockDeltasTable,
    PendingStockDelta,
    $$PendingStockDeltasTableFilterComposer,
    $$PendingStockDeltasTableOrderingComposer,
    $$PendingStockDeltasTableAnnotationComposer,
    $$PendingStockDeltasTableCreateCompanionBuilder,
    $$PendingStockDeltasTableUpdateCompanionBuilder,
    (
      PendingStockDelta,
      BaseReferences<_$AppDatabase, $PendingStockDeltasTable, PendingStockDelta>
    ),
    PendingStockDelta,
    PrefetchHooks Function()> {
  $$PendingStockDeltasTableTableManager(
      _$AppDatabase db, $PendingStockDeltasTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingStockDeltasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingStockDeltasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingStockDeltasTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> barangSyncId = const Value.absent(),
            Value<int> delta = const Value.absent(),
            Value<String> deltaId = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PendingStockDeltasCompanion(
            barangSyncId: barangSyncId,
            delta: delta,
            deltaId: deltaId,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String barangSyncId,
            required int delta,
            required String deltaId,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PendingStockDeltasCompanion.insert(
            barangSyncId: barangSyncId,
            delta: delta,
            deltaId: deltaId,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PendingStockDeltasTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PendingStockDeltasTable,
    PendingStockDelta,
    $$PendingStockDeltasTableFilterComposer,
    $$PendingStockDeltasTableOrderingComposer,
    $$PendingStockDeltasTableAnnotationComposer,
    $$PendingStockDeltasTableCreateCompanionBuilder,
    $$PendingStockDeltasTableUpdateCompanionBuilder,
    (
      PendingStockDelta,
      BaseReferences<_$AppDatabase, $PendingStockDeltasTable, PendingStockDelta>
    ),
    PendingStockDelta,
    PrefetchHooks Function()>;
typedef $$StoreProfilesTableCreateCompanionBuilder = StoreProfilesCompanion
    Function({
  Value<int> id,
  required String namaToko,
  Value<String> alamat,
  Value<String> telepon,
  Value<String> pesanFooter,
  Value<bool> tampilkanNamaKasir,
  Value<bool> isSynced,
  Value<DateTime> updatedAt,
});
typedef $$StoreProfilesTableUpdateCompanionBuilder = StoreProfilesCompanion
    Function({
  Value<int> id,
  Value<String> namaToko,
  Value<String> alamat,
  Value<String> telepon,
  Value<String> pesanFooter,
  Value<bool> tampilkanNamaKasir,
  Value<bool> isSynced,
  Value<DateTime> updatedAt,
});

class $$StoreProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get namaToko => $composableBuilder(
      column: $table.namaToko, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alamat => $composableBuilder(
      column: $table.alamat, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get telepon => $composableBuilder(
      column: $table.telepon, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pesanFooter => $composableBuilder(
      column: $table.pesanFooter, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get tampilkanNamaKasir => $composableBuilder(
      column: $table.tampilkanNamaKasir,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$StoreProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get namaToko => $composableBuilder(
      column: $table.namaToko, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alamat => $composableBuilder(
      column: $table.alamat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get telepon => $composableBuilder(
      column: $table.telepon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pesanFooter => $composableBuilder(
      column: $table.pesanFooter, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get tampilkanNamaKasir => $composableBuilder(
      column: $table.tampilkanNamaKasir,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSynced => $composableBuilder(
      column: $table.isSynced, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$StoreProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoreProfilesTable> {
  $$StoreProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get namaToko =>
      $composableBuilder(column: $table.namaToko, builder: (column) => column);

  GeneratedColumn<String> get alamat =>
      $composableBuilder(column: $table.alamat, builder: (column) => column);

  GeneratedColumn<String> get telepon =>
      $composableBuilder(column: $table.telepon, builder: (column) => column);

  GeneratedColumn<String> get pesanFooter => $composableBuilder(
      column: $table.pesanFooter, builder: (column) => column);

  GeneratedColumn<bool> get tampilkanNamaKasir => $composableBuilder(
      column: $table.tampilkanNamaKasir, builder: (column) => column);

  GeneratedColumn<bool> get isSynced =>
      $composableBuilder(column: $table.isSynced, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StoreProfilesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $StoreProfilesTable,
    StoreProfile,
    $$StoreProfilesTableFilterComposer,
    $$StoreProfilesTableOrderingComposer,
    $$StoreProfilesTableAnnotationComposer,
    $$StoreProfilesTableCreateCompanionBuilder,
    $$StoreProfilesTableUpdateCompanionBuilder,
    (
      StoreProfile,
      BaseReferences<_$AppDatabase, $StoreProfilesTable, StoreProfile>
    ),
    StoreProfile,
    PrefetchHooks Function()> {
  $$StoreProfilesTableTableManager(_$AppDatabase db, $StoreProfilesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoreProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoreProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoreProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> namaToko = const Value.absent(),
            Value<String> alamat = const Value.absent(),
            Value<String> telepon = const Value.absent(),
            Value<String> pesanFooter = const Value.absent(),
            Value<bool> tampilkanNamaKasir = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              StoreProfilesCompanion(
            id: id,
            namaToko: namaToko,
            alamat: alamat,
            telepon: telepon,
            pesanFooter: pesanFooter,
            tampilkanNamaKasir: tampilkanNamaKasir,
            isSynced: isSynced,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String namaToko,
            Value<String> alamat = const Value.absent(),
            Value<String> telepon = const Value.absent(),
            Value<String> pesanFooter = const Value.absent(),
            Value<bool> tampilkanNamaKasir = const Value.absent(),
            Value<bool> isSynced = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              StoreProfilesCompanion.insert(
            id: id,
            namaToko: namaToko,
            alamat: alamat,
            telepon: telepon,
            pesanFooter: pesanFooter,
            tampilkanNamaKasir: tampilkanNamaKasir,
            isSynced: isSynced,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$StoreProfilesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $StoreProfilesTable,
    StoreProfile,
    $$StoreProfilesTableFilterComposer,
    $$StoreProfilesTableOrderingComposer,
    $$StoreProfilesTableAnnotationComposer,
    $$StoreProfilesTableCreateCompanionBuilder,
    $$StoreProfilesTableUpdateCompanionBuilder,
    (
      StoreProfile,
      BaseReferences<_$AppDatabase, $StoreProfilesTable, StoreProfile>
    ),
    StoreProfile,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BarangTableTableManager get barang =>
      $$BarangTableTableManager(_db, _db.barang);
  $$TransaksiTableTableManager get transaksi =>
      $$TransaksiTableTableManager(_db, _db.transaksi);
  $$DetailTransaksiTableTableManager get detailTransaksi =>
      $$DetailTransaksiTableTableManager(_db, _db.detailTransaksi);
  $$KategoriTableTableManager get kategori =>
      $$KategoriTableTableManager(_db, _db.kategori);
  $$DeletedBarangTableTableManager get deletedBarang =>
      $$DeletedBarangTableTableManager(_db, _db.deletedBarang);
  $$DeletedKategoriTableTableManager get deletedKategori =>
      $$DeletedKategoriTableTableManager(_db, _db.deletedKategori);
  $$PendingStockDeltasTableTableManager get pendingStockDeltas =>
      $$PendingStockDeltasTableTableManager(_db, _db.pendingStockDeltas);
  $$StoreProfilesTableTableManager get storeProfiles =>
      $$StoreProfilesTableTableManager(_db, _db.storeProfiles);
}
