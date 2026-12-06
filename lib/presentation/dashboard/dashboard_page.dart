import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../main.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_preferences_provider.dart';
import '../widgets/total_balance_card.dart';
import '../widgets/transaction_item.dart';
import '../widgets/transaction_detail_sheet.dart';
import '../transaction/add_transaction_page.dart';
import '../../data/local/daos/transaction_dao.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalBalanceAsync = ref.watch(totalBalanceProvider);
    final monthlySummaryAsync = ref.watch(monthlySummaryProvider);
    final recentTxAsync = ref.watch(recentTransactionsProvider);
    final userName = ref.watch(userNameProvider);
    final isBalanceVisible = ref.watch(balanceVisibleProvider);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat datang',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                        GestureDetector(
                          onTap: () => _showEditNameDialog(context, ref, userName),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                userName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(color: AppColors.primary),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: AppColors.primary.withOpacity(0.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      DateFormatter.formatMonthYear(now),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Balance Card ──────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: totalBalanceAsync.when(
                  data: (total) => monthlySummaryAsync.when(
                    data: (summary) => TotalBalanceCard(
                      totalBalance: total,
                      totalIncome: summary['income'] ?? 0,
                      totalExpense: summary['expense'] ?? 0,
                      isBalanceVisible: isBalanceVisible,
                      onToggleVisibility: () =>
                          ref.read(balanceVisibleProvider.notifier).toggle(),
                    ),
                    loading: () => TotalBalanceCard(
                      totalBalance: total,
                      totalIncome: 0,
                      totalExpense: 0,
                      isBalanceVisible: isBalanceVisible,
                      onToggleVisibility: () =>
                          ref.read(balanceVisibleProvider.notifier).toggle(),
                    ),
                    error: (_, __) => TotalBalanceCard(
                      totalBalance: total,
                      totalIncome: 0,
                      totalExpense: 0,
                      isBalanceVisible: isBalanceVisible,
                      onToggleVisibility: () =>
                          ref.read(balanceVisibleProvider.notifier).toggle(),
                    ),
                  ),
                  loading: () => const _LoadingCard(
                    height: 180,
                    label: 'Memuat saldo...',
                  ),
                  error: (e, _) => _ErrorCard(
                    label: 'Gagal memuat saldo',
                    onRetry: () {
                      ref.invalidate(totalBalanceProvider);
                      ref.invalidate(monthlySummaryProvider);
                    },
                  ),
                ),
              ),
            ),

            // ── Recent Transactions ────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Transaksi Terakhir',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    // Only the newest few are shown here; the full list
                    // lives on the Riwayat tab.
                    TextButton(
                      onPressed: () =>
                          ref.read(bottomNavIndexProvider.notifier).state = 1,
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: recentTxAsync.when(
                data: (txList) => txList.isEmpty
                    ? SliverToBoxAdapter(
                        child: _EmptyTransactions(
                          onAdd: () => _openAddTransaction(context),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => TransactionItem(
                            data: txList[index],
                            onTap: () =>
                                _showTxDetail(context, txList[index]),
                          ),
                          childCount: txList.length,
                        ),
                      ),
                loading: () => const SliverToBoxAdapter(
                  child: _LoadingCard(
                    height: 120,
                    label: 'Memuat transaksi terakhir...',
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: _ErrorCard(
                    label: 'Gagal memuat transaksi',
                    onRetry: () =>
                        ref.invalidate(recentTransactionsProvider),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-dashboard',
        onPressed: () => _openAddTransaction(context),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.background,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  void _openAddTransaction(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddTransactionPage()),
    );
  }

  void _showTxDetail(BuildContext context, TransactionWithDetails tx) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailSheet(data: tx),
    );
  }

  void _showEditNameDialog(
      BuildContext context, WidgetRef ref, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ubah Nama'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(
            hintText: 'Masukkan nama kamu',
            counterText: '',
          ),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              ref.read(userNameProvider.notifier).setName(value);
              Navigator.pop(ctx);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text;
              if (value.trim().isNotEmpty) {
                ref.read(userNameProvider.notifier).setName(value);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  final double height;
  final String label;

  const _LoadingCard({
    required this.height,
    this.label = 'Memuat data...',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String label;
  final VoidCallback? onRetry;

  const _ErrorCard({
    this.label = 'Terjadi kesalahan memuat data',
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(44, 36),
              ),
              child: const Text('Coba Lagi',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyTransactions({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined,
              color: AppColors.textSecondary, size: 60),
          const SizedBox(height: 16),
          Text(
            'Belum ada transaksi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mulai catat pemasukan atau pengeluaran Anda',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Catat Transaksi'),
          ),
        ],
      ),
    );
  }
}
