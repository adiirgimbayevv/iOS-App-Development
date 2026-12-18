import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';
import 'cart_provider.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

class LoadCartEvent extends CartEvent {
  final String userEmail;

  const LoadCartEvent({this.userEmail = 'guest'});

  @override
  List<Object?> get props => [userEmail];
}

class AddProductEvent extends CartEvent {
  final Product product;

  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

class RemoveProductEvent extends CartEvent {
  final String productId;
  final bool removeAll;

  const RemoveProductEvent(this.productId, {this.removeAll = false});

  @override
  List<Object?> get props => [productId, removeAll];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

class CartState extends Equatable {
  final Map<String, CartItem> items;
  final double totalPrice;
  final int count;

  const CartState({
    this.items = const {},
    this.totalPrice = 0.0,
    this.count = 0,
  });

  List<CartItem> get cartProducts => items.values.toList();

  bool isInCart(String productId) => items.containsKey(productId);

  @override
  List<Object?> get props => [items, totalPrice, count];
}

class CartBloc extends Bloc<CartEvent, CartState> {
  String _currentUserEmail = 'guest';

  String get _cartStorageKey =>
      'cached_cart_items_json_${_currentUserEmail.trim().toLowerCase()}';

  CartBloc() : super(const CartState()) {
    on<LoadCartEvent>(_onLoadCart);
    on<AddProductEvent>(_onAddProduct);
    on<RemoveProductEvent>(_onRemoveProduct);
    on<ClearCartEvent>(_onClearCart);
    add(const LoadCartEvent());
  }

  Future<void> _onLoadCart(LoadCartEvent event, Emitter<CartState> emit) async {
    _currentUserEmail = event.userEmail;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cartStorageKey);
      if (raw == null || raw.isEmpty) {
        emit(const CartState());
        return;
      }

      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final Map<String, CartItem> loaded = {};
      for (final item in decoded) {
        final map = Map<String, dynamic>.from(item as Map);
        final product = Product.fromJson(
          Map<String, dynamic>.from(map['product'] as Map),
        );
        final quantity = (map['quantity'] as num?)?.toInt() ?? 1;
        loaded[product.id] = CartItem(product: product, quantity: quantity);
      }
      emit(_buildState(loaded));
    } catch (_) {
      emit(const CartState());
    }
  }

  Future<void> _persistCart(Map<String, CartItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = items.values
          .map((item) => {
                'product': item.product.toJson(),
                'quantity': item.quantity,
              })
          .toList();
      await prefs.setString(_cartStorageKey, jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _onAddProduct(
    AddProductEvent event,
    Emitter<CartState> emit,
  ) async {
    final updated = Map<String, CartItem>.from(state.items);
    final product = event.product;

    if (updated.containsKey(product.id)) {
      final existing = updated[product.id]!;
      updated[product.id] = CartItem(
        product: existing.product,
        quantity: existing.quantity + 1,
      );
    } else {
      updated[product.id] = CartItem(product: product, quantity: 1);
    }

    emit(_buildState(updated));
    await _persistCart(updated);
  }

  Future<void> _onRemoveProduct(
    RemoveProductEvent event,
    Emitter<CartState> emit,
  ) async {
    if (!state.items.containsKey(event.productId)) return;

    final updated = Map<String, CartItem>.from(state.items);
    final existing = updated[event.productId]!;

    if (event.removeAll || existing.quantity <= 1) {
      updated.remove(event.productId);
    } else {
      updated[event.productId] = CartItem(
        product: existing.product,
        quantity: existing.quantity - 1,
      );
    }

    emit(_buildState(updated));
    await _persistCart(updated);
  }

  Future<void> _onClearCart(
    ClearCartEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(const CartState());
    await _persistCart(const {});
  }

  CartState _buildState(Map<String, CartItem> updatedItems) {
    double total = 0.0;
    int totalCount = 0;

    for (final item in updatedItems.values) {
      total += item.product.price * item.quantity;
      totalCount += item.quantity;
    }

    return CartState(
      items: Map.unmodifiable(updatedItems),
      totalPrice: total,
      count: totalCount,
    );
  }
}
