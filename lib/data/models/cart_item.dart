// Class sederhana untuk menampung barang yang dipilih user sebelum masuk DB
class CartItem {
  final int productId;
  final String productName;
  final int quantity;
  final int price; // Harga saat itu

  CartItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
  });

  // Helper untuk hitung total per item
  int get total => quantity * price;
}
