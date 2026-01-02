import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../providers/order_providers.dart';
import '../../data/repositories/order_repository.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderState = ref.watch(orderListProvider);
    final currency =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('EEE, d MMM yyyy', 'id_ID');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Rekapan'),
        centerTitle: true,
      ),
      body: orderState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (allOrders) {
          if (allOrders.isEmpty) {
            return const Center(child: Text('Belum ada data transaksi.'));
          }

          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);

          // --- FILTER DATA ---
          // 1. Selesai (Omzet Masuk)
          final completedOrders =
              allOrders.where((o) => o.order.isFinished).toList();
          final totalOmzet =
              completedOrders.fold(0, (sum, o) => sum + o.totalPrice);

          // 2. Pending (Potensi)
          final pendingOrders =
              allOrders.where((o) => !o.order.isFinished).toList();
          final potentialOmzet =
              pendingOrders.fold(0, (sum, o) => sum + o.totalPrice);

          // 3. Urgent (Deadline dekat / Telat)
          final urgentOrders = pendingOrders.where((o) {
            final diff = o.order.orderDate.difference(today).inDays;
            return diff <= 3;
          }).toList();
          urgentOrders
              .sort((a, b) => a.order.orderDate.compareTo(b.order.orderDate));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- BARIS 1 ---
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Total Omzet (Selesai)',
                        value: currency.format(totalOmzet),
                        color: Colors.green,
                        icon: Icons.monetization_on,
                        // SAAT DIKLIK: Buka detail Completed
                        onTap: () => context.push('/report-detail', extra: {
                          'title': 'Rincian Omzet (Selesai)',
                          'orders': completedOrders,
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Potensi (Belum Lunas)',
                        value: currency.format(potentialOmzet),
                        color: Colors.orange,
                        icon: Icons.pending_actions,
                        // SAAT DIKLIK: Buka detail Pending
                        onTap: () => context.push('/report-detail', extra: {
                          'title': 'Rincian Order Pending',
                          'orders': pendingOrders,
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // --- BARIS 2 ---
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Order Selesai',
                        value: '${completedOrders.length} Trx',
                        color: Colors.blue,
                        icon: Icons.check_circle,
                        onTap: () => context.push('/report-detail', extra: {
                          'title': 'List Order Selesai',
                          'orders': completedOrders,
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Order Pending',
                        value: '${pendingOrders.length} Trx',
                        color: Colors.redAccent,
                        icon: Icons.hourglass_bottom,
                        onTap: () => context.push('/report-detail', extra: {
                          'title': 'List Order Pending',
                          'orders': pendingOrders,
                        }),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // --- PENGINGAT ---
                const Text("⚠️ Perlu Perhatian (Deadline)",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),

                if (urgentOrders.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 10),
                        Expanded(
                            child: Text("Aman! Tidak ada orderan mendesak.")),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: urgentOrders.length,
                    itemBuilder: (context, index) {
                      final item = urgentOrders[index];
                      final deadline = item.order.orderDate;
                      final diff = deadline.difference(today).inDays;

                      String statusText;
                      Color statusColor;

                      if (diff < 0) {
                        statusText = "TERLAMBAT ${diff.abs()} Hari!";
                        statusColor = Colors.red;
                      } else if (diff == 0) {
                        statusText = "HARI INI!";
                        statusColor = Colors.red;
                      } else {
                        statusText = "$diff Hari Lagi";
                        statusColor = Colors.orange;
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.red,
                            child:
                                Icon(Icons.priority_high, color: Colors.white),
                          ),
                          title: Text(item.customer?.name ?? 'Tanpa Nama',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  "${item.totalItems} Barang • ${currency.format(item.totalPrice)}"),
                              Text("Deadline: ${dateFormat.format(deadline)}"),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(8)),
                            child: Text(statusText,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 11)),
                          ),
                          onTap: () =>
                              context.push('/detail-order', extra: item),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 50),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Widget Kotak Ringkasan (Bisa Diklik)
class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap; // Callback buat klik

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      color: color, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
