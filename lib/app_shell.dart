import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'shared/widgets/app_bottom_nav.dart';
import 'shared/providers/auth_provider.dart';

// App Shell
class AppShell extends StatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _isVisible = true;

  static const _managerRoutes = ['/dashboard', '/stock', '/reports', '/more'];
  static const _cashierRoutes = ['/pos', '/stock', '/more'];

  int _currentIndex(BuildContext context, bool isManager) {
    final routes = isManager ? _managerRoutes : _cashierRoutes;
    final loc = GoRouterState.of(context).matchedLocation;
    for (int i = 0; i < routes.length; i++) {
      if (loc.startsWith(routes[i])) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isManager = auth.isManager;
    final routes = isManager ? _managerRoutes : _cashierRoutes;

    return Scaffold(
      extendBody: true,
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction == ScrollDirection.forward) {
            if (!_isVisible) setState(() => _isVisible = true);
          } else if (notification.direction == ScrollDirection.reverse) {
            if (_isVisible) setState(() => _isVisible = false);
          }
          return false;
        },
        child: widget.child,
      ),
      bottomNavigationBar: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        offset: _isVisible ? Offset.zero : const Offset(0, 1),
        child: AppBottomNav(
          isManager: isManager,
          currentIndex: _currentIndex(context, isManager),
          onTap: (i) => context.go(routes[i]),
        ),
      ),
    );
  }
}
