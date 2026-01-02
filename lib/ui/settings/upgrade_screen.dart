import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UpgradeScreen extends StatefulWidget {
  const UpgradeScreen({super.key});

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> {
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;

  bool _isAvailable = false;
  bool _isLoading = true;
  bool _isPremium = false;
  List<ProductDetails> _products = [];

  // ID Produk harus SAMA PERSIS dengan di Google Play Console
  final String _kProductId = 'premium_upgrade';

  @override
  void initState() {
    super.initState();
    _checkLocalStatus();

    final Stream<List<PurchaseDetails>> purchaseUpdated =
        _inAppPurchase.purchaseStream;
    _subscription = purchaseUpdated.listen((purchaseDetailsList) {
      _listenToPurchaseUpdated(purchaseDetailsList);
    }, onDone: () {
      _subscription.cancel();
    }, onError: (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $error")));
    });

    _initStoreInfo();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  Future<void> _checkLocalStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isPremium = prefs.getBool('is_premium_user') ?? false;
    });
  }

  Future<void> _initStoreInfo() async {
    final bool isAvailable = await _inAppPurchase.isAvailable();
    if (!isAvailable) {
      setState(() {
        _isAvailable = false;
        _isLoading = false;
      });
      return;
    }

    const Set<String> _kIds = <String>{'premium_upgrade'};
    final ProductDetailsResponse response =
        await _inAppPurchase.queryProductDetails(_kIds);

    setState(() {
      _isAvailable = isAvailable;
      _products = response.productDetails;
      _isLoading = false;
    });
  }

  void _buyProduct(ProductDetails productDetails) {
    final PurchaseParam purchaseParam =
        PurchaseParam(productDetails: productDetails);
    _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> _listenToPurchaseUpdated(
      List<PurchaseDetails> purchaseDetailsList) async {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Pending...
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Pembelian Gagal"), backgroundColor: Colors.red),
          );
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          await _deliverProduct(purchaseDetails);
        }
        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }

  Future<void> _deliverProduct(PurchaseDetails purchaseDetails) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium_user', true);
    setState(() {
      _isPremium = true;
    });
  }

  void _restorePurchases() {
    _inAppPurchase.restorePurchases();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upgrade Premium")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.workspace_premium, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            Text(
              _isPremium
                  ? "STATUS: PREMIUM AKTIF ✅"
                  : "Status: Gratisan (Limit 10)",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _isPremium ? Colors.green : Colors.grey,
              ),
            ),
            const SizedBox(height: 30),
            if (_isPremium) ...[
              const Card(
                color: Colors.greenAccent,
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text("Terima kasih! Aplikasi sudah Full Version.",
                      textAlign: TextAlign.center),
                ),
              )
            ] else if (_isLoading) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 10),
              const Text("Menghubungkan ke Google Play Store..."),
            ] else if (!_isAvailable || _products.isEmpty) ...[
              // TAMPILAN JIKA BELUM DI-UPLOAD KE PLAY STORE
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.red.shade50,
                child: const Column(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red),
                    SizedBox(height: 8),
                    Text(
                      "Produk tidak ditemukan.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "PENTING: Fitur IAP Google Play hanya muncul jika aplikasi sudah di-upload ke Play Console (Internal Testing) dan Produk 'premium_upgrade' sudah dibuat.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              )
            ] else ...[
              for (var product in _products)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 15)),
                  onPressed: () => _buyProduct(product),
                  child: Text("BELI SEKARANG - ${product.price}",
                      style: const TextStyle(fontSize: 16)),
                ),
              const SizedBox(height: 20),
              TextButton(
                  onPressed: _restorePurchases,
                  child: const Text("Pulihkan Pembelian")),
            ],
          ],
        ),
      ),
    );
  }
}
