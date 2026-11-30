import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import 'barokah_repository.dart';

class AppState extends ChangeNotifier {
  AppState()
    : _products = _cloneProducts(const BarokahRepository().products),
      _customers = _buildDefaultCustomers();

  UserRole _role = UserRole.owner;
  ChannelType _channel = ChannelType.whatsappDirect;
  final List<Product> _products;
  final List<Customer> _customers;
  Customer? _selectedCustomer;
  final List<Map<String, dynamic>> _cart = [];

  UserRole get role => _role;
  bool get isOwner => _role == UserRole.owner;
  ChannelType get channel => _channel;
  List<Product> get products => List.unmodifiable(_products);
  List<Customer> get customers => List.unmodifiable(_customers);
  Customer? get selectedCustomer => _selectedCustomer;
  List<Map<String, dynamic>> get cart => List.unmodifiable(_cart);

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
    _cart.clear();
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
      purchasePrice: price * 0.6,
      sellingPrice: price,
    );

    final existingProduct = _products.indexWhere(
      (product) => product.brand == brand && product.name == name,
    );
    if (existingProduct >= 0) {
      final product = _products[existingProduct];
      final variants = [...product.variants, variant];
      _products[existingProduct] = Product(
        id: product.id,
        name: product.name,
        brand: product.brand,
        categoryId: product.categoryId,
        description: product.description,
        thumbnailUrl: product.thumbnailUrl,
        variants: variants,
      );
    } else {
      _products.add(
        Product(
          id: productId,
          name: name,
          brand: brand,
          categoryId: categoryId,
          description: 'Stok baru ditambahkan melalui form katalog.',
          thumbnailUrl: '',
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
      final updatedVariant = ProductVariant(
        id: currentVariant.id,
        sku: currentVariant.sku,
        gradeLevel: currentVariant.gradeLevel,
        fabricMaterial: currentVariant.fabricMaterial,
        colorPattern: currentVariant.colorPattern,
        sizeNumber: currentVariant.sizeNumber,
        stockQuantity: (currentVariant.stockQuantity - quantity).clamp(
          0,
          999999,
        ),
        purchasePrice: currentVariant.purchasePrice,
        sellingPrice: currentVariant.sellingPrice,
      );

      final updatedVariants = [...product.variants];
      updatedVariants[variantIndex] = updatedVariant;
      _products[i] = Product(
        id: product.id,
        name: product.name,
        brand: product.brand,
        categoryId: product.categoryId,
        description: product.description,
        thumbnailUrl: product.thumbnailUrl,
        variants: updatedVariants,
      );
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
          (product) => Product(
            id: product.id,
            name: product.name,
            brand: product.brand,
            categoryId: product.categoryId,
            description: product.description,
            thumbnailUrl: product.thumbnailUrl,
            variants:
                product.variants
                    .map(
                      (variant) => ProductVariant(
                        id: variant.id,
                        sku: variant.sku,
                        gradeLevel: variant.gradeLevel,
                        fabricMaterial: variant.fabricMaterial,
                        colorPattern: variant.colorPattern,
                        sizeNumber: variant.sizeNumber,
                        stockQuantity: variant.stockQuantity,
                        purchasePrice: variant.purchasePrice,
                        sellingPrice: variant.sellingPrice,
                      ),
                    )
                    .toList(),
          ),
        )
        .toList();
  }
}
