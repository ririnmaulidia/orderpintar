import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// Bagian ini wajib untuk code generation
part 'app_database.g.dart';

// --- DEFINISI TABEL ---

// 1. Tabel Pelanggan
class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()(); // Boleh kosong
}

// 2. Tabel Produk (Master Data)
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get price => integer()(); // Harga default
}

// 3. Tabel Order (Header)
class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Relasi ke Customer
  IntColumn get customerId => integer().references(Customers, #id)();
  DateTimeColumn get orderDate => dateTime()(); // Tanggal PO
  TextColumn get note => text().nullable()();
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 4. Tabel Detail Item
class OrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Relasi ke Order dan Product
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.cascade)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer()();
  IntColumn get priceAtMoment =>
      integer()(); // Harga saat deal (takut harga master berubah)
}

// --- KONFIGURASI DATABASE ---

@DriftDatabase(tables: [Customers, Products, Orders, OrderItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

// Fungsi untuk membuka koneksi ke file database di HP
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'preorder_app.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
