import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'cart_bloc.dart';
import 'models.dart';

class CatalogFeedScreen extends StatefulWidget {
  final VoidCallback onOpenCart;
  final void Function(Product) onOpenDetail;
  final void Function(Product) onToggleFavorite;
  final Set<String> favoriteIds;

  const CatalogFeedScreen({
    super.key,
    required this.onOpenCart,
    required this.onOpenDetail,
    required this.onToggleFavorite,
    required this.favoriteIds,
  });

  @override
  State<CatalogFeedScreen> createState() => _CatalogFeedScreenState();
}

class _CatalogFeedScreenState extends State<CatalogFeedScreen> {
  final ApiService _apiService = ApiService();
  
  List<Product> _currentProducts = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isGridMode = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }


  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetched = await _apiService.fetchProducts();
      if (!mounted) return;
      setState(() {
        _currentProducts = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _removeItem(int index) {
    final removedProduct = _currentProducts[index];
    setState(() {
      _currentProducts.removeAt(index);
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${removedProduct.title} removed'),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: AppColors.purpleGlow,
          onPressed: () {
            setState(() {
              _currentProducts.insert(index, removedProduct);
            });
          },
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Cloud Store'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: Icon(_isGridMode ? Icons.view_list : Icons.grid_view),
                onPressed: () => setState(() => _isGridMode = !_isGridMode),
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined, size: 26),
                    onPressed: widget.onOpenCart,
                  ),
                  if (cartState.count > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.danger,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                        child: Text(
                          '${cartState.count}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _buildBody(cartState),
        );
      },
    );
  }

  Widget _buildBody(CartState cartState) {

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.purpleGlow),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.danger),
              const SizedBox(height: 16),
              const Text(
                'Connection Failed',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.text),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purpleDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: _loadProducts, 
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text('Retry Connection', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.purpleGlow,
      onRefresh: _loadProducts,
      child: _isGridMode ? _buildGrid(cartState) : _buildList(cartState),
    );
  }

  Widget _buildList(CartState cartState) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(), 
      padding: const EdgeInsets.all(16),
      itemCount: _currentProducts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final product = _currentProducts[index];
        final isInCart = cartState.isInCart(product.id);
        final quantity = cartState.items[product.id]?.quantity ?? 0;
        final isFavorite = widget.favoriteIds.contains(product.id);

        return Dismissible(
          key: ValueKey(product.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppColors.danger,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.delete, color: Colors.white, size: 28),
          ),
          onDismissed: (_) => _removeItem(index),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => widget.onOpenDetail(product),
                  child: Hero(
                    tag: 'product_image_${product.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(4),
                        child: Image.network(
                          product.imageUrl,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 72,
                            height: 72,
                            child: Icon(Icons.broken_image, color: AppColors.muted),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => widget.onOpenDetail(product),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star, size: 15, color: Colors.amber),
                            const SizedBox(width: 4),
                            Text(
                              '${product.rating} (${product.reviewCount})',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: AppColors.purpleGlow,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => widget.onToggleFavorite(product),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? AppColors.danger : AppColors.muted,
                  ),
                ),
                isInCart
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: AppColors.muted),
                            onPressed: () => context.read<CartBloc>().add(RemoveProductEvent(product.id)),
                          ),
                          Text('$quantity', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, color: AppColors.purpleGlow),
                            onPressed: () => context.read<CartBloc>().add(AddProductEvent(product)),
                          ),
                        ],
                      )
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          backgroundColor: AppColors.purpleDeep,
                        ),
                        onPressed: () => context.read<CartBloc>().add(AddProductEvent(product)),
                        child: const Text('Add', style: TextStyle(color: Colors.white)),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGrid(CartState cartState) {
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _currentProducts.length,
      itemBuilder: (context, index) {
        final product = _currentProducts[index];
        final isInCart = cartState.isInCart(product.id);
        final isFavorite = widget.favoriteIds.contains(product.id);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  GestureDetector(
                    onTap: () => widget.onOpenDetail(product),
                    child: Hero(
                      tag: 'product_image_${product.id}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 110,
                          width: double.infinity,
                          color: Colors.white,
                          padding: const EdgeInsets.all(8),
                          child: Image.network(
                            product.imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? AppColors.danger : AppColors.muted,
                        size: 20,
                      ),
                      onPressed: () => widget.onToggleFavorite(product),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => widget.onOpenDetail(product),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.text),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 14, color: Colors.amber),
                          Text(' ${product.rating}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(color: AppColors.purpleGlow, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: isInCart ? AppColors.surfaceLight : AppColors.purpleDeep,
                  ),
                  onPressed: () => context.read<CartBloc>().add(AddProductEvent(product)),
                  child: Text(
                    isInCart ? 'In Cart' : 'Add to Cart',
                    style: TextStyle(fontSize: 12, color: isInCart ? AppColors.text : Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}