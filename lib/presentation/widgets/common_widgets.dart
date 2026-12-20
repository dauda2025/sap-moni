import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';

/// Gradient "creative" artwork used in place of advertiser images in the MVP.
class CreativeArtwork extends StatelessWidget {
  /// Creates artwork.
  const CreativeArtwork({
    super.key,
    required this.emoji,
    required this.color,
    required this.title,
    required this.businessName,
    this.height = 150,
  });

  /// Emoji artwork.
  final String emoji;

  /// Background colour value.
  final int color;

  /// Campaign headline inside the creative.
  final String title;

  /// Business name inside the creative.
  final String businessName;

  /// Artwork height.
  final double height;

  @override
  Widget build(BuildContext context) {
    final Color base = Color(color);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: <Color>[base, Color.lerp(base, Colors.black, 0.25)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  businessName.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            'Post to your WhatsApp Status • 24h',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Small coloured status pill.
class StatusPill extends StatelessWidget {
  /// Creates a pill.
  const StatusPill({super.key, required this.label, required this.color});

  /// Pill text.
  final String label;

  /// Pill colour.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Label/colour for a mission status.
({String label, Color color}) missionStatusStyle(MissionStatus status) {
  switch (status) {
    case MissionStatus.available:
      return (label: 'Available', color: SapColors.primary);
    case MissionStatus.accepted:
      return (label: 'Accepted', color: const Color(0xFF1565C0));
    case MissionStatus.posted:
      return (label: 'Posted • proof due', color: const Color(0xFFE65100));
    case MissionStatus.proofSubmitted:
      return (label: 'Verifying proof', color: const Color(0xFF6A1B9A));
    case MissionStatus.approved:
      return (label: 'Paid', color: SapColors.primary);
    case MissionStatus.rejected:
      return (label: 'Not verified', color: const Color(0xFFC62828));
    case MissionStatus.expired:
      return (label: 'Expired', color: Colors.blueGrey);
  }
}

/// Label/colour for a campaign status.
({String label, Color color}) campaignStatusStyle(CampaignStatus status) {
  switch (status) {
    case CampaignStatus.running:
      return (label: 'Running', color: SapColors.primary);
    case CampaignStatus.paused:
      return (label: 'Paused', color: const Color(0xFFE65100));
    case CampaignStatus.ended:
      return (label: 'Ended', color: Colors.blueGrey);
  }
}

/// A single stat block used on dashboards.
class StatBlock extends StatelessWidget {
  /// Creates a stat block.
  const StatBlock({super.key, required this.value, required this.label, this.icon});

  /// Big value.
  final String value;

  /// Small label.
  final String label;

  /// Optional icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (icon != null) Icon(icon, size: 18, color: SapColors.primary),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }
}

/// Green gradient balance card used on home and wallet.
class BalanceCard extends StatelessWidget {
  /// Creates a balance card.
  const BalanceCard({super.key, required this.balance, required this.subtitle, this.onWithdraw, this.onTopUp});

  /// Balance in Leones.
  final double balance;

  /// Small line under the balance.
  final String subtitle;

  /// Withdraw tap handler (hidden when null).
  final VoidCallback? onWithdraw;

  /// Top-up tap handler (hidden when null).
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: <Color>[SapColors.deepGreen, SapColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'SAP MONI BALANCE',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              const Text('💚', style: TextStyle(fontSize: 18)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            SapMoney.leones(balance),
            style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          if (onWithdraw != null || onTopUp != null) ...<Widget>[
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                if (onWithdraw != null)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onWithdraw,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: SapColors.deepGreen,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                      label: const Text('Withdraw'),
                    ),
                  ),
                if (onWithdraw != null && onTopUp != null) const SizedBox(width: 10),
                if (onTopUp != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onTopUp,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Top up'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Empty-state placeholder.
class EmptyState extends StatelessWidget {
  /// Creates an empty state.
  const EmptyState({super.key, required this.icon, required this.title, required this.message});

  /// Icon.
  final IconData icon;

  /// Title.
  final String title;

  /// Message.
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 44, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message, style: TextStyle(color: Colors.grey.shade600), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Shows a green success snackbar.
void showSapSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: SapColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

/// Shows an error snackbar.
void showSapError(BuildContext context, Object error) {
  final String message = error is FormatException ? error.message : error.toString();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFC62828),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}
