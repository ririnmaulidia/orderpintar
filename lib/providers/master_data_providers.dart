import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/local/app_database.dart';
import '../data/repositories/customer_repository.dart';
import '../data/repositories/product_repository.dart';
import 'database_provider.dart';

part 'master_data_providers.g.dart';

// --- REPOSITORY PROVIDERS ---

@riverpod
CustomerRepository customerRepository(CustomerRepositoryRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return CustomerRepository(db);
}

@riverpod
ProductRepository productRepository(ProductRepositoryRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return ProductRepository(db);
}

// --- CONTROLLERS ---

// 1. Customer Controller
@riverpod
class CustomerList extends _$CustomerList {
  @override
  Future<List<Customer>> build() async {
    final repo = ref.read(customerRepositoryProvider);
    final result = await repo.getCustomers();

    return result.fold(
      (errorMessage) => throw Exception(errorMessage),
      (data) => data,
    );
  }

  Future<void> add(String name, String? phone) async {
    final repo = ref.read(customerRepositoryProvider);
    state = const AsyncValue.loading();

    final result = await repo.addCustomer(name, phone);

    result.fold(
      (error) {
        ref.read(loggerProvider).e(error);
        state = AsyncValue.error(error, StackTrace.current);
      },
      (success) {
        ref.invalidateSelf();
      },
    );
  }

  Future<void> delete(int id) async {
    final repo = ref.read(customerRepositoryProvider);
    final result = await repo.deleteCustomer(id);

    result.fold(
      (l) => ref.read(loggerProvider).e(l),
      (r) => ref.invalidateSelf(),
    );
  }
}

// 2. Product Controller
@riverpod
class ProductList extends _$ProductList {
  @override
  Future<List<Product>> build() async {
    final repo = ref.read(productRepositoryProvider);
    final result = await repo.getProducts();

    return result.fold(
      (l) => throw Exception(l),
      (r) => r,
    );
  }

  Future<void> add(String name, int price) async {
    final repo = ref.read(productRepositoryProvider);
    state = const AsyncValue.loading();

    final result = await repo.addProduct(name, price);

    result.fold(
      (l) {
        ref.read(loggerProvider).e(l);
        state = AsyncValue.error(l, StackTrace.current);
      },
      (r) => ref.invalidateSelf(),
    );
  }

  Future<void> delete(int id) async {
    final repo = ref.read(productRepositoryProvider);
    await repo.deleteProduct(id);
    ref.invalidateSelf();
  }
}
