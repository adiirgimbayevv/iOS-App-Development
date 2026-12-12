import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../core/models.dart';

class CartItem extends Equatable {
  final Product product;
  final int quantity;

  const CartItem({required this.product, this.quantity = 1});

  @override
  List<Object?> get props => [product.id, quantity];
}

class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => _items;

  List<CartItem> get cartProducts => _items.values.toList();

  int get totalCount {
    int count = 0;
    _items.forEach((key, cartItem) {
      count += cartItem.quantity;
    });
    return count;
  }

  double get totalPrice {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.product.price * cartItem.quantity;
    });
    return total;
  }

  bool isInCart(String productId) {
    return _items.containsKey(productId);
  }

  void addToCart(Product product) {
    if (_items.containsKey(product.id)) {
      final current = _items[product.id]!;
      _items[product.id] = CartItem(
        product: product,
        quantity: current.quantity + 1,
      );
    } else {
      _items[product.id] = CartItem(product: product);
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    if (!_items.containsKey(productId)) return;

    final current = _items[productId]!;
    if (current.quantity > 1) {
      _items[productId] = CartItem(
        product: current.product,
        quantity: current.quantity - 1,
      );
    } else {
      _items.remove(productId);
    }
    notifyListeners();
  }

  void removeCompleteItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
