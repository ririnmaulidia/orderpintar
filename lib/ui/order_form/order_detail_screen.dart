import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/repositories/order_repository.dart';
import '../../providers/order_providers.dart';

class OrderDetailScreen extends ConsumerWidget {
  // Kita terima data Header Order dari halaman sebelumnya
  final OrderWithCustomer orderData;

  const OrderDetailScreen({super.key, required this.orderData});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = orderData.order;
    final customerName = orderData.customer?.name ?? 'Tanpa Nama';

    // Format Uang & Tanggal
    final currency =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMMM yyyy, HH:mm');

    // Panggil Provider yang baru kita buat untuk ambil daftar barang
    final itemsAsync = ref.watch(orderItemsProvider(order.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Order')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- HEADER INFO ---
            const Text('Pelanggan:', style: TextStyle(color: Colors.grey)),
            Text(customerName,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            const Text('Tanggal:', style: TextStyle(color: Colors.grey)),
            Text(dateFormat.format(order.orderDate),
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),

            const Divider(),
            const Text('Daftar Barang:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            // --- LIST BARANG (Dari Database) ---
            itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text('Error: $err'),
              data: (items) {
                if (items.isEmpty) return const Text('Tidak ada barang.');
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.productName),
                      subtitle: Text(
                          '${item.quantity} x ${currency.format(item.price)}'),
                      trailing: Text(
                        currency.format(item.total),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                );
              },
            ),

            const Divider(thickness: 2),

            // --- TOTAL HARGA ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTAL BAYAR',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  currency.format(orderData.totalPrice),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green),
                ),
              ],
            ),

            // --- CATATAN (Jika Ada) ---
            if (order.note != null && order.note!.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Catatan:', style: TextStyle(color: Colors.grey)),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.yellow.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade100),
                ),
                child: Text(order.note!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
