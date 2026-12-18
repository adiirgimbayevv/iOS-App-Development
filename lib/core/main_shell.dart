import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../athlete/training_program_screen.dart';
import '../auth/auth_storage.dart';
import '../cart/cart_bloc.dart';
import '../cart/cart_view_screen.dart';
import '../catalog/catalog_feed_screen.dart';
import '../catalog/detail_screen.dart';
import '../diary/photo_diary_screen.dart';
import '../trainer/students_screen.dart';
import '../vault/notes_vault_screen.dart';
import 'account_settings_screen.dart';
import 'app_theme.dart';
import 'models.dart';

class MainShell extends StatefulWidget {
  final AppUser user;

  const MainShell({
    super.key,
    required this.user,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String get _favoritesKey =>
      'cached_favorites_json_${widget.user.email.trim().toLowerCase()}';

  int _currentIndex = 0;
  final Map<String, Product> _favoriteProducts = {};

  Set<String> get _favoriteIds => _favoriteProducts.keys.toSet();

  List<Product> get _favorites => _favoriteProducts.values.toList();

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    context.read<CartBloc>().add(LoadCartEvent(userEmail: widget.user.email));
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_favoritesKey);
      if (raw == null || raw.isEmpty) return;

      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final Map<String, Product> loaded = {};
      for (final item in decoded) {
        final product = Product.fromJson(Map<String, dynamic>.from(item as Map));
        loaded[product.id] = product;
      }
      if (!mounted) return;
      setState(() {
        _favoriteProducts
          ..clear()
          ..addAll(loaded);
      });
    } catch (_) {}
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _favoriteProducts.values.map((p) => p.toJson()).toList();
      await prefs.setString(_favoritesKey, jsonEncode(payload));
    } catch (_) {}
  }

  void _toggleFavorite(Product product) {
    setState(() {
      if (_favoriteProducts.containsKey(product.id)) {
        _favoriteProducts.remove(product.id);
      } else {
        _favoriteProducts[product.id] = product;
      }
    });
    _saveFavorites();
  }

  void _openDetail(Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          product: product,
          isFavorite: _favoriteProducts.containsKey(product.id),
          onToggleFavorite: () => _toggleFavorite(product),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.user.role;
    final isAthlete = role == 'Athlete';
    final isTrainer = role == 'Trainer';

    final pages = <Widget>[
      CatalogFeedScreen(
        favoriteIds: _favoriteIds,
        onOpenDetail: _openDetail,
        onToggleFavorite: _toggleFavorite,
        onOpenCart: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartViewScreen()),
          );
        },
      ),
      FavoritesTab(
        favorites: _favorites,
        onOpenDetail: _openDetail,
        onToggleFavorite: _toggleFavorite,
      ),
      if (isAthlete) TrainingProgramScreen(user: widget.user),
      if (isTrainer) StudentsScreen(user: widget.user),
      NotesVaultScreen(userEmail: widget.user.email),
      ProfileTab(user: widget.user),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.storefront_outlined),
        activeIcon: Icon(Icons.storefront),
        label: 'Feed',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.favorite_border),
        activeIcon: Icon(Icons.favorite),
        label: 'Favorites',
      ),
      if (isAthlete)
        const BottomNavigationBarItem(
          icon: Icon(Icons.fitness_center_outlined),
          activeIcon: Icon(Icons.fitness_center),
          label: 'Training',
        ),
      if (isTrainer)
        const BottomNavigationBarItem(
          icon: Icon(Icons.groups_outlined),
          activeIcon: Icon(Icons.groups),
          label: 'Students',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.note_alt_outlined),
        activeIcon: Icon(Icons.note_alt),
        label: 'Vault',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline),
        activeIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
          color: AppColors.surface,
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          backgroundColor: Colors.transparent,
          elevation: 0,
          onTap: (index) => setState(() => _currentIndex = index),
          items: navItems,
        ),
      ),
    );
  }
}

class FavoritesTab extends StatelessWidget {
  final List<Product> favorites;
  final void Function(Product) onOpenDetail;
  final void Function(Product) onToggleFavorite;

  const FavoritesTab({
    super.key,
    required this.favorites,
    required this.onOpenDetail,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        automaticallyImplyLeading: false,
      ),
      body: favorites.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 64, color: AppColors.muted),
                  SizedBox(height: 12),
                  Text(
                    'No favorites yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Tap the heart on a product to save it here.',
                    style: TextStyle(color: AppColors.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final product = favorites[index];
                return ProductCard(
                  product: product,
                  isFavorite: true,
                  onTap: () => onOpenDetail(product),
                  onToggleFavorite: () => onToggleFavorite(product),
                );
              },
            ),
    );
  }
}

class ProfileTab extends StatefulWidget {
  final AppUser user;

  const ProfileTab({super.key, required this.user});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  String? _assistantAnswer;

  static const _faq = <String, String>{
    'How much protein per day?':
        'A common target is 1.6–2.2 g of protein per kg of body weight, depending on training intensity.',
    'When to take creatine?':
        'Anytime daily works. Many people take 5g after training with a meal or shake.',
    'Best beginner stack?':
        'Start with whey protein + creatine. Add pre-workout only if you need extra energy.',
  };

  String get _roleHint {
    switch (widget.user.role) {
      case 'Trainer':
        return 'Trainer space active: manage your students and track their results live in Supabase via the Students tab.';
      case 'Athlete':
        return 'Athlete space active: follow and update your weekly workout schedule live in Supabase via the Training tab.';
      default:
        return 'Guest shopper mode: browse Sport Nutrition catalog, save favorites, and manage your cart.';
    }
  }

  IconData get _roleIcon {
    switch (widget.user.role) {
      case 'Trainer':
        return Icons.sports;
      case 'Athlete':
        return Icons.emoji_events;
      default:
        return Icons.shopping_bag;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.purple, AppColors.purpleDeep],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.purple.withValues(alpha: 0.45),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.surface,
                    child: Icon(_roleIcon, size: 40, color: AppColors.purpleGlow),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(user.email, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 8),
                Chip(
                  avatar: const Icon(
                    Icons.badge,
                    size: 18,
                    color: AppColors.purpleGlow,
                  ),
                  label: Text(
                    user.role,
                    style: const TextStyle(
                      color: AppColors.purpleGlow,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: AppColors.purple.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 8),
                FutureBuilder<String?>(
                  future: AuthStorage().getAuthToken(),
                  builder: (context, snapshot) {
                    final hasToken = snapshot.data != null && snapshot.data!.isNotEmpty;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasToken ? Icons.verified_user : Icons.lock_outline,
                          size: 15,
                          color: hasToken ? Colors.greenAccent : AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hasToken
                              ? 'Encrypted Session (Keychain / KeyStore)'
                              : 'Local Session Active',
                          style: TextStyle(
                            fontSize: 12,
                            color: hasToken ? Colors.greenAccent : AppColors.muted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Role preview',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _roleHint,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Nutrition Assistant',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ask a quick question — answers are predefined for now.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _faq.keys.map((question) {
              final selected = _assistantAnswer == _faq[question];
              return ChoiceChip(
                label: Text(question),
                selected: selected,
                onSelected: (_) {
                  setState(() => _assistantAnswer = _faq[question]);
                },
              );
            }).toList(),
          ),
          if (_assistantAnswer != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppColors.surfaceLight,
                border: Border.all(color: AppColors.purple.withValues(alpha: 0.4)),
              ),
              child: Text(
                _assistantAnswer!,
                style: const TextStyle(height: 1.4, color: AppColors.text),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.camera_alt_outlined, color: AppColors.purpleGlow),
            title: const Text(
              'Photo Diary (GPS Journal)',
              style: TextStyle(color: AppColors.text),
            ),
            subtitle: const Text(
              'Camera, gallery & geotagged moments',
              style: TextStyle(color: AppColors.muted),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PhotoDiaryScreen(userEmail: user.email),
                ),
              );
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.settings, color: AppColors.purpleGlow),
            title: const Text(
              'Account settings',
              style: TextStyle(color: AppColors.text),
            ),
            subtitle: const Text(
              'Notifications, language, privacy',
              style: TextStyle(color: AppColors.muted),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AccountSettingsScreen(),
                ),
              );
            },
          ),
          const Divider(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () async {
                await AuthStorage().logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (_) => false,
                );
              },
              icon: const Icon(Icons.logout, color: AppColors.danger),
              label: const Text(
                'Log out',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  product.imageUrl,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 80,
                    height: 80,
                    color: AppColors.surfaceLight,
                    child: const Icon(
                      Icons.fitness_center,
                      color: AppColors.purpleGlow,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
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
                    Text(
                      product.category,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 6),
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
              IconButton(
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? AppColors.danger : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
