import 'product.dart';

enum ChannelType { offlineStore, tiktokLive, shopeeOrder, whatsappDirect }

extension ChannelTypeX on ChannelType {
  String get label {
    switch (this) {
      case ChannelType.offlineStore:
        return 'Toko Offline';
      case ChannelType.tiktokLive:
        return 'TikTok Live';
      case ChannelType.shopeeOrder:
        return 'Shopee';
      case ChannelType.whatsappDirect:
        return 'Direct WA';
    }
  }

  double get feeRate {
    switch (this) {
      case ChannelType.offlineStore:
        return 0;
      case ChannelType.tiktokLive:
        return 0.08;
      case ChannelType.shopeeOrder:
        return 0.08;
      case ChannelType.whatsappDirect:
        return 0;
    }
  }
}

class TransactionItem {
  const TransactionItem({required this.variant, required this.quantity});

  final ProductVariant variant;
  final int quantity;

  double get grossTotal => variant.sellingPrice * quantity;
  double get hppTotal => variant.purchasePrice * quantity;
  double get subtotalAfterFee => grossTotal;

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      variant: ProductVariant.fromJson(json['variant'] as Map<String, dynamic>),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'variant': variant.toJson(), 'quantity': quantity};
  }
}

class Transaction {
  const Transaction({
    required this.items,
    required this.channelType,
    required this.createdAt,
    required this.customerName,
  });

  final List<TransactionItem> items;
  final ChannelType channelType;
  final DateTime createdAt;
  final String customerName;

  double get grossTotal => items.fold(0, (sum, item) => sum + item.grossTotal);

  double get marketplaceFee {
    return grossTotal * channelType.feeRate;
  }

  double get costOfGoodsSold =>
      items.fold(0, (sum, item) => sum + item.hppTotal);

  double get netProfit => grossTotal - marketplaceFee - costOfGoodsSold;

  Map<String, dynamic> toJson() {
    return {
      'items': items.map((item) => item.toJson()).toList(),
      'channelType': channelType.name,
      'createdAt': createdAt.toIso8601String(),
      'customerName': customerName,
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final channels = {
      'offlineStore': ChannelType.offlineStore,
      'tiktokLive': ChannelType.tiktokLive,
      'shopeeOrder': ChannelType.shopeeOrder,
      'whatsappDirect': ChannelType.whatsappDirect,
    };

    return Transaction(
      items:
          ((json['items'] as List<dynamic>? ?? <dynamic>[]))
              .map(
                (item) =>
                    TransactionItem.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      channelType:
          channels[json['channelType'] as String? ?? 'offlineStore'] ??
          ChannelType.offlineStore,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      customerName: (json['customerName'] as String?) ?? 'Customer',
    );
  }
}
