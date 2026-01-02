import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
// Import Repository agar komputer kenal tipe data 'OrderWithCustomer'
import '../../data/repositories/order_repository.dart';

class ReportDetailScreen extends StatelessWidget {
  // Kita butuh 2 data kiriman: Judul Halaman & List Orderannya
  final String title;
  final List<OrderWithCustomer> orders;

  const ReportDetailScreen({
    super.key,
    required this.title,
    required this.orders,
  });

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy • HH:mm', 'id_ID');

    return Scaffold(
      appBar: AppBar(
        title: Text(title), // Judul sesuai kotak yang diklik
      ),
      body: orders.isEmpty
          ? const Center(child: Text("Tidak ada data."))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final item = orders[index];
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    // Nomor urut di kiri
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade50,
                      child: Text("${index + 1}"),
                    ),
                    title: Text(
                      item.customer?.name ?? 'Tanpa Nama',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dateFormat.format(item.order.orderDate)),
                        Text("${item.totalItems} Barang"),
                      ],
                    ),
                    // Harga di kanan
                    trailing: Text(
                      currency.format(item.totalPrice),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.green,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
