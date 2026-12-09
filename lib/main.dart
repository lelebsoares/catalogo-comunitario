
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'repositories/item_repository.dart';
import 'providers/item_provider.dart';
import 'core/services/api_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/services/favorites_cache_service.dart';

import 'repositories/auth_repository.dart';
import 'providers/auth_provider.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

void main() {
  runApp(const CatalogoApp());
}

class CatalogoApp extends StatelessWidget {
  const CatalogoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>(
          create: (_) => StorageService(),
        ),

        Provider<ApiService>(
          create: (context) => ApiService(
            storage: context.read<StorageService>(),
            onUnauthorized: () {
              final context = navigatorKey.currentContext;

              if (context != null) {
                context.read<AuthProvider>().handleUnauthorized();
              }
            },
          ),
        ),

        Provider<AuthRepository>(
          create: (context) => AuthRepository(
            apiService: context.read<ApiService>(),
            storageService: context.read<StorageService>(),
          ),
        ),

        Provider<FavoritesCacheService>(
          create: (_) => FavoritesCacheService(),
        ),

        Provider<ItemRepository>(
          create: (context) => ItemRepository(
            apiService: context.read<ApiService>(),
            cacheService: context.read<FavoritesCacheService>(),
          ),
        ),
        
        ChangeNotifierProvider<ItemProvider>(
          create: (context) => ItemProvider(
            repository: context.read<ItemRepository>(),
          ),
        ),

        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            repository: context.read<AuthRepository>(),
          )..checkAuthStatus(),
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Catálogo Comunitário',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        switch (auth.status) {
          case AuthStatus.checking:
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );

          case AuthStatus.authenticated:
            return const HomeScreen();

          case AuthStatus.unauthenticated:
            return const LoginScreen();
        }
      },
    );
  }
}
