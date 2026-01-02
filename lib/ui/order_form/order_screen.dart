import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

// Pastikan path import ini sesuai dengan struktur foldermu
import '../../data/models/cart_item.dart';
import '../../providers/master_data_providers.dart';
import '../../providers/order_providers.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  int? _selectedCustomerId;
  DateTime _selectedDate = DateTime.now();
  final _noteController = TextEditingController();

  // Keranjang belanja sementara
  final List<CartItem> _cart = [];

  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    // Memantau state pelanggan & order
    final customerState = ref.watch(customerListProvider);

    // Kita pantau state orderList untuk melihat apakah sedang loading/error saat simpan
    final orderState = ref.watch(orderListProvider);
    final isLoading = orderState.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Order Baru'),
        actions: [
          // Jika sedang loading simpan, munculkan putaran loading
          if (isLoading)
            const Center(
                child: Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: CircularProgressIndicator(color: Colors.white),
            ))
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveOrder,
              tooltip: 'Simpan Order',
            )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. PILIH PELANGGAN
            const Text('Pelanggan:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            customerState.when(
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text('Error: $err',
                  style: const TextStyle(color: Colors.red)),
              data: (customers) {
                if (customers.isEmpty) {
                  return const Text(
                      'Belum ada pelanggan. Tambah dulu di menu Pelanggan!');
                }

                return DropdownButtonFormField<int>(
                  value: _selectedCustomerId,
                  isExpanded: true,
                  hint: const Text('Pilih Nama Pelanggan'),
                  items: customers.map((c) {
                    return DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setState(() => _selectedCustomerId = value),
                  decoration:
                      const InputDecoration(border: OutlineInputBorder()),
                );
              },
            ),

            const SizedBox(height: 20),

            // 2. PILIH TANGGAL
            const Text('Tanggal Order:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                      .format(_selectedDate),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 3. DAFTAR BARANG
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Barang Pesanan:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_cart.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(child: Text('Belum ada barang dipilih')),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _cart.length,
                itemBuilder: (context, index) {
                  final item = _cart[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(item.productName),
                      subtitle: Text(
                          '${item.quantity} x ${_currency.format(item.price)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _currency.format(item.total),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () =>
                                setState(() => _cart.removeAt(index)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            // Total Harga
            if (_cart.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: ${_currency.format(_cart.fold(0, (sum, item) => sum + item.total))}',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // 4. CATATAN
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Catatan Tambahan',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // --- LOGIC ---

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showAddProductDialog() {
    int? tempProductId;
    int tempQty = 1;
    final qtyController = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tambah Produk'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dropdown Produk
              Consumer(
                builder: (context, ref, _) {
                  final productState = ref.watch(productListProvider);
                  return productState.when(
                      loading: () => const CircularProgressIndicator(),
                      error: (e, _) => Text('Gagal load produk: $e'),
                      data: (products) {
                        if (products.isEmpty) return const Text("Kosong");
                        return DropdownButtonFormField<int>(
                          isExpanded: true,
                          hint: const Text('Pilih Produk'),
                          items: products
                              .map((p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                        '${p.name} (${_currency.format(p.price)})'),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            tempProductId = val;
                          },
                        );
                      });
                },
              ),
              const SizedBox(height: 10),
              // Input Qty
              TextField(
                controller: qtyController,
                decoration: const InputDecoration(labelText: 'Jumlah (Qty)'),
                keyboardType: TextInputType.number,
                onChanged: (val) => tempQty = int.tryParse(val) ?? 1,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (tempProductId != null) {
                  // Ambil data produk lengkap dari provider
                  final products = ref.read(productListProvider).value;
                  if (products != null) {
                    final selectedProduct = products.firstWhere(
                        (p) => p.id == tempProductId,
                        orElse: () => products.first // Fallback aman
                        );

                    setState(() {
                      _cart.add(CartItem(
                        productId: selectedProduct.id,
                        productName: selectedProduct.name,
                        quantity: tempQty,
                        price: selectedProduct.price,
                      ));
                    });
                    Navigator.pop(context);
                  }
                }
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  // ✅ PERBAIKAN UTAMA DI SINI (ASYNC - AWAIT)
  void _saveOrder() async {
    // 1. Validasi Input
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilih pelanggan dulu!')));
      return;
    }
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih barang minimal satu!')));
      return;
    }

    // 2. Eksekusi Simpan (Tunggu sampai selesai / await)
    // Kita panggil notifier createOrder
    await ref.read(orderListProvider.notifier).createOrder(
          customerId: _selectedCustomerId!,
          targetDate: _selectedDate,
          items: _cart,
          note: _noteController.text,
        );

    // 3. Cek Hasilnya
    if (!mounted) return; // Pastikan layar belum ditutup manual

    final state = ref.read(orderListProvider);

    if (state.hasError) {
      // Jika Gagal
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal menyimpan: ${state.error}'),
        backgroundColor: Colors.red,
      ));
    } else {
      // Jika Sukses
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Orderan BERHASIL disimpan!'),
        backgroundColor: Colors.green,
      ));
      context.pop(); // Kembali ke halaman list order
    }
  }
}
