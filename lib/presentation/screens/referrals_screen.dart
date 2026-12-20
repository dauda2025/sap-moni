import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formatters.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Ambassador / referral screen with paid tasks.
class ReferralsScreen extends ConsumerWidget {
  /// Creates the referrals screen.
  const ReferralsScreen({super.key});

  Future<void> _shareLink(BuildContext context, UserProfile user) async {
    final String link = 'https://sapmoni.sl/join/${user.referralCode}';
    final Uri uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent('Join Sap Moni and earn money from your WhatsApp Status! Sign up free: $link')}');
    final bool opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
        showSapSnack(context, 'Referral link copied — share it anywhere');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return Scaffold(appBar: AppBar(title: const Text('Referrals')), body: const Center(child: CircularProgressIndicator()));
    }
    final int active = state.referrals.where((ReferralInvite r) => r.statusLabel == 'Active').length;
    final String link = 'sapmoni.sl/join/${user.referralCode}';

    return Scaffold(
      appBar: AppBar(title: const Text('Ambassador referrals')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text('Earn more by inviting publishers', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.25)),
          const SizedBox(height: 8),
          Text(
            'You earn commission on every verified view your referrals generate — forever, no cap. The more active publishers in your network, the more you earn per view yourself.',
            style: TextStyle(color: Colors.grey.shade700, height: 1.45),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Your referral link', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: const Color(0xFFF1F8E9), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: <Widget>[
                        Expanded(child: Text(link, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          tooltip: 'Copy link',
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: 'https://$link'));
                            if (context.mounted) {
                              showSapSnack(context, 'Link copied');
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _shareLink(context, user),
                          icon: const Text('💬'),
                          label: const Text('Share on WhatsApp'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: user.referralCode));
                            if (context.mounted) {
                              showSapSnack(context, 'Code ${user.referralCode} copied');
                            }
                          },
                          icon: const Icon(Icons.card_giftcard_outlined),
                          label: Text('Code: ${user.referralCode}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Expanded(child: StatBlock(value: '$active', label: 'Active referrals')),
                  Expanded(child: StatBlock(value: '${state.referrals.length}', label: 'Total invites')),
                  Expanded(child: StatBlock(value: SapMoney.leones(state.referralEarnings), label: 'Commission earned')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Paid tasks', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...state.tasks.map((PaidTask task) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('🎯', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(task.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(task.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4)),
                              const SizedBox(height: 8),
                              if (task.isCompleted)
                                const StatusPill(label: 'Reward claimed ✓', color: Color(0xFF0B7A3E))
                              else
                                FilledButton(
                                  onPressed: () async {
                                    try {
                                      await ref.read(appControllerProvider.notifier).claimTask(task.id);
                                      if (context.mounted) {
                                        showSapSnack(context, '${SapMoney.leones(task.reward)} added to your wallet');
                                      }
                                    } catch (error) {
                                      if (context.mounted) {
                                        showSapError(context, error);
                                      }
                                    }
                                  },
                                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                                  child: Text('Claim ${SapMoney.leones(task.reward)}'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 12),
          const Text('Your network', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (state.referrals.isEmpty)
            const EmptyState(
              icon: Icons.people_outline,
              title: 'No referrals yet',
              message: 'Share your link and your first commission will appear here.',
            )
          else
            ...state.referrals.map((ReferralInvite invite) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            backgroundColor: const Color(0xFFE8F5E9),
                            child: Text(
                              invite.name.isEmpty ? '?' : invite.name[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF064E2A)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(invite.name, style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(
                                  '${invite.phone} • ${SapMoney.date(invite.joinedAt)}',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(SapMoney.leones(invite.earned), style: const TextStyle(fontWeight: FontWeight.w800)),
                              StatusPill(
                                label: invite.statusLabel,
                                color: invite.statusLabel == 'Active' ? const Color(0xFF0B7A3E) : Colors.blueGrey,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
