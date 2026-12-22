import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import 'barokah_repository.dart';

class AppState extends ChangeNotifier {
  AppState()
    : _products = _cloneProducts(const BarokahRepository().products),
      _customers = _buildDefaultCustomers() {
    _customersLoaded = _loadCustomersFromStorage();
  }

  static const String _customersStorageKey = 'libas_barokah_customers_v1';
  static const String _selectedCustomerStorageKey =
      'libas_barokah_selected_customer_id_v1';

  late final Future<void> _customersLoaded;
  Future<void> get customersLoaded => _customersLoaded;

  Future<void> _loadCustomersFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_customersStorageKey);
      if (rawJson != null) {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          _customers
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map(
                    (item) => Customer.fromJson(
                      Map<String, dynamic>.from(item),
                    ),
                  )
                  .where((c) => c.id.isNotEmpty && c.name.isNotEmpty),
            );
        }
      }

      final selectedId = prefs.getString(_selectedCustomerStorageKey);
      if (selectedId != null && selectedId.isNotEmpty) {
        final matchIndex = _customers.indexWhere((c) => c.id == selectedId);
        _selectedCustomer = matchIndex >= 0 ? _customers[matchIndex] : null;
      } else {
        _selectedCustomer = null;
      }
      notifyListeners();
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia di lingkungan uji.
    }
  }

  Future<void> _persistCustomersToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_customers.map((c) => c.toJson()).toList());
      await prefs.setString(_customersStorageKey, encoded);
      final selectedId = _selectedCustomer?.id;
      if (selectedId != null && selectedId.isNotEmpty) {
        await prefs.setString(_selectedCustomerStorageKey, selectedId);
      } else {
        await prefs.remove(_selectedCustomerStorageKey);
      }
    } catch (_) {
      // Abaikan jika penyimpanan lokal tidak tersedia.
    }
  }

  UserRole _role = UserRole.owner;
  ChannelType _channel = ChannelType.whatsappDirect;
  String _tiktokStoreUrl =
      'https://www.tiktok.com/@libasbarokah?_r=1&_t=ZS-9B5AV2xTZDC';
  String _shopeeStoreUrl = 'https://id.shp.ee/Kzwym7k4';
  String _ownerWhatsAppNumber = '6287866141966';
  final List<Product> _products;
  final List<Customer> _customers;
  Customer? _selectedCustomer;
  final List<Map<String, dynamic>> _cart = [];
  final List<Transaction> _transactions = [];

  UserRole get role => _role;
  bool get isOwner => _role == UserRole.owner;
  ChannelType get channel => _channel;
  String get tiktokStoreUrl => _tiktokStoreUrl;
  String get shopeeStoreUrl => _shopeeStoreUrl;
  String get ownerWhatsAppNumber => _ownerWhatsAppNumber;
  List<Product> get products => List.unmodifiable(_products);
  List<Customer> get customers => List.unmodifiable(_customers);
  Customer? get selectedCustomer => _selectedCustomer;
  List<Map<String, dynamic>> get cart => List.unmodifiable(_cart);
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  static String normalizeIndonesianPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return '';
    }
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    return digits;
  }

  void updateStoreLinks({
    String? tiktokUrl,
    String? shopeeUrl,
    String? ownerWhatsApp,
  }) {
    var changed = false;
    if (tiktokUrl != null) {
      final trimmed = tiktokUrl.trim();
      if (_tiktokStoreUrl != trimmed) {
        _tiktokStoreUrl = trimmed;
        changed = true;
      }
    }
    if (shopeeUrl != null) {
      final trimmed = shopeeUrl.trim();
      if (_shopeeStoreUrl != trimmed) {
        _shopeeStoreUrl = trimmed;
        changed = true;
      }
    }
    if (ownerWhatsApp != null) {
      final normalized = normalizeIndonesianPhone(ownerWhatsApp);
      if (_ownerWhatsAppNumber != normalized) {
        _ownerWhatsAppNumber = normalized;
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  void setRole(UserRole value) {
    if (_role == value) {
      return;
    }
    _role = value;
    notifyListeners();
  }

  void setSelectedCustomer(Customer? customer) {
    if (_selectedCustomer == customer) {
      return;
    }
    _selectedCustomer = customer;
    unawaited(_persistCustomersToStorage());
    notifyListeners();
  }

  void setChannel(ChannelType value) {
    if (_channel == value) {
      return;
    }
    _channel = value;
    notifyListeners();
  }

  ProductVariant? findVariantById(String variantId) {
    for (final product in _products) {
      for (final variant in product.variants) {
        if (variant.id == variantId) {
          return variant;
        }
      }
    }
    return null;
  }

  void addToCart(ProductVariant variant, {int quantity = 1}) {
    final safeQuantity = quantity > 0 ? quantity : 1;
    final index = _cart.indexWhere(
      (item) => (item['variant'] as ProductVariant).id == variant.id,
    );

    final maxAvailable = variant.stockQuantity;
    if (maxAvailable <= 0) {
      return;
    }

    if (index >= 0) {
      final existingQuantity = _cart[index]['quantity'] as int;
      final nextQuantity = existingQuantity + safeQuantity;
      _cart[index]['quantity'] = nextQuantity.clamp(1, maxAvailable);
    } else {
      _cart.add({
        'variant': variant,
        'quantity': safeQuantity.clamp(1, maxAvailable),
      });
    }
    notifyListeners();
  }

  void updateCartQuantity(ProductVariant variant, int delta) {
    final index = _cart.indexWhere(
      (item) => (item['variant'] as ProductVariant).id == variant.id,
    );
    if (index < 0) {
      if (delta > 0) {
        addToCart(variant, quantity: delta);
      }
      return;
    }

    final currentQuantity = _cart[index]['quantity'] as int;
    final nextQuantity = currentQuantity + delta;
    if (nextQuantity <= 0) {
      _cart.removeAt(index);
    } else {
      final maxAvailable = _stockCountForVariant(variant.id);
      _cart[index]['quantity'] = nextQuantity.clamp(1, maxAvailable);
    }
    notifyListeners();
  }

  void clearCart() {
    if (_cart.isEmpty) {
      return;
    }
    _cart.clear();
    notifyListeners();
  }

  void completeTransaction(Transaction transaction) {
    for (final item in transaction.items) {
      _applyStockDeduction(item.variant.id, item.quantity);
    }
    _transactions.insert(0, transaction);
    _cart.clear();
    notifyListeners();
  }

  void updateCustomer({
    required String id,
    required String name,
    required String phone,
    required CustomerType type,
  }) {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    if (trimmedName.isEmpty || trimmedPhone.isEmpty) {
      return;
    }

    final index = _customers.indexWhere((customer) => customer.id == id);
    if (index < 0) {
      return;
    }

    final updated = Customer(
      id: id,
      name: trimmedName,
      phone: trimmedPhone,
      type: type,
    );
    _customers[index] = updated;
    if (_selectedCustomer?.id == id) {
      _selectedCustomer = updated;
    }
    unawaited(_persistCustomersToStorage());
    notifyListeners();
  }

  void deleteCustomer(String id) {
    final beforeLength = _customers.length;
    _customers.removeWhere((customer) => customer.id == id);
    if (_customers.length == beforeLength) {
      return;
    }
    if (_selectedCustomer?.id == id) {
      _selectedCustomer = null;
    }
    unawaited(_persistCustomersToStorage());
    notifyListeners();
  }

  void addCustomer({
    required String name,
    required String phone,
    CustomerType type = CustomerType.reguler,
  }) {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    if (trimmedName.isEmpty || trimmedPhone.isEmpty) {
      return;
    }

    final existing = _customers.indexWhere(
      (customer) => customer.phone == trimmedPhone,
    );
    if (existing >= 0) {
      final updated = Customer(
        id: _customers[existing].id,
        name: trimmedName,
        phone: trimmedPhone,
        type: type,
      );
      _customers[existing] = updated;
      _selectedCustomer = updated;
    } else {
      final newCustomer = Customer(
        id: 'cust-${DateTime.now().millisecondsSinceEpoch}',
        name: trimmedName,
        phone: trimmedPhone,
        type: type,
      );
      _customers.add(newCustomer);
      _selectedCustomer = newCustomer;
    }

    unawaited(_persistCustomersToStorage());
    notifyListeners();
  }

  void addOrUpdateProduct(Product product) {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    } else {
      _products.add(product);
    }
    notifyListeners();
  }

  void deleteProduct(int productId) {
    _products.removeWhere((item) => item.id == productId);
    notifyListeners();
  }

  void addInventoryProduct({
    required String name,
    required String brand,
    required String size,
    required int stock,
    required double price,
    String gradeLevel = 'premium',
    String fabricMaterial = 'rayon',
    String colorPattern = 'Batik Baru',
    String imagePath = '',
    double? originalPrice,
    double? purchasePrice,
  }) {
    final categoryId = brand.toLowerCase().contains('peci') ? 2 : 1;
    final productId = DateTime.now().millisecondsSinceEpoch;
    final variant = ProductVariant(
      id: 'new-$productId-$size',
      sku: 'NEW-${productId.toString().substring(6, 12)}',
      gradeLevel: gradeLevel,
      fabricMaterial: fabricMaterial,
      colorPattern: colorPattern,
      sizeNumber: size,
      stockQuantity: stock,
      purchasePrice: purchasePrice ?? (price * 0.6),
      sellingPrice: price,
      imagePath: imagePath,
      originalPrice: originalPrice,
    );

    final existingProduct = _products.indexWhere(
      (product) => product.brand == brand && product.name == name,
    );
    if (existingProduct >= 0) {
      final product = _products[existingProduct];
      final variants = [...product.variants, variant];
      _products[existingProduct] = product.copyWith(variants: variants);
    } else {
      _products.add(
        Product(
          id: productId,
          name: name,
          brand: brand,
          categoryId: categoryId,
          productType: gradeLevel == 'super_premium' ? 'Super Premium' : 'Baru',
          materialLabel: fabricMaterial,
          description: 'Stok baru ditambahkan melalui form katalog.',
          thumbnailUrl: imagePath,
          galleryImages: imagePath.isNotEmpty ? [imagePath] : const [],
          variants: [variant],
        ),
      );
    }
    notifyListeners();
  }

  int _stockCountForVariant(String variantId) {
    final variant = findVariantById(variantId);
    return variant?.stockQuantity ?? 0;
  }

  void _applyStockDeduction(String variantId, int quantity) {
    for (var i = 0; i < _products.length; i++) {
      final product = _products[i];
      final variantIndex = product.variants.indexWhere(
        (variant) => variant.id == variantId,
      );
      if (variantIndex < 0) {
        continue;
      }

      final currentVariant = product.variants[variantIndex];
      final updatedVariant = currentVariant.copyWith(
        stockQuantity: (currentVariant.stockQuantity - quantity).clamp(
          0,
          999999,
        ),
      );

      final updatedVariants = [...product.variants];
      updatedVariants[variantIndex] = updatedVariant;
      _products[i] = product.copyWith(variants: updatedVariants);
      break;
    }
  }

  static List<Customer> _buildDefaultCustomers() {
    return [
      const Customer(
        id: 'cust-001',
        name: 'Rina Aulia',
        phone: '628123456700',
        type: CustomerType.reguler,
      ),
      const Customer(
        id: 'cust-002',
        name: 'Ustadz Falah',
        phone: '628123456701',
        type: CustomerType.santri,
      ),
      const Customer(
        id: 'cust-003',
        name: 'Mitra Kosmetik Jaya',
        phone: '628123456702',
        type: CustomerType.reseller,
      ),
    ];
  }

  static List<Product> _cloneProducts(List<Product> source) {
    return source
        .map(
          (product) => product.copyWith(
            galleryImages: List<String>.from(product.galleryImages),
            availableSizes: List<String>.from(product.availableSizes),
            variants:
                product.variants.map((variant) => variant.copyWith()).toList(),
          ),
        )
        .toList();
  }
}
