import 'package:fpdart/fpdart.dart';
import 'package:drift/drift.dart';
import '../local/app_database.dart';

class CustomerRepository {
  final AppDatabase _db;

  CustomerRepository(this._db);

  // 1. Ambil semua data (Get All)
  // Return type: Either<String, List<Customer>>
  // Kiri (Left) = Pesan Error, Kanan (Right) = Data Sukses
  Future<Either<String, List<Customer>>> getCustomers() async {
    try {
      final query = _db.select(
        _db.customers,
      )..orderBy([(t) => OrderingTerm(expression: t.name)]); // Urutkan nama A-Z

      final result = await query.get();
      return Right(result);
    } catch (e) {
      return Left('Gagal mengambil data pelanggan: $e');
    }
  }

  // 2. Tambah data (Create)
  Future<Either<String, int>> addCustomer(String name, String? phone) async {
    try {
      final companion = CustomersCompanion(
        name: Value(name),
        phone: Value(phone),
      );
      final id = await _db.into(_db.customers).insert(companion);
      return Right(id);
    } catch (e) {
      return Left('Gagal menambah pelanggan: $e');
    }
  }

  // 3. Hapus data (Delete)
  Future<Either<String, int>> deleteCustomer(int id) async {
    try {
      final result = await (_db.delete(
        _db.customers,
      )..where((t) => t.id.equals(id))).go();
      return Right(result);
    } catch (e) {
      return Left('Gagal menghapus pelanggan: $e');
    }
  }
}
