import 'package:riverpod_annotation/riverpod_annotation.dart';
// Pastikan path import ini benar sesuai folder Anda
import '../data/models/cart_item.dart';
import '../data/repositories/order_repository.dart';
import 'database_provider.dart';

part 'order_providers.g.dart';

// --- REPOSITORY PROVIDER ---
@riverpod
OrderRepository orderRepository(OrderRepositoryRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return OrderRepository(db);
}

// --- CONTROLLER (LOGIC UTAMA) ---
@riverpod
class OrderList extends _$OrderList {
  @override
  Future<List<OrderWithCustomer>> build() async {
    final repo = ref.read(orderRepositoryProvider);
    final result = await repo.getOrders();

    // Membuka bungkus Either dari fpdart
    return result.fold((l) => throw Exception(l), (r) => r);
  }

  Future<void> createOrder({
    required int customerId,
    required DateTime targetDate,
    String? note,
    required List<CartItem> items,
  }) async {
    final repo = ref.read(orderRepositoryProvider);

    // Set status loading agar UI tahu sedang proses
    state = const AsyncValue.loading();

    final result = await repo.createOrder(
      customerId: customerId,
      targetDate: targetDate,
      note: note,
      items: items,
    );

    result.fold(
      (l) {
        // Jika gagal, kembalikan state error
        state = AsyncValue.error(l, StackTrace.current);
      },
      (r) {
        // Jika sukses, refresh list order
        ref.invalidateSelf();
      },
    );
  }

  Future<void> toggleStatus(int orderId, bool currentStatus) async {
    final repo = ref.read(orderRepositoryProvider);
    await repo.toggleStatus(orderId, !currentStatus);
    ref.invalidateSelf();
  }

  Future<void> delete(int orderId) async {
    final repo = ref.read(orderRepositoryProvider);
    await repo.deleteOrder(orderId);
    ref.invalidateSelf();
  }
}

// ✅ TAMBAHAN BARU: PROVIDER UNTUK AMBIL ITEM DETAIL ORDER
// Provider ini bersifat 'AutoDispose' & 'Family' otomatis karena ada parameter orderId
@riverpod
Future<List<CartItem>> orderItems(OrderItemsRef ref, int orderId) async {
  final repo = ref.watch(orderRepositoryProvider);
  // Mengambil detail barang dari repository
  return await repo.getOrderItems(orderId);
}
