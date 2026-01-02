import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Untuk cek status premium

// Pastikan path ini sesuai dengan struktur folder Anda
import '../../data/models/cart_item.dart';
import '../../providers/master_data_providers.dart';
import '../../providers/order_providers.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  // Status Premium (Default false, nanti dicek di initState)
  bool isPremium = false;

  // Variabel Form
  int? _selectedCustomerId;
  DateTime _selectedDate = DateTime.now(); // Menyimpan Tanggal + Jam
  final _noteController = TextEditingController();

  // List Belanjaan (Keranjang Sementara)
  final List<CartItem> _cart = [];

  // Formatter Rupiah
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _checkPremiumStatus(); // Cek status saat halaman dibuka
  }

  // Cek apakah user sudah Premium (disimpan di HP)
  Future<void> _checkPremiumStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isPremium = prefs.getBool('is_premium_user') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ambil data pelanggan untuk dropdown
    final customerState = ref.watch(customerListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Order Baru'),
        actions: [
          // Tombol Simpan (Centang)
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Simpan Order',
            onPressed: _saveOrder,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- STATUS AKUN (Info Kecil) ---
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isPremium ? Colors.amber.shade100 : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: isPremium ? Colors.amber : Colors.grey),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                      isPremium
                          ? Icons.workspace_premium
                          : Icons.person_outline,
                      size: 18,
                      color: isPremium ? Colors.orange[800] : Colors.black54),
                  const SizedBox(width: 8),
                  Text(
                    isPremium
                        ? "Akun Premium (Unlimited)"
                        : "Akun Gratis (Limit 10)",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isPremium ? Colors.orange[900] : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            // 1. DROPDOWN PELANGGAN
            const Text('Pelanggan:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            customerState.when(
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text('Error: $err'),
              data: (customers) {
                if (customers.isEmpty) {
                  return const Text(
                      'Belum ada pelanggan. Input di menu Pelanggan dulu.');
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
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // 2. INPUT TANGGAL & JAM
            const Text('Deadline (Tgl & Jam):',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDateTime,
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  suffixIcon:
                      Icon(Icons.access_time_filled, color: Colors.blue),
                ),
                child: Text(
                  // Format: Senin, 8 Des 2025 • 14:30
                  DateFormat('EEEE, d MMM yyyy • HH:mm', 'id_ID')
                      .format(_selectedDate),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 3. DAFTAR BARANG
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Daftar Barang:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Tampilan List Barang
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
                            onPressed: () {
                              setState(() {
                                _cart.removeAt(index);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            // Tampilan Total Harga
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
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // --- LOGIC FUNGSI ---

  // 1. Pilih Tanggal + Jam
  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
    );

    if (date == null) return;

    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );

    if (time == null) return;

    setState(() {
      _selectedDate =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  // 2. Popup Tambah Barang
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
              Consumer(
                builder: (context, ref, _) {
                  final productState = ref.watch(productListProvider);
                  return productState.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (e, _) => Text('Error: $e'),
                    data: (products) => DropdownButtonFormField<int>(
                      isExpanded: true,
                      hint: const Text('Pilih Produk'),
                      items: products
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                    '${p.name} (${_currency.format(p.price)})'),
                              ))
                          .toList(),
                      onChanged: (val) => tempProductId = val,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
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
                  final productList = ref.read(productListProvider).value!;
                  final selectedProduct =
                      productList.firstWhere((p) => p.id == tempProductId);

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
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  // 3. Simpan Order (Dengan Cek Limit & Redirect ke Upgrade)
  Future<void> _saveOrder() async {
    // A. Validasi
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pilih pelanggan dulu!'), backgroundColor: Colors.red));
      return;
    }
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pilih barang minimal satu!'),
          backgroundColor: Colors.red));
      return;
    }

    // B. CEK LIMIT PREMIUM
    final currentOrders = ref.read(orderListProvider).valueOrNull ?? [];

    // Jika BUKAN Premium DAN Order >= 10, STOP!
    if (!isPremium && currentOrders.length >= 10) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.workspace_premium, color: Colors.orange),
              SizedBox(width: 8),
              Text("Limit Tercapai"),
            ],
          ),
          content: const Text(
            "Akun Gratis dibatasi maksimal 10 order.\n\n"
            "Silakan Upgrade ke Premium untuk membuat order tanpa batas!",
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Batal")),
            // TOMBOL UPGRADE YANG BENAR
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white),
                onPressed: () {
                  Navigator.pop(context); // Tutup Popup
                  context.push('/upgrade'); // Pindah ke Halaman Upgrade
                },
                child: const Text("Beli Premium")),
          ],
        ),
      );
      return; // Berhenti di sini, jangan simpan
    }

    // C. SIMPAN KE DATABASE (Jika Lolos Cek)
    try {
      await ref.read(orderListProvider.notifier).createOrder(
            customerId: _selectedCustomerId!,
            targetDate: _selectedDate,
            items: _cart,
            note: _noteController.text,
          );

      if (mounted) {
        context.pop(); // Kembali ke Home
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Order berhasil dibuat!'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Gagal Simpan'),
            content: Text('Error: $e'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'))
            ],
          ),
        );
      }
    }
  }
}
