import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

IconData _iconFor(TransactionType type) {
  switch (type) {
    case TransactionType.missionEarning:
      return Icons.campaign_outlined;
    case TransactionType.referralEarning:
      return Icons.card_giftcard_outlined;
    case TransactionType.taskReward:
      return Icons.task_alt;
    case TransactionType.welcomeBonus:
      return Icons.celebration_outlined;
    case TransactionType.withdrawal:
      return Icons.account_balance_wallet_outlined;
    case TransactionType.campaignFunding:
      return Icons.campaign;
  }
}

/// Wallet tab: balance, history, withdraw entry point.
class WalletScreen extends ConsumerWidget {
  /// Creates the wallet screen.
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final bool isPublisher = user.role == UserRole.publisher;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        const Text('Wallet', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(
          isPublisher ? 'Earnings from verified views & referrals.' : 'Campaign funds and launch credit.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 18),
        BalanceCard(
          balance: user.balance,
          subtitle: isPublisher
              ? 'Min withdrawal ${SapMoney.leones(kMinWithdrawalLeones)} • ${user.paymentProvider.label}'
              : 'Available to fund new campaigns',
          onWithdraw: isPublisher ? () => context.push('/withdraw') : null,
          onTopUp: isPublisher ? null : () => context.push('/campaign/create'),
        ),
        if (isPublisher) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.push('/referrals'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    const Text('🤝', style: TextStyle(fontSize: 26)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('Referral earnings', style: TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            '${SapMoney.leones(state.referralEarnings)} from ${state.referrals.length} invites',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const Text('Recent activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (state.transactions.isEmpty)
          const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No transactions yet',
            message: 'Earnings, payouts and campaign funding will appear here.',
          )
        else
          ...state.transactions.map((WalletTransaction transaction) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: SapColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(_iconFor(transaction.type), color: SapColors.deepGreen, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                transaction.title,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${transaction.subtitle} • ${SapMoney.date(transaction.date)}',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              SapMoney.signedLeones(transaction.amount),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: transaction.amount >= 0 ? SapColors.primary : Colors.black87,
                              ),
                            ),
                            if (transaction.isPending)
                              const StatusPill(label: 'Pending', color: Color(0xFFE65100)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Withdraw-to-mobile-money screen.
class WithdrawScreen extends ConsumerStatefulWidget {
  /// Creates the withdraw screen.
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  PaymentProvider _provider = PaymentProvider.orangeMoney;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit(UserProfile user) async {
    final double? amount = double.tryParse(_amount.text.trim());
    if (amount == null) {
      showSapError(context, const FormatException('Enter an amount to withdraw.'));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ref.read(appControllerProvider.notifier).withdraw(
            amount: amount,
            provider: _provider,
            phoneNumber: _phone.text.isEmpty ? user.paymentNumber : _phone.text,
          );
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          icon: const Text('💸', style: TextStyle(fontSize: 38)),
          title: const Text('Payout requested'),
          content: Text(
            '${SapMoney.leones(amount)} is on its way to your ${_provider.label} wallet '
            '(${_phone.text.isEmpty ? user.paymentNumber : SlPhone.normalise(_phone.text)}). '
            'Most payouts arrive within a few minutes.',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.go('/');
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        showSapError(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return Scaffold(appBar: AppBar(title: const Text('Withdraw')), body: const Center(child: CircularProgressIndicator()));
    }
    _provider = user.paymentProvider;
    if (_phone.text.isEmpty) {
      _phone.text = user.paymentNumber;
    }
    final double? amount = double.tryParse(_amount.text.trim());
    final bool canWithdraw = amount != null && amount >= kMinWithdrawalLeones && amount <= user.balance;

    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          BalanceCard(balance: user.balance, subtitle: 'Available to withdraw • Min ${SapMoney.leones(kMinWithdrawalLeones)}'),
          const SizedBox(height: 20),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: const InputDecoration(
              labelText: 'Amount (Le)',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: <double>[10, 20, 50, 100].where((double v) => v <= user.balance).map((double value) {
              return ActionChip(
                label: Text('Le ${value.toStringAsFixed(0)}'),
                onPressed: () => setState(() => _amount.text = value.toStringAsFixed(0)),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text('Send to', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          SegmentedButton<PaymentProvider>(
            segments: PaymentProvider.values
                .map(
                  (PaymentProvider provider) => ButtonSegment<PaymentProvider>(
                    value: provider,
                    label: Text(provider == PaymentProvider.orangeMoney ? 'Orange Money' : 'AfriMoney'),
                    icon: Text(provider == PaymentProvider.orangeMoney ? '🟠' : '🔵'),
                  ),
                )
                .toList(),
            selected: <PaymentProvider>{_provider},
            onSelectionChanged: (Set<PaymentProvider> values) => setState(() => _provider = values.first),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: '${_provider.label} number',
              prefixIcon: const Icon(Icons.phone_android_outlined),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Fees: Sap Moni charges no withdrawal fee. Your provider\'s standard charges may apply.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: (_isSubmitting || !canWithdraw) ? null : () => _submit(user),
            child: _isSubmitting
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                : Text('Withdraw ${amount != null && amount > 0 ? SapMoney.leones(amount) : ''}'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
