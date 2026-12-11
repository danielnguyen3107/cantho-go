import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/chatbot/presentation/chat_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/itinerary/presentation/itinerary_form_screen.dart';
import '../features/itinerary/presentation/itinerary_result_screen.dart';
import '../features/map/presentation/map_screen.dart';
import '../features/places/presentation/place_detail_screen.dart';
import '../features/places/presentation/places_list_screen.dart';

/// Điều hướng: 3 tab (Trang chủ, Khám phá, Bản đồ) + trang chi tiết.
/// Thêm tính năng mới (camera, lịch trình) = thêm 1 nhánh/route ở đây.
final appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    // Chatbot mở toàn màn hình, nằm ngoài thanh tab.
    GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
    GoRoute(
      path: '/itinerary',
      builder: (_, __) => const ItineraryFormScreen(),
      routes: [
        GoRoute(
          path: 'plan',
          builder: (_, __) => const ItineraryResultScreen(),
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        ]),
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
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Khám phá',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Bản đồ',
          ),
        ],
      ),
    );
  }
}
