import 'package:fpdart/fpdart.dart';
import 'package:drift/drift.dart';
import '../local/app_database.dart';

class ProductRepository {
  final AppDatabase _db;

  ProductRepository(this._db);

  // 1. Get All Products
  Future<Either<String, List<Product>>> getProducts() async {
    try {
      final query = _db.select(_db.products)
        ..orderBy([(t) => OrderingTerm(expression: t.name)]);

      final result = await query.get();
      return Right(result);
    } catch (e) {
      return Left('Gagal mengambil data produk: $e');
    }
  }

  // 2. Add Product
  Future<Either<String, int>> addProduct(String name, int price) async {
    try {
      final companion = ProductsCompanion(
        name: Value(name),
        price: Value(price),
      );
      final id = await _db.into(_db.products).insert(companion);
      return Right(id);
    } catch (e) {
      return Left('Gagal menambah produk: $e');
    }
  }

  // 3. Delete Product
  Future<Either<String, int>> deleteProduct(int id) async {
    try {
      final result = await (_db.delete(
        _db.products,
      )..where((t) => t.id.equals(id))).go();
      return Right(result);
    } catch (e) {
      return Left('Gagal menghapus produk: $e');
    }
  }
}
