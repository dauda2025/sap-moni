import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../domain/entities.dart';
import 'common_widgets.dart';
import 'countdown.dart';

/// Card for one publisher mission.
class MissionCard extends StatelessWidget {
  /// Creates a mission card.
  const MissionCard({super.key, required this.mission});

  /// Mission to display.
  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final ({String label, Color color}) style = missionStatusStyle(mission.status);
    final String potential = SapMoney.leones(mission.earningsForViews(300));
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/mission/${mission.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Color(mission.creativeColor).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(mission.creativeEmoji, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          mission.title,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          mission.businessName,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  StatusPill(label: style.label, color: style.color),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _MetaChip(icon: Icons.visibility_outlined, label: SapMoney.ratePerView(mission.ratePerView)),
                  const SizedBox(width: 8),
                  _MetaChip(icon: Icons.schedule, label: '${mission.durationHours}h status'),
                ],
              ),
              const SizedBox(height: 8),
              if (mission.status == MissionStatus.posted && mission.proofDeadline != null)
                CountdownLabel(deadline: mission.proofDeadline!)
              else if (mission.status == MissionStatus.approved && mission.earnedAmount != null)
                Text(
                  'Earned ${SapMoney.leones(mission.earnedAmount!)} • ${mission.proofViews ?? 0} views',
                  style: const TextStyle(color: Color(0xFF0B7A3E), fontWeight: FontWeight.w700, fontSize: 13),
                )
              else
                Text(
                  'Potential ~$potential at 300 views',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: const Color(0xFFF0F4F1), borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade800, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
