import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Manual review queue for proof screenshots flagged by the risk checks.
class ReviewScreen extends ConsumerWidget {
  /// Creates the review screen.
  const ReviewScreen({super.key});

  Future<void> _reject(BuildContext context, WidgetRef ref, Mission mission) async {
    final TextEditingController reason = TextEditingController(text: 'Screenshot could not be verified.');
    final bool? reject = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Reject this proof?'),
        content: TextField(
          controller: reason,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Reason shown to the publisher'),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reject != true) {
      return;
    }
    try {
      await ref.read(appControllerProvider.notifier).reviewProof(
            missionId: mission.id,
            approve: false,
            reason: reason.text.trim(),
          );
      if (context.mounted) {
        showSapSnack(context, 'Proof rejected');
      }
    } catch (error) {
      if (context.mounted) {
        showSapError(context, error);
      }
    }
  }

  Future<void> _approve(BuildContext context, WidgetRef ref, Mission mission) async {
    try {
      await ref.read(appControllerProvider.notifier).reviewProof(missionId: mission.id, approve: true);
      if (context.mounted) {
        showSapSnack(context, 'Proof approved and paid');
      }
    } catch (error) {
      if (context.mounted) {
        showSapError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    final UserProfile? user = state.user;
    final List<Mission> pending = user?.role == UserRole.advertiser
        ? state.pendingReviews.where((Mission m) {
            return state.myCampaigns.any((Campaign c) => c.id == m.campaignId);
          }).toList()
        : state.pendingReviews;

    return Scaffold(
      appBar: AppBar(title: const Text('Proof review queue')),
      body: pending.isEmpty
          ? const EmptyState(
              icon: Icons.fact_check_outlined,
              title: 'Nothing waiting for review',
              message: 'Proofs flagged by the anti-fraud checks land here for a human decision before payment.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: pending.length + 1,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Text(
                    '${pending.length} proof${pending.length == 1 ? '' : 's'} need a decision. Approve only when the screenshot is genuine.',
                    style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                  );
                }
                final Mission mission = pending[index - 1];
                final int views = mission.proofViews ?? 0;
                final double earnings = mission.earningsForViews(views);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text(mission.creativeEmoji, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    mission.title,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(mission.businessName, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: 'Risk $mission.riskScore',
                              color: mission.riskScore >= 60 ? const Color(0xFFC62828) : const Color(0xFFE65100),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Claimed views: $views  •  Expected payout: ${SapMoney.leones(earnings)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (mission.proofSubmittedAt != null)
                          Text(
                            'Submitted ${SapMoney.relative(mission.proofSubmittedAt!)}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                        if (mission.proofFlags.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (final String flag in mission.proofFlags)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text('⚠ $flag', style: const TextStyle(fontSize: 13, height: 1.35)),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _reject(context, ref, mission),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFC62828),
                                  minimumSize: const Size.fromHeight(44),
                                ),
                                icon: const Icon(Icons.close, size: 18),
                                label: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _approve(context, ref, mission),
                                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Approve & pay'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
