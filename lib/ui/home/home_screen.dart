import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../providers/order_providers.dart';
import '../../data/repositories/order_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderState = ref.watch(orderListProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Daftar Orderan'),
          centerTitle: true,
          bottom: const TabBar(
            indicatorColor: Colors.blue,
            tabs: [Tab(text: 'Dalam Proses'), Tab(text: 'Riwayat Selesai')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/create-order'),
          label: const Text('Order Baru'),
          icon: const Icon(Icons.add),
        ),
        body: orderState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (allOrders) {
            if (allOrders.isEmpty) {
              return const Center(child: Text('Belum ada data orderan.'));
            }
            // Pisah data
            final activeOrders =
                allOrders.where((o) => !o.order.isFinished).toList();
            final finishedOrders =
                allOrders.where((o) => o.order.isFinished).toList();
            // Sort
            activeOrders
                .sort((a, b) => a.order.orderDate.compareTo(b.order.orderDate));
            finishedOrders
                .sort((a, b) => b.order.orderDate.compareTo(a.order.orderDate));

            return TabBarView(
              children: [
                _OrderListView(
                    orders: activeOrders, isHistory: false, ref: ref),
                _OrderListView(
                    orders: finishedOrders, isHistory: true, ref: ref),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OrderListView extends StatelessWidget {
  final List<OrderWithCustomer> orders;
  final bool isHistory;
  final WidgetRef ref;

  const _OrderListView(
      {required this.orders, required this.isHistory, required this.ref});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(
          child: Text('Kosong', style: TextStyle(color: Colors.grey)));
    }

    final currency =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    // Format tanggal menampilkan Jam juga
    final dateFormat = DateFormat('EEEE, d MMM yyyy • HH:mm', 'id_ID');
    final now = DateTime.now();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80, top: 10),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final item = orders[index];
        final deadline = item.order.orderDate;
        final diff =
            deadline.difference(now).inDays; // Hitung selisih real-time

        bool isLate = !isHistory &&
            now.isAfter(deadline); // Logic telat diperbaiki pakai jam

        Color statusColor =
            isHistory ? Colors.green : (isLate ? Colors.red : Colors.blue);
        String statusText = isHistory
            ? "Selesai"
            : (isLate
                ? "TERLAMBAT!"
                : "Deadline: ${dateFormat.format(deadline)}");

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: InkWell(
            onTap: () => context.push('/detail-order', extra: item),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: statusColor.withOpacity(0.1),
                        child: Icon(isHistory ? Icons.check : Icons.timer,
                            color: statusColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.customer?.name ?? 'Tanpa Nama',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(
                                "${item.totalItems} Barang • ${currency.format(item.totalPrice)}"),
                            const SizedBox(height: 4),
                            // Tampilkan deadline lengkap dengan jam
                            Text(statusText,
                                style: TextStyle(
                                    color: statusColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // TOMBOL HAPUS (KIRI) 🗑️
                      IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: "Hapus Order",
                        onPressed: () => _showDeleteDialog(context, item),
                      ),

                      // TOMBOL SELESAI/BATAL (KANAN)
                      if (!isHistory)
                        ElevatedButton.icon(
                          onPressed: () =>
                              _showConfirmDialog(context, item, true),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Selesaikan'),
                        )
                      else
                        TextButton.icon(
                          onPressed: () =>
                              _showConfirmDialog(context, item, false),
                          icon: const Icon(Icons.undo,
                              size: 16, color: Colors.grey),
                          label: const Text('Batal Selesai'),
                        )
                    ],
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // DIALOG HAPUS 🗑️
  void _showDeleteDialog(BuildContext context, OrderWithCustomer item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Order?'),
        content: Text(
            'Orderan atas nama "${item.customer?.name}" akan dihapus permanen. Data tidak bisa kembali.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              ref.read(orderListProvider.notifier).delete(item.order.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Order berhasil dihapus.')));
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // DIALOG STATUS
  void _showConfirmDialog(
      BuildContext context, OrderWithCustomer item, bool markAsDone) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(markAsDone ? 'Selesaikan?' : 'Batalkan Selesai?'),
        content: Text(
            markAsDone ? 'Masuk ke Laporan Omzet?' : 'Kembalikan ke proses?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(orderListProvider.notifier)
                  .toggleStatus(item.order.id, !markAsDone);
              Navigator.pop(context);
            },
            child: const Text('Ya'),
          ),
        ],
      ),
    );
  }
}
