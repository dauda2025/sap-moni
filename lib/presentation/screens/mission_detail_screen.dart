import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';
import '../widgets/countdown.dart';
import 'submit_proof_screen.dart';

/// Publisher mission detail: accept → post to WhatsApp → submit proof.
class MissionDetailScreen extends ConsumerWidget {
  /// Creates the mission detail screen.
  const MissionDetailScreen({super.key, required this.missionId});

  /// Mission id from the route.
  final String missionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    Mission? mission;
    for (final Mission candidate in state.missions) {
      if (candidate.id == missionId) {
        mission = candidate;
      }
    }
    if (mission == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mission')),
        body: const EmptyState(icon: Icons.search_off, title: 'Mission not found', message: 'This mission may have expired or been removed.'),
      );
    }
    final Mission current = mission;
    final ({String label, Color color}) style = missionStatusStyle(current.status);
    Campaign? campaign;
    for (final Campaign candidate in state.campaigns) {
      if (candidate.id == current.campaignId) {
        campaign = candidate;
      }
    }
    final Campaign? linkedCampaign = campaign;

    return Scaffold(
      appBar: AppBar(title: const Text('Mission')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          CreativeArtwork(
            emoji: current.creativeEmoji,
            color: current.creativeColor,
            title: current.title,
            businessName: current.businessName,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(current.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.2)),
              ),
              StatusPill(label: style.label, color: style.color),
            ],
          ),
          const SizedBox(height: 4),
          Text(current.businessName, style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Expanded(child: StatBlock(value: SapMoney.ratePerView(current.ratePerView).replaceAll(' per view', ''), label: 'Per verified view')),
                  Expanded(child: StatBlock(value: '${current.durationHours}h', label: 'Status duration')),
                  Expanded(child: StatBlock(value: SapMoney.leones(current.earningsForViews(500)), label: 'At 500 views')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Caption to post', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(current.caption, style: const TextStyle(height: 1.45)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '#${current.captionWithCode.split('#').last}  (mission code)',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF064E2A)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 19),
                    tooltip: 'Copy caption with code',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: current.captionWithCode));
                      if (context.mounted) {
                        showSapSnack(context, 'Caption with mission code copied');
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('What to do', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const _Instruction(step: '1', text: 'Download/save the advert picture above (long-press in WhatsApp after opening).'),
          const _Instruction(step: '2', text: 'Post it to your WhatsApp Status with the caption. Keep it up for the full duration.'),
          const _Instruction(step: '3', text: 'Tap "I have posted" below so we start your timer.'),
          const _Instruction(step: '4', text: 'Before the timer ends, screenshot the views count and submit it here.'),
          if (linkedCampaign != null && linkedCampaign.trackedLink.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Card(
              child: ListTile(
                leading: const Icon(Icons.link, color: SapColors.primary),
                title: Text(
                  linkedCampaign.trackedLink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${linkedCampaign.linkClicks} clicks tracked'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () async {
                  await ref.read(appControllerProvider.notifier).trackLinkClick(linkedCampaign);
                  final String raw = linkedCampaign.trackedLink;
                  final Uri? uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (current.status == MissionStatus.posted && current.proofDeadline != null) ...<Widget>[
            Card(
              color: const Color(0xFFFFF3E0),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('⏳ Proof window is running', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    CountdownLabel(deadline: current.proofDeadline!),
                    const SizedBox(height: 4),
                    Text(
                      'Posted ${SapMoney.dateTime(current.postedAt!)}. Submit your screenshot before ${SapMoney.dateTime(current.proofDeadline!)}.',
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (current.status == MissionStatus.approved) ...<Widget>[
            Card(
              color: const Color(0xFFE8F5E9),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('✅ Earnings credited', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      '${SapMoney.leones(current.earnedAmount ?? 0)} earned from ${current.proofViews ?? 0} verified views. Find it in your Wallet.',
                      style: TextStyle(color: Colors.grey.shade800, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (current.status == MissionStatus.rejected) ...<Widget>[
            Card(
              color: const Color(0xFFFFEBEE),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('⚠️ Proof not verified', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(current.rejectionReason ?? 'The proof did not pass verification.', style: const TextStyle(height: 1.4)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _BottomAction(mission: current),
          const SizedBox(height: 12),
          Text(
            'Never post adverts that break WhatsApp rules. Sap Moni verifies every screenshot before paying.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

}

class _Instruction extends StatelessWidget {
  const _Instruction({required this.step, required this.text});

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 13,
            backgroundColor: SapColors.primary.withValues(alpha: 0.15),
            child: Text(step, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SapColors.deepGreen)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: Colors.grey.shade800, height: 1.4))),
        ],
      ),
    );
  }
}

class _BottomAction extends ConsumerWidget {
  const _BottomAction({required this.mission});

  final Mission mission;

  Future<void> _openWhatsApp(BuildContext context) async {
    final Uri uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(mission.captionWithCode)}');
    final bool opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showSapError(context, const FormatException('Could not open WhatsApp. Open it manually and post the advert picture.'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (mission.status) {
      case MissionStatus.available:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FilledButton.icon(
              onPressed: () async {
                try {
                  await ref.read(appControllerProvider.notifier).acceptMission(mission.id);
                  if (context.mounted) {
                    showSapSnack(context, 'Mission accepted — now post it to your Status');
                  }
                } catch (error) {
                  if (context.mounted) {
                    showSapError(context, error);
                  }
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Accept mission'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _openWhatsApp(context),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open WhatsApp'),
            ),
          ],
        );
      case MissionStatus.accepted:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FilledButton.icon(
              onPressed: () => _openWhatsApp(context),
              style: FilledButton.styleFrom(backgroundColor: SapColors.whatsapp, foregroundColor: Colors.white),
              icon: const Text('💬'),
              label: const Text('Post to WhatsApp Status'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () async {
                try {
                  await ref.read(appControllerProvider.notifier).markPosted(mission.id);
                  if (context.mounted) {
                    showSapSnack(context, 'Posted! Your 24-hour timer has started ⏳');
                  }
                } catch (error) {
                  if (context.mounted) {
                    showSapError(context, error);
                  }
                }
              },
              child: const Text('I have posted it — start timer'),
            ),
          ],
        );
      case MissionStatus.posted:
        return FilledButton.icon(
          onPressed: () => context.push(SubmitProofScreen.route(mission.id)),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Submit proof screenshot'),
        );
      case MissionStatus.approved:
        return FilledButton.icon(
          onPressed: () => context.push('/withdraw'),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: const Text('Withdraw my earnings'),
        );
      case MissionStatus.proofSubmitted:
        return const OutlinedButton(onPressed: null, child: Text('Waiting for verification…'));
      case MissionStatus.rejected:
      case MissionStatus.expired:
        return FilledButton(onPressed: () => context.go('/activity'), child: const Text('Find another mission'));
    }
  }
}
