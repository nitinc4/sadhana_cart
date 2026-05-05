// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';

class OrderModel {
  final int quantity;
  final String? userId;
  final double totalAmount;
  final double? payableAmount;
  final int? usedCoins;
  final String? address;
  final int phoneNumber;
  final double latitude;
  final double longitude; 
  final String? orderStatus;
  final Timestamp orderDate;
  final String orderId;
  final Timestamp createdAt;
  final int? shipmentId;
  final List<OrderProductModel> products;
  final String? paymentId;
  final double? shippingCharges;
  final int? shiprocketOrderId;
  final String? shiprocketStatus;
  final String? paymentMethod;
  final String? razorpayOfferId;
  final String? couponCode;
  final double? discountAmount;
  final String? sellerId;
  final String? selectedSize;

  OrderModel({
    required this.quantity,
    this.userId,
    required this.totalAmount,
    this.payableAmount,
    this.usedCoins,
    this.address,
    required this.phoneNumber,
    required this.latitude,
    required this.longitude,
    this.orderStatus,
    required this.orderDate,
    required this.orderId,
    required this.createdAt,
    this.shipmentId,
    required this.products,
    this.shiprocketOrderId,
    this.shiprocketStatus,
    this.paymentMethod,
    this.razorpayOfferId,
    this.couponCode,
    this.discountAmount,
    this.paymentId,
    this.shippingCharges,
    this.sellerId,
    this.selectedSize,
  });

  OrderModel copyWith({
    int? quantity,
    String? userId,
    double? totalAmount,
    double? payableAmount,
    int? usedCoins,
    String? address,
    int? phoneNumber,
    double? latitude,
    double? longitude,
    String? orderStatus,
    Timestamp? orderDate,
    String? orderId,
    Timestamp? createdAt,
    int? shipmentId,
    List<OrderProductModel>? products,
    int? shiprocketOrderId,
    String? shiprocketStatus,
    String? paymentMethod,
    String? razorpayOfferId,
    String? couponCode,
    double? discountAmount,
    String? paymentId,
    double? shippingCharges,
    String? sellerId,
    String? selectedSize,
  }) {
    return OrderModel(
      quantity: quantity ?? this.quantity,
      userId: userId ?? this.userId,
      totalAmount: totalAmount ?? this.totalAmount,
      payableAmount: payableAmount ?? this.payableAmount,
      usedCoins: usedCoins ?? this.usedCoins,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      orderStatus: orderStatus ?? this.orderStatus,
      orderDate: orderDate ?? this.orderDate,
      orderId: orderId ?? this.orderId,
      createdAt: createdAt ?? this.createdAt,
      shipmentId: shipmentId ?? this.shipmentId,
      products: products ?? this.products,
      shiprocketOrderId: shiprocketOrderId ?? this.shiprocketOrderId,
      shiprocketStatus: shiprocketStatus ?? this.shiprocketStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      razorpayOfferId: razorpayOfferId ?? this.razorpayOfferId,
      couponCode: couponCode ?? this.couponCode,
      discountAmount: discountAmount ?? this.discountAmount,
      paymentId: paymentId ?? this.paymentId,
      shippingCharges: shippingCharges ?? this.shippingCharges,
      sellerId: sellerId ?? this.sellerId,
      selectedSize: selectedSize ?? this.selectedSize,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'quantity': quantity,
      'userId': userId,
      'totalAmount': totalAmount,
      'payableAmount': payableAmount,
      'usedCoins': usedCoins,
      'address': address,
      'phoneNumber': phoneNumber,
      'latitude': latitude,
      'longitude': longitude,
      'orderStatus': orderStatus,
      'orderDate': orderDate,
      'orderId': orderId,
      'createdAt': createdAt,
      'shipmentId': shipmentId,
      'products': products.map((x) => x.toMap()).toList(),
      'shiprocketOrderId': shiprocketOrderId,
      'shiprocketStatus': shiprocketStatus,
      'paymentMethod': paymentMethod,
      'razorpayOfferId': razorpayOfferId,
      'couponCode': couponCode,
      'discountAmount': discountAmount,
      'paymentId': paymentId,
      'shippingCharges': shippingCharges,
      'sellerId': sellerId,
      'selectedSize': selectedSize,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    // Helper to find the first non-zero/non-null value from multiple keys
    double getFirstValidDouble(List<String> keys) {
      for (var key in keys) {
        final val = NumericParser.parseDouble(map[key], -1.0);
        if (val > 0) return val;
      }
      return 0.0;
    }

    int getFirstValidInt(List<String> keys) {
      for (var key in keys) {
        if (map[key] != null) {
          final val = NumericParser.parseInt(map[key], -1);
          if (val > 0) return val;
        }
      }
      return 0;
    }

    return OrderModel(
      quantity: getFirstValidInt(['quantity', 'qty', 'total_quantity', 'units']),
      userId: map['userId'],
      totalAmount: getFirstValidDouble(['totalAmount', 'total_amount', 'productsTotal', 'subTotal', 'sub_total', 'order_total', 'amount', 'total', 'payableAmount']),
      payableAmount: getFirstValidDouble(['payableAmount', 'payable_amount', 'discountedAmount', 'discounted_amount', 'productsTotal', 'amount_payable', 'final_amount', 'total_price', 'total']),
      usedCoins: getFirstValidInt(['usedCoins', 'coinsUsed', 'walletCoinsUsed', 'coins_used', 'used_coins']),
      address: map['address'],
      phoneNumber: NumericParser.parseInt(map['phoneNumber'] ?? map['phone'] ?? map['phone_number'] ?? map['contactNo']),
      latitude: NumericParser.parseDouble(map['latitude']),
      longitude: NumericParser.parseDouble(map['longitude']),
      orderStatus: map['orderStatus'] ?? map['status'] ?? map['order_status'],
      orderDate: map['orderDate'] ?? map['date'] ?? map['order_date'] ?? Timestamp.now(),
      orderId: (map['orderId'] ?? map['id'] ?? "").toString(),
      createdAt: map['createdAt'] ?? map['date'] ?? map['order_date'] ?? Timestamp.now(),
      shipmentId: NumericParser.parseInt(map['shipmentId'] ?? map['shipment_id']),
      products: (map['products'] as List<dynamic>? ?? [])
          .map((e) => OrderProductModel.fromMap(e))
          .toList(),
      shiprocketOrderId: NumericParser.parseInt(map['shiprocketOrderId'] ?? map['shiprocket_order_id']),
      shiprocketStatus: map['shiprocketStatus'] ?? map['shiprocket_status'],
      paymentMethod: map['paymentMethod'] ?? map['payment_method'],
      razorpayOfferId: map['razorpayOfferId'] ?? map['offer_id'],
      couponCode: map['couponCode'] ?? map['coupon_code'],
      discountAmount: NumericParser.parseDouble(map['discountAmount'] ?? map['discount_amount'] ?? map['offer_discount']),
      paymentId: map['paymentId'] ?? map['payment_id'],
      shippingCharges: NumericParser.parseDouble(map['shippingCharges'] ?? map['shipping_charges'] ?? map['shipping_fee']),
      sellerId: map['sellerId'] ?? map['seller_id'],
      selectedSize: map['selectedSize'] ?? map['size'],
    );
  }

  String toJson() => json.encode(toMap());
  factory OrderModel.fromJson(String source) =>
      OrderModel.fromMap(json.decode(source));
}

class OrderProductModel {
  final String? id;
  final String? productid;
  final String? name;
  final double? price;
  final int? stock;
  final int? quantity;
  final List<SizeVariant>? sizevariants;
  final String? sku;
  final String? hsn;
  final num? height;
  final num? width;
  final num? length;
  final num? weight;
  final List<String>? images;

  /// Return related
  final String? returnStatus; // none | return_requested | approved | refunded
  final Map<String, dynamic>? returnInfo;
  
  final String? pickup_location; // ✅ ADDED

  OrderProductModel({
    this.id,
    this.productid,
    this.name,
    this.price,
    this.stock,
    this.quantity,
    this.sizevariants,
    this.sku,
    this.hsn,
    this.height,
    this.width,
    this.length,
    this.weight,
    this.images,
    this.returnStatus,
    this.returnInfo,
    this.pickup_location,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productid': productid,
      'name': name,
      'price': price,
      'stock': stock,
      'quantity': quantity,
      'sizevariants': sizevariants?.map((x) => x.toMap()).toList(),
      'sku': sku,
      'hsn': hsn,
      'height': height,
      'width': width,
      'length': length,
      'weight': weight,
      'images': images,
      'returnStatus': returnStatus ?? "none",
      'returnInfo': returnInfo,
      'pickup_location': pickup_location,
    };
  }

  factory OrderProductModel.fromMap(Map<String, dynamic> map) {
    // Helper to find the first non-zero/non-null value from multiple keys
    double getFirstValidDouble(List<String> keys) {
      for (var key in keys) {
        final val = NumericParser.parseDouble(map[key], -1.0);
        if (val > 0) return val;
      }
      return 0.0;
    }

    int getFirstValidInt(List<String> keys) {
      for (var key in keys) {
        if (map[key] != null) {
          final val = NumericParser.parseInt(map[key], -1);
          if (val > 0) return val;
        }
      }
      return 0;
    }

    return OrderProductModel(
      id: map['id'],
      productid: map['productid'] ?? map['productId'] ?? map['id'],
      name: map['name'] ?? map['product_name'] ?? map['title'],
      price: getFirstValidDouble(['price', 'selling_price', 'unit_price', 'rate', 'totalAmount']),
      stock: NumericParser.parseInt(map['stock'] ?? map['inventory']),
      quantity: getFirstValidInt(['quantity', 'qty', 'units']),
      sizevariants: map['sizevariants'] != null
          ? List<SizeVariant>.from(
        (map['sizevariants'] as List)
            .map((x) => SizeVariant.fromMap(x)),
      )
          : null,
      sku: map['sku'],
      hsn: map['hsn'],
      height: map['height'],
      width: map['width'],
      length: map['length'],
      weight: map['weight'],
      images: map['images'] != null
          ? List<String>.from(map['images'])
          : null,
      returnStatus: map['returnStatus'] ?? "none",
      returnInfo: map['returnInfo'] != null
          ? Map<String, dynamic>.from(map['returnInfo'])
          : null,
      pickup_location: map['pickup_location'],
    );
  }

  OrderProductModel copyWith({
    String? returnStatus,
    Map<String, dynamic>? returnInfo,
    String? pickup_location,
  }) {
    return OrderProductModel(
      id: id,
      productid: productid,
      name: name,
      price: price,
      stock: stock,
      quantity: quantity,
      sizevariants: sizevariants,
      sku: sku,
      hsn: hsn,
      height: height,
      width: width,
      length: length,
      weight: weight,
      images: images,
      returnStatus: returnStatus ?? this.returnStatus,
      returnInfo: returnInfo ?? this.returnInfo,
      pickup_location: pickup_location ?? this.pickup_location,
    );
  }
}
