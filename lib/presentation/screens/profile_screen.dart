import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Profile tab: account details, audience, payout method, sign out.
class ProfileScreen extends ConsumerWidget {
  /// Creates the profile screen.
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final bool isPublisher = user.role == UserRole.publisher;
    final String initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((String part) => part.isEmpty ? '' : part[0].toUpperCase())
        .join();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        const Text('Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 32,
                  backgroundColor: SapColors.primary,
                  child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(
                        isPublisher ? 'Publisher • ${user.city}' : (user.businessName.isEmpty ? 'Advertiser • ${user.city}' : 'Advertiser • ${user.businessName}'),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      StatusPill(label: isPublisher ? '💚 Publisher' : '🏪 Advertiser', color: SapColors.primary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: <Widget>[
              _InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: user.phone),
              const Divider(height: 1),
              _InfoRow(icon: Icons.location_city_outlined, label: 'City / Town', value: user.city),
              const Divider(height: 1),
              _InfoRow(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Payout method',
                value: '${user.paymentProvider.label} • ${user.paymentNumber}',
              ),
              const Divider(height: 1),
              _InfoRow(icon: Icons.card_giftcard_outlined, label: 'Referral code', value: user.referralCode),
            ],
          ),
        ),
        if (isPublisher) ...<Widget>[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Expanded(child: StatBlock(value: SapMoney.compact(user.audienceViews), label: 'Typical status views', icon: Icons.visibility_outlined)),
                  Expanded(child: StatBlock(value: SapMoney.compact(user.contacts), label: 'WhatsApp contacts', icon: Icons.people_outline)),
                  Expanded(child: StatBlock(value: '${state.totalVerifiedViews}', label: 'Lifetime verified views', icon: Icons.verified_outlined)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Text('Publisher trust score', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('${(state.trustScore * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: state.trustScore,
            backgroundColor: const Color(0xFFE3ECE6),
            color: SapColors.primary,
            minHeight: 7,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _showAudienceEditor(context, ref, user),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Update audience stats'),
          ),
          const SizedBox(height: 6),
          Text(
            'Advertisers match missions to publishers with stronger audiences — accurate stats get you better missions.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
          ),
        ] else ...<Widget>[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: StatBlock(
                      value: '${state.myCampaigns.length}',
                      label: 'Campaigns',
                      icon: Icons.campaign_outlined,
                    ),
                  ),
                  Expanded(
                    child: StatBlock(
                      value: SapMoney.compact(
                        state.myCampaigns.fold<int>(0, (int sum, Campaign c) => sum + c.acceptedPublishers),
                      ),
                      label: 'Publishers reached',
                      icon: Icons.people_outline,
                    ),
                  ),
                  Expanded(
                    child: StatBlock(
                      value: SapMoney.compact(
                        state.myCampaigns.fold<int>(0, (int sum, Campaign c) => sum + c.verifiedViews),
                      ),
                      label: 'Verified views',
                      icon: Icons.visibility_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (isPublisher)
          ListTile(
            leading: const Icon(Icons.card_giftcard_outlined, color: SapColors.primary),
            title: const Text('Ambassador referrals'),
            subtitle: const Text('Invite publishers, earn commission'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => context.push('/referrals'),
          ),
        ListTile(
          leading: const Icon(Icons.fact_check_outlined, color: SapColors.primary),
          title: const Text('Proof review queue'),
          subtitle: Text(
            state.pendingReviews.isEmpty
                ? 'Nothing waiting for review'
                : '${state.pendingReviews.length} proof${state.pendingReviews.length == 1 ? '' : 's'} to check',
          ),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => context.push('/review'),
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined, color: SapColors.primary),
          title: const Text('Notifications'),
          subtitle: Text(state.unreadCount > 0 ? '${state.unreadCount} unread' : 'All caught up'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => context.push('/notifications'),
        ),
        ListTile(
          leading: const Icon(Icons.shield_outlined, color: SapColors.primary),
          title: const Text('Trust & safety'),
          subtitle: const Text('How Sap Moni verifies proofs and payouts'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => showDialog<void>(
            context: context,
            builder: (BuildContext dialogContext) => AlertDialog(
              title: const Text('Trust & safety'),
              content: const Text(
                'Every proof screenshot is checked before earnings are credited. '
                'Publishers must keep adverts live for the full duration and submit genuine screenshots. '
                'Repeated fake proofs lead to account suspension. Payouts go only to the mobile-money '
                'number on your profile.',
              ),
              actions: <Widget>[
                FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Got it')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(appControllerProvider.notifier).logout();
            if (context.mounted) {
              context.go('/welcome');
            }
          },
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 12),
        Text(
          'Sap Moni • Sierra Leone 🇸🇱 • Money in Leones (SLE)',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _showAudienceEditor(BuildContext context, WidgetRef ref, UserProfile user) async {
    final TextEditingController viewsController = TextEditingController(text: '${user.audienceViews}');
    final TextEditingController contactsController = TextEditingController(text: '${user.contacts}');
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Update audience stats'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: viewsController,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Typical status views'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: contactsController,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'WhatsApp contacts'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) {
      return;
    }
    await ref.read(appControllerProvider.notifier).updateAudience(
          audienceViews: int.tryParse(viewsController.text) ?? user.audienceViews,
          contacts: int.tryParse(contactsController.text) ?? user.contacts,
        );
    if (context.mounted) {
      showSapSnack(context, 'Audience stats updated');
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Icon(icon, color: SapColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade600))),
          Flexible(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
