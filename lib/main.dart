import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/auth_cubit.dart';
import 'auth/auth_storage.dart';
import 'auth/login_screen.dart';
import 'auth/registration_screen.dart';
import 'cart/cart_bloc.dart';
import 'cart/cart_provider.dart';
import 'catalog/deep_link_handler.dart';
import 'core/app_theme.dart';
import 'core/main_shell.dart';
import 'core/models.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('app_theme_dark_mode') ?? true;
  SportNutritionApp.themeNotifier.value = isDarkMode;

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => CartProvider(),
      child: const SportNutritionApp(),
    ),
  );
}

class SportNutritionApp extends StatelessWidget {
  static final ValueNotifier<bool> themeNotifier = ValueNotifier<bool>(true);

  const SportNutritionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider<CartBloc>(create: (_) => CartBloc()),
      ],
      child: ValueListenableBuilder<bool>(
        valueListenable: themeNotifier,
        builder: (context, isDarkMode, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Sport Nutrition Store',
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const AuthGate(),
            routes: {
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegistrationScreen(),
            },
            onGenerateRoute: (settings) {
              final productId = parseProductDeepLink(settings.name);
              if (productId != null) {
                return MaterialPageRoute(
                  settings: settings,
                  builder: (_) => DeepLinkProductScreen(productId: productId),
                );
              }
              return null;
            },
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = AuthStorage();
  late Future<AppUser?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _auth.getCurrentUser();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.purpleGlow),
            ),
          );
        }

        final user = snapshot.data;
        if (user != null) {
          return MainShell(user: user);
        }
        return const LoginScreen();
      },
    );
  }
}
