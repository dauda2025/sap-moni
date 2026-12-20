import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';
import '../widgets/mission_card.dart';

/// Second tab: missions for publishers, campaigns for advertisers.
class ActivityScreen extends ConsumerWidget {
  /// Creates the activity screen.
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return user.role == UserRole.publisher ? _PublisherActivity(state: state) : _AdvertiserActivity(state: state);
  }
}

class _PublisherActivity extends StatelessWidget {
  const _PublisherActivity({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        const Text('Missions', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(
          'Accept a mission, post it for 24 hours, submit proof, get paid.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 18),
        if (state.activeMissions.isNotEmpty) ...<Widget>[
          const Text('In progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...state.activeMissions.map((Mission mission) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MissionCard(mission: mission),
              )),
          const SizedBox(height: 8),
        ],
        const Text('Available for you', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (state.availableMissions.isEmpty)
          const EmptyState(
            icon: Icons.hourglass_empty,
            title: 'Nothing available yet',
            message: 'New campaigns are matched to publishers daily. Pull to refresh later.',
          )
        else
          ...state.availableMissions.map((Mission mission) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MissionCard(mission: mission),
              )),
        if (state.completedMissions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          const Text('Completed', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...state.completedMissions.map((Mission mission) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MissionCard(mission: mission),
              )),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _AdvertiserActivity extends StatelessWidget {
  const _AdvertiserActivity({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final List<Campaign> mine = state.myCampaigns;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: Text('Campaigns', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
            FilledButton.icon(
              onPressed: () => context.push('/campaign/create'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Publishers post your advert to their WhatsApp Status and prove the views.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 18),
        if (mine.isEmpty)
          const EmptyState(
            icon: Icons.campaign_outlined,
            title: 'No campaigns yet',
            message: 'Create a campaign with your budget and target views — Sap Moni handles publisher matching and proof checks.',
          )
        else
          ...mine.map((Campaign campaign) {
            final ({String label, Color color}) style = campaignStatusStyle(campaign.status);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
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
                        const SizedBox(height: 10),
                        Text(
                          '${campaign.acceptedPublishers} publishers • ${SapMoney.compact(campaign.verifiedViews)} verified views • ${SapMoney.leones(campaign.spent)} spent',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: campaign.spendProgress,
                          backgroundColor: const Color(0xFFE3ECE6),
                          color: const Color(0xFF0B7A3E),
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
      ],
    );
  }
}
