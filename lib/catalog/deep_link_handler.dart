import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import 'api_service.dart';
import 'detail_screen.dart';

String? parseProductDeepLink(String? rawLink) {
  if (rawLink == null || rawLink.trim().isEmpty) return null;
  final uri = Uri.tryParse(rawLink.trim());
  if (uri == null) return null;

  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (uri.scheme == 'narxoz' &&
      uri.host == 'store' &&
      segments.length == 2 &&
      segments[0] == 'product') {
    return segments[1];
  }
  if (segments.length == 3 &&
      segments[0] == 'store' &&
      segments[1] == 'product') {
    return segments[2];
  }
  if (segments.length == 2 && segments[0] == 'product') {
    return segments[1];
  }
  return null;
}

Future<void> showDeepLinkTestDialog(BuildContext context) async {
  final controller = TextEditingController(text: 'narxoz://store/product/137');
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text(
        'Open Deep Link',
        style: TextStyle(color: AppColors.text),
      ),
      content: TextField(
        controller: controller,
        style: const TextStyle(color: AppColors.text, fontFamily: 'monospace'),
        decoration: const InputDecoration(
          labelText: 'narxoz://store/product/{id}',
          prefixIcon: Icon(Icons.link),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final link = controller.text.trim();
            final id = parseProductDeepLink(link);
            Navigator.pop(ctx);
            if (id == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Invalid deep link. Use narxoz://store/product/{id}'),
                  backgroundColor: AppColors.danger,
                ),
              );
              return;
            }
            Navigator.pushNamed(context, '/store/product/$id');
          },
          child: const Text('Open'),
        ),
      ],
    ),
  );
  controller.dispose();
}

class DeepLinkProductScreen extends StatefulWidget {
  final String productId;

  const DeepLinkProductScreen({super.key, required this.productId});

  @override
  State<DeepLinkProductScreen> createState() => _DeepLinkProductScreenState();
}

class _DeepLinkProductScreenState extends State<DeepLinkProductScreen> {
  final ApiService _apiService = ApiService();
  late Future<Product> _productFuture;

  @override
  void initState() {
    super.initState();
    _productFuture = _apiService.fetchProductById(widget.productId);
  }

  void _retry() {
    setState(() {
      _productFuture = _apiService.fetchProductById(widget.productId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product>(
      future: _productFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.purpleGlow),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Deep Link Error')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.link_off, size: 64, color: AppColors.danger),
                    const SizedBox(height: 16),
                    Text(
                      snapshot.error
                              ?.toString()
                              .replaceFirst('Exception: ', '') ??
                          'Product not found',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return DetailScreen(
          product: snapshot.data!,
          isFavorite: false,
          onToggleFavorite: () {},
        );
      },
    );
  }
}
