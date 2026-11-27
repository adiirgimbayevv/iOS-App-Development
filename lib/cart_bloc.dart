import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cart_provider.dart';
import 'models.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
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
  CartBloc() : super(const CartState()) {
    on<AddProductEvent>(_onAddProduct);
    on<RemoveProductEvent>(_onRemoveProduct);
    on<ClearCartEvent>(_onClearCart);
  }

  void _onAddProduct(AddProductEvent event, Emitter<CartState> emit) {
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
  }

  void _onRemoveProduct(RemoveProductEvent event, Emitter<CartState> emit) {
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
  }

  void _onClearCart(ClearCartEvent event, Emitter<CartState> emit) {
    emit(const CartState());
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
