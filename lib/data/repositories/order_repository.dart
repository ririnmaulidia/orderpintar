import 'package:fpdart/fpdart.dart'
    hide Order; // Hide Order dari fpdart biar gak bentrok
import 'package:drift/drift.dart';
import '../local/app_database.dart';

// Pastikan import ini mengarah ke file cart_item.dart yang benar
// Cek apakah filenya ada di folder models atau local?
import '../models/cart_item.dart';

// Class gabungan untuk menampilkan di List
class OrderWithCustomer {
  final Order order; // Jika merah, coba ganti jadi 'OrdersData'
  final Customer? customer; // Jika merah, coba ganti jadi 'CustomersData'
  final int totalItems;
  final int totalPrice;

  OrderWithCustomer({
    required this.order,
    this.customer,
    required this.totalItems,
    required this.totalPrice,
  });
}

class OrderRepository {
  final AppDatabase _db;

  OrderRepository(this._db);

  // 1. Buat Order Baru
  Future<Either<String, int>> createOrder({
    required int customerId,
    required DateTime targetDate,
    String? note,
    required List<CartItem> items,
  }) async {
    return _db.transaction(() async {
      try {
        // Simpan Header
        final orderId = await _db.into(_db.orders).insert(OrdersCompanion(
              customerId: Value(customerId),
              orderDate: Value(targetDate),
              note: Value(note),
              isFinished: const Value(false),
            ));

        // Simpan Items
        for (var item in items) {
          await _db.into(_db.orderItems).insert(OrderItemsCompanion(
                orderId: Value(orderId),
                productId: Value(item.productId),
                quantity: Value(item.quantity),
                priceAtMoment: Value(item.price),
              ));
        }

        return Right(orderId);
      } catch (e) {
        return Left('Gagal membuat order: $e');
      }
    });
  }

  // 2. Ambil Semua Order
  Future<Either<String, List<OrderWithCustomer>>> getOrders() async {
    try {
      final query = _db.select(_db.orders).join([
        leftOuterJoin(
            _db.customers, _db.customers.id.equalsExp(_db.orders.customerId)),
      ]);

      query.orderBy([OrderingTerm(expression: _db.orders.orderDate)]);

      final rows = await query.get();
      List<OrderWithCustomer> results = [];

      for (var row in rows) {
        final orderData = row.readTable(_db.orders);
        final customerData = row.readTableOrNull(_db.customers);

        final itemsQuery = await (_db.select(_db.orderItems)
              ..where((t) => t.orderId.equals(orderData.id)))
            .get();

        int totalQty = 0;
        int totalPrice = 0;
        for (var item in itemsQuery) {
          totalQty += item.quantity;
          totalPrice += (item.quantity * item.priceAtMoment);
        }

        results.add(OrderWithCustomer(
          order: orderData,
          customer: customerData,
          totalItems: totalQty,
          totalPrice: totalPrice,
        ));
      }

      return Right(results);
    } catch (e) {
      return Left('Gagal mengambil data order: $e');
    }
  }

  // 3. Update Status
  Future<Either<String, bool>> toggleStatus(
      int orderId, bool isFinished) async {
    try {
      await (_db.update(_db.orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(isFinished: Value(isFinished)),
      );
      return const Right(true);
    } catch (e) {
      return Left('Gagal update status: $e');
    }
  }

  // 4. Hapus Order
  Future<Either<String, int>> deleteOrder(int orderId) async {
    try {
      final result = await (_db.delete(_db.orders)
            ..where((t) => t.id.equals(orderId)))
          .go();
      return Right(result);
    } catch (e) {
      return Left('Gagal menghapus order: $e');
    }
  }

  // 5. [BARU] Ambil Detail Item Barang (Untuk Nota WA & Halaman Detail)
  Future<List<CartItem>> getOrderItems(int orderId) async {
    // Join tabel orderItems dengan tabel products untuk dapat nama barangnya
    final query = _db.select(_db.orderItems).join([
      innerJoin(
          _db.products, _db.products.id.equalsExp(_db.orderItems.productId))
    ]);

    // Filter berdasarkan ID Order
    query.where(_db.orderItems.orderId.equals(orderId));

    final rows = await query.get();

    // Ubah hasil database menjadi list CartItem
    return rows.map((row) {
      final item = row.readTable(_db.orderItems);
      final product = row.readTable(_db.products);

      return CartItem(
        productId: product.id,
        productName: product.name,
        quantity: item.quantity,
        price: item.priceAtMoment,
      );
    }).toList();
  }
}
