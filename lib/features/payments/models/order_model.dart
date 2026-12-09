import 'dart:convert';

import '../../items/models/item_model.dart';

List<Order> orderFromJson(String str) =>
    List<Order>.from(json.decode(str).map((x) => Order.fromJson(x)));

class Order {
  final String id;
  final Item? item;
  final String buyer;
  final int amount;
  final String status;
  final String statusDisplay;
  final DateTime createdAt;
  final String shippingAddress;
  final String note;

  Order({
    required this.id,
    required this.item,
    required this.buyer,
    required this.amount,
    required this.status,
    required this.statusDisplay,
    required this.createdAt,
    required this.shippingAddress,
    required this.note,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    item: json['item'] != null ? Item.fromJson(json['item']) : null,
    buyer: json['buyer'],
    amount: json['amount'],
    status: json['status'],
    statusDisplay: json['status_display'],
    createdAt: DateTime.parse(json['created_at']),
    shippingAddress: json['shipping_address'] ?? '',
    note: json['note'] ?? '',
  );

  bool get isPaid => status == 'PAID';
  bool get isPending => status == 'PENDING';
  bool get isFailed => status == 'FAILED';
  bool get isExpired => status == 'EXPIRED';
  bool get isCancelled => status == 'CANCELLED';
}
