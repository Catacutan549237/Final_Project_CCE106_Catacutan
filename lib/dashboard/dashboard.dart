import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/widgets/app_theme.dart';
import '../shared/widgets/stat_card.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/shift_provider.dart';
import '../shared/providers/stock_provider.dart';
import '../shared/services/firestore_service.dart';
import '../shared/models/transaction.dart';
import '../shared/models/shift_request.dart';

// Dashboard
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _fs = FirestoreService();

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final stock = context.watch<StockProvider>();
    final shiftProv = context.watch<ShiftProvider>();
    final employee = auth.employee;

    return Scaffold(
      backgroundColor: AppColors.bgSubtle,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeader(employee?.name ?? ''),
            ),
            // Manager pending approval banner
            if (auth.isManager)
              SliverToBoxAdapter(child: _PendingApprovalBanner(fs: _fs)),
            // Shift warning for unconfirmed
            if (shiftProv.currentShift?.isUnconfirmed == true)
              SliverToBoxAdapter(child: _UnconfirmedShiftBanner()),
            SliverToBoxAdapter(
              child: StreamBuilder<List<Transaction_>>(
                stream: _fs.streamTodayTransactions(),
                builder: (ctx, snap) {
                  final txns = snap.data ?? [];
                  final totalSold = txns.fold<double>(
                      0, (sum, t) => sum + t.totalAmount);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Transactions Today',
                            value: '${txns.length}',
                            icon: Icons.receipt_long_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatCard(
                            label: 'Revenue Today',
                            value: '₱${totalSold.toStringAsFixed(0)}',
                            icon: Icons.payments_rounded,
                            iconColor: AppColors.accentYellow,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Low stock alerts
            SliverToBoxAdapter(child: _buildLowStockSection(stock)),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Quick actions
            SliverToBoxAdapter(child: _buildQuickActions(context)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
      color: AppColors.bg,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(8),
            child: Image.asset(
              'assets/images/logo.png',
              width: 160,
              height: 160,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '${_greeting()}, $name',
            style: GoogleFonts.inter(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Store overview for today',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLowStockSection(StockProvider stock) {
    final lowRaw = stock.lowStockIngredients;
    final lowFinished = stock.lowFinishedStock;
    final hasAlerts = lowRaw.isNotEmpty || lowFinished.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Low Stock Alerts',
                  style: Theme.of(context).textTheme.titleMedium),
              TextButton(
                onPressed: () => context.go('/stock'),
                child: Text('View all',
                    style: TextStyle(color: AppColors.primaryGreen)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!hasAlerts)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(children: [
                Icon(Icons.check_circle_rounded,
                    color: AppColors.primaryGreen, size: 18),
                const SizedBox(width: 10),
                Text('All stock levels are healthy!',
                    style: TextStyle(color: AppColors.textSecondary)),
              ]),
            )
          else
            ...lowRaw.map((i) => _AlertTile(
                  name: i.name,
                  unit: i.unit,
                  qty: i.currentStock,
                  type: 'RAW',
                  color: AppColors.rawInTag,
                )),
          ...lowFinished.map((f) {
            final product = context.read<StockProvider>().productById(f.productId);
            return _AlertTile(
              name: product?.name ?? f.productId,
              unit: product?.unit ?? 'pc',
              qty: f.currentQty,
              type: 'FINISHED',
              color: AppColors.statusLow,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              _QuickActionCard(
                label: 'New Sale',
                icon: Icons.point_of_sale_rounded,
                color: AppColors.primaryGreen,
                onTap: () => context.go('/pos'),
              ),
              _QuickActionCard(
                label: 'Raw Stock-In',
                icon: Icons.add_box_rounded,
                color: AppColors.rawInTag,
                onTap: () => context.go('/stock/raw-in'),
              ),
              _QuickActionCard(
                label: 'Log Finished',
                icon: Icons.inventory_rounded,
                color: AppColors.accentYellow,
                onTap: () => context.go('/stock/log-finished'),
              ),
              _QuickActionCard(
                label: 'End of Day',
                icon: Icons.nightlight_round,
                color: AppColors.textSecondary,
                onTap: () => context.go('/reports/end-of-day'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final String name, unit, type;
  final double qty;
  final Color color;

  const _AlertTile({
    required this.name,
    required this.unit,
    required this.qty,
    required this.type,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: AppColors.statusLow, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(name,
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w500, color: AppColors.textPrimary))),
        Text('${qty.toStringAsFixed(1)} $unit',
            style: GoogleFonts.inter(
                fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(type,
              style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: color,
                  letterSpacing: 0.5)),
        ),
      ]),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PendingApprovalBanner extends StatelessWidget {
  final FirestoreService fs;
  const _PendingApprovalBanner({required this.fs});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final uid = auth.employee?.uid ?? '';

    return StreamBuilder<List<ShiftRequest>>(
      stream: fs.streamPendingRequestsForManager(uid),
      builder: (ctx, snap) {
        final requests = snap.data ?? [];
        if (requests.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.accentYellow.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accentYellow),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pending Shift Approvals',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              ...requests.map((req) => _RequestRow(req: req, fs: fs)),
            ],
          ),
        );
      },
    );
  }
}

class _RequestRow extends StatelessWidget {
  final ShiftRequest req;
  final FirestoreService fs;
  const _RequestRow({required this.req, required this.fs});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: fs.getEmployee(req.cashierUid),
      builder: (ctx, snap) {
        final cashier = snap.data;
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            Expanded(
              child: Text(
                '${cashier?.name ?? req.cashierUid} wants to open a shift',
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textPrimary),
              ),
            ),
            TextButton(
              onPressed: () => fs.respondToShiftRequest(req.id, 'approved'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 36)),
              child: const Text('Approve'),
            ),
            TextButton(
              onPressed: () => fs.respondToShiftRequest(req.id, 'denied'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.statusLow,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 36)),
              child: const Text('Deny'),
            ),
          ]),
        );
      },
    );
  }
}

class _UnconfirmedShiftBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.statusLow.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.statusLow.withValues(alpha: 0.4)),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: AppColors.statusLow, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'This shift was opened without manager approval and is flagged for review.',
            style: GoogleFonts.inter(
                fontSize: 12, color: AppColors.statusLow),
          ),
        ),
      ]),
    );
  }
}
