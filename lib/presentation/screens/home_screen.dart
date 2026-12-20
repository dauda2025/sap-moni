import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';
import '../widgets/countdown.dart';
import '../widgets/mission_card.dart';

/// Role-aware home tab.
class HomeScreen extends ConsumerWidget {
  /// Creates the home screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return user.role == UserRole.publisher ? _PublisherHome(state: state) : _AdvertiserHome(state: state);
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.state, required this.subtitle});

  final AppState state;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final UserProfile user = state.user!;
    final String initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((String part) => part.isEmpty ? '' : part[0].toUpperCase())
        .join();
    return Row(
      children: <Widget>[
        CircleAvatar(
          radius: 24,
          backgroundColor: SapColors.primary.withValues(alpha: 0.15),
          child: Text(initials, style: const TextStyle(fontWeight: FontWeight.w800, color: SapColors.deepGreen)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Sah ${user.name.split(' ').first} 👋',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            isLabelVisible: state.unreadCount > 0,
            label: Text('${state.unreadCount}'),
            child: const Icon(Icons.notifications_outlined),
          ),
          tooltip: 'Notifications',
        ),
      ],
    );
  }
}

class _PublisherHome extends StatelessWidget {
  const _PublisherHome({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final UserProfile user = state.user!;
    final List<Mission> posted = state.activeMissions
        .where((Mission m) => m.status == MissionStatus.posted)
        .toList();
    final List<Mission> accepted = state.activeMissions
        .where((Mission m) => m.status == MissionStatus.accepted)
        .toList();
    final Mission? urgent = posted.isNotEmpty ? posted.first : (accepted.isNotEmpty ? accepted.first : null);

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          _HomeHeader(state: state, subtitle: '${user.city} • ${SapMoney.compact(user.audienceViews)} typical views'),
          const SizedBox(height: 18),
          BalanceCard(
            balance: user.balance,
            subtitle: 'Withdraw from ${SapMoney.leones(5)} to Orange Money / AfriMoney',
            onWithdraw: () => context.push('/withdraw'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Expanded(child: StatBlock(value: '${state.totalVerifiedViews}', label: 'Verified views', icon: Icons.visibility_outlined)),
                  Expanded(child: StatBlock(value: '${state.completedMissions.length}', label: 'Missions paid', icon: Icons.task_alt)),
                  Expanded(child: StatBlock(value: SapMoney.leones(state.referralEarnings), label: 'Referral earnings', icon: Icons.card_giftcard_outlined)),
                ],
              ),
            ),
          ),
          if (urgent != null) ...<Widget>[
            const SizedBox(height: 18),
            const Text('Your active mission', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => context.push('/mission/${urgent.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(urgent.creativeEmoji, style: const TextStyle(fontSize: 26)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              urgent.title,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (urgent.status == MissionStatus.posted && urgent.proofDeadline != null)
                        CountdownLabel(deadline: urgent.proofDeadline!)
                      else
                        const Text(
                          'Accepted — post it to your WhatsApp Status now',
                          style: TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        SapMoney.ratePerView(urgent.ratePerView),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              const Expanded(child: Text('Available missions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              TextButton(onPressed: () => context.go('/activity'), child: const Text('See all')),
            ],
          ),
          const SizedBox(height: 4),
          if (state.availableMissions.isEmpty)
            const EmptyState(
              icon: Icons.hourglass_empty,
              title: 'No missions right now',
              message: 'New advertiser campaigns appear here. Check back soon or invite friends to grow the network.',
            )
          else
            ...state.availableMissions.take(3).map((Mission mission) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MissionCard(mission: mission),
                )),
          const SizedBox(height: 6),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.push('/referrals'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    const Text('🤝', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('Ambassador: earn from referrals', style: TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            'Your code ${user.referralCode} • ${state.referrals.where((ReferralInvite r) => r.statusLabel == 'Active').length} active publishers',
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
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _AdvertiserHome extends StatelessWidget {
  const _AdvertiserHome({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final UserProfile user = state.user!;
    final List<Campaign> mine = state.myCampaigns;
    final double spent = mine.fold<double>(0, (double sum, Campaign c) => sum + c.spent);
    final int views = mine.fold<int>(0, (int sum, Campaign c) => sum + c.verifiedViews);
    final int publishers = mine.fold<int>(0, (int sum, Campaign c) => sum + c.acceptedPublishers);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        _HomeHeader(state: state, subtitle: user.businessName.isEmpty ? user.city : user.businessName),
        const SizedBox(height: 18),
        BalanceCard(
          balance: user.balance,
          subtitle: 'Campaign wallet • fund new adverts from here',
          onWithdraw: () => context.push('/withdraw'),
          onTopUp: () => context.push('/campaign/create'),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Expanded(child: StatBlock(value: SapMoney.compact(publishers), label: 'Publishers posted', icon: Icons.people_outline)),
                Expanded(child: StatBlock(value: SapMoney.compact(views), label: 'Verified views', icon: Icons.visibility_outlined)),
                Expanded(child: StatBlock(value: SapMoney.leones(spent), label: 'Spent so far', icon: Icons.payments_outlined)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => context.push('/campaign/create'),
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Create a new campaign'),
        ),
        const SizedBox(height: 20),
        const Text('Your campaigns', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (mine.isEmpty)
          const EmptyState(
            icon: Icons.campaign_outlined,
            title: 'No campaigns yet',
            message: 'Create your first campaign and Sap Moni publishers will post it to their WhatsApp Statuses within hours.',
          )
        else
          ...mine.map((Campaign campaign) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CampaignTile(campaign: campaign),
              )),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                const Text('🇸🇱', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your adverts reach real people in Freetown, Bo, Kenema, Makeni and beyond — posted by trusted local publishers.',
                    style: TextStyle(color: Colors.grey.shade800, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _CampaignTile extends StatelessWidget {
  const _CampaignTile({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final ({String label, Color color}) style = campaignStatusStyle(campaign.status);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/campaign/${campaign.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(campaign.creativeEmoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      campaign.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusPill(label: style.label, color: style.color),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(child: StatBlock(value: SapMoney.compact(campaign.verifiedViews), label: 'Verified views')),
                  Expanded(child: StatBlock(value: '${campaign.acceptedPublishers}/${campaign.targetPublishers}', label: 'Publishers')),
                  Expanded(child: StatBlock(value: SapMoney.leones(campaign.spent), label: 'Spent')),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: campaign.spendProgress,
                backgroundColor: const Color(0xFFE3ECE6),
                color: SapColors.primary,
                minHeight: 7,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(
                '${SapMoney.leones(campaign.budget - campaign.spent)} budget left • ${SapMoney.ratePerView(campaign.ratePerView)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
