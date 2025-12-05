import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/games_provider.dart';
import 'utils/api_service.dart';
import 'views/login_view.dart';
import 'views/game_list_view.dart';

void main() {
  runApp(const BattleshipsApp());
}

class BattleshipsApp extends StatelessWidget {
  const BattleshipsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final api = ApiService(); // OK to instantiate once here

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(api: api),
        ),

        // GamesProvider depends on AuthProvider (needs token) + same ApiService
        ChangeNotifierProxyProvider<AuthProvider, GamesProvider>(
          create: (context) =>
              GamesProvider(api: api, auth: context.read<AuthProvider>()),
          update: (context, auth, previous) =>
              GamesProvider(api: api, auth: auth),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Battleships',
        home: const RootRouter(),
      ),
    );
  }
}

class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return auth.isLoggedIn ? GameListView() : LoginView();
  }
}
