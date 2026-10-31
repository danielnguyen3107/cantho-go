import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/map/presentation/map_screen.dart';
import '../features/places/presentation/place_detail_screen.dart';
import '../features/places/presentation/places_list_screen.dart';

/// Điều hướng: 2 tab (Khám phá, Bản đồ) + trang chi tiết.
/// Thêm tính năng mới (chatbot, camera, lịch trình) = thêm 1 nhánh ở đây.
final appRouter = GoRouter(
  initialLocation: '/places',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/places',
            builder: (_, __) => const PlacesListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    PlaceDetailScreen(placeId: state.pathParameters['id']!),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/map', builder: (_, __) => const MapScreen()),
        ]),
      ],
    ),
  ],
);

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Khám phá'),
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Bản đồ'),
        ],
      ),
    );
  }
}
