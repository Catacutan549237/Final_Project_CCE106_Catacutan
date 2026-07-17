import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'shared/widgets/app_theme.dart';
import 'shared/services/auth_service.dart';
import 'shared/services/firestore_service.dart';
import 'shared/services/shift_service.dart';
import 'shared/services/notification_service.dart';
import 'shared/providers/auth_provider.dart';
import 'shared/providers/shift_provider.dart';
import 'shared/providers/stock_provider.dart';
import 'shared/providers/theme_provider.dart';
import 'app_shell.dart';
import 'auth/sign_in.dart';
import 'auth/sign_up.dart';
import 'auth/setup.dart';
import 'auth/shift_start.dart';
import 'dashboard/dashboard.dart';
import 'pos/pos.dart';
import 'stock/stock_monitoring.dart';
import 'stock/raw_stock_in.dart';
import 'stock/log_finished_stock.dart';
import 'stock/stock_adjust.dart';
import 'reports/reports.dart';
import 'reports/end_of_day.dart';
import 'reports/transactions.dart';
import 'settings/settings.dart';
import 'settings/cash_sessions.dart';
import 'settings/employees.dart';
import 'settings/notifications.dart';
import 'settings/security.dart';
import 'settings/manage_products.dart';
import 'settings/manage_ingredients.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService.init();
  runApp(const AEGrillingApp());
}

class AEGrillingApp extends StatelessWidget {
  const AEGrillingApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();
    final shiftService = ShiftService(firestoreService);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService, firestoreService),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ShiftProvider>(
          create: (_) => ShiftProvider(shiftService, firestoreService),
          update: (_, auth, shift) {
            if (auth.employee != null && shift != null) {
              shift.watchShift(auth.employee!.uid);
            }
            return shift ?? ShiftProvider(shiftService, firestoreService);
          },
        ),
        ChangeNotifierProvider(
          create: (_) => StockProvider(firestoreService),
        ),
      ],
      child: const _RouterApp(),
    );
  }
}

class _RouterApp extends StatefulWidget {
  const _RouterApp({super.key});

  @override
  State<_RouterApp> createState() => _RouterAppState();
}

class _RouterAppState extends State<_RouterApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = _buildRouter(context);
  }

  GoRouter _buildRouter(BuildContext context) => GoRouter(
        initialLocation: '/sign-in',
        redirect: (ctx, state) async {
          final auth = ctx.read<AuthProvider>();
          if (auth.loading) return null;

          // First-time setup: if no employees exist, go to /setup
          final loc = state.matchedLocation;
          if (loc != '/setup') {
            try {
              final snap = await FirebaseFirestore.instance
                  .collection('employees')
                  .limit(1)
                  .get();
              if (snap.docs.isEmpty) return '/setup';
            } catch (_) {}
          }

          final signedIn = auth.isAuthenticated;
          final atSignIn = loc == '/sign-in';
          final atSignUp = loc == '/sign-up';
          if (!signedIn && loc != '/setup' && !atSignIn && !atSignUp) return '/sign-in';
          if (signedIn && (atSignIn || atSignUp)) {
            return auth.employee?.isManager == true ? '/dashboard' : '/shift-start';
          }
          
          if (signedIn) {
            final isManager = auth.employee?.isManager == true;
            if (isManager && loc.startsWith('/pos')) {
              return '/dashboard'; // Manager shouldn't access POS directly
            }
            if (!isManager && (loc.startsWith('/dashboard') || loc.startsWith('/reports'))) {
              return '/pos'; // Cashier shouldn't access Manager routes
            }
          }
          
          return null;
        },
        refreshListenable: context.read<AuthProvider>(),
        routes: [
          GoRoute(path: '/sign-in', builder: (_, _) => const SignInPage()),
          GoRoute(path: '/sign-up', builder: (_, _) => const SignUpPage()),
          GoRoute(path: '/setup', builder: (_, _) => const SetupPage()),
          GoRoute(path: '/shift-start', builder: (_, _) => const ShiftStartPage()),
          ShellRoute(
            builder: (context, state, child) => AppShell(child: child),
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (_, _) => const DashboardPage(),
              ),
              GoRoute(
                path: '/pos',
                builder: (_, _) => const PosPage(),
              ),
              GoRoute(
                path: '/stock',
                builder: (_, _) => const StockMonitoringPage(),
                routes: [
                  GoRoute(
                    path: 'raw-in',
                    builder: (_, _) => const RawStockInPage(),
                  ),
                  GoRoute(
                    path: 'log-finished',
                    builder: (_, _) => const LogFinishedStockPage(),
                  ),
                  GoRoute(
                    path: 'adjust',
                    builder: (_, _) => const StockAdjustPage(),
                  ),
                ],
              ),
              GoRoute(
                path: '/reports',
                builder: (_, _) => const ReportsPage(),
                routes: [
                  GoRoute(
                    path: 'transactions',
                    builder: (_, _) => const TransactionsPage(),
                  ),
                  GoRoute(
                    path: 'end-of-day',
                    builder: (_, _) => const EndOfDayPage(),
                  ),
                ],
              ),
              GoRoute(
                path: '/more',
                builder: (_, _) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'employees',
                    builder: (_, _) => const EmployeesPage(),
                  ),
                  GoRoute(
                    path: 'ingredients',
                    builder: (_, _) => const ManageIngredientsPage(),
                  ),
                  GoRoute(
                    path: 'products',
                    builder: (_, _) => const ManageProductsPage(),
                  ),
                  GoRoute(
                    path: 'cash-sessions',
                    builder: (_, _) => const CashSessionsPage(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (_, _) => const NotificationsPage(),
                  ),
                  GoRoute(
                    path: 'security',
                    builder: (_, _) => const SecurityPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();
    return MaterialApp.router(
      title: 'AE Grilling Station',
      theme: appTheme(themeProv.currentTheme),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
