import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';
import 'signup_screen.dart';

/// Landing screen: role choice, how it works, demo entries.
class WelcomeScreen extends ConsumerWidget {
  /// Creates the welcome screen.
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: <Color>[SapColors.deepGreen, SapColors.primary]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: const Text('💚', style: TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Sap Moni', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      Text('Sierra Leone • WhatsApp Status money', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Turn your WhatsApp\nStatus into income.',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1.12),
            ),
            const SizedBox(height: 10),
            Text(
              'Post an advertiser\'s picture to your WhatsApp Status, submit a screenshot of the views, and get paid per verified view — withdrawn straight to Orange Money or AfriMoney.',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.45),
            ),
            const SizedBox(height: 20),
            _RoleCard(
              icon: '📢',
              title: 'I am a Publisher',
              subtitle: 'Earn money posting adverts to my WhatsApp Status',
              color: SapColors.primary,
              onTap: () => context.push(SignupScreen.route(role: UserRole.publisher)),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: '🏪',
              title: 'I am an Advertiser',
              subtitle: 'Reach thousands of WhatsApp users through local publishers',
              color: SapColors.accent,
              onTap: () => context.push(SignupScreen.route(role: UserRole.advertiser)),
            ),
            const SizedBox(height: 24),
            const Text('How Sap Moni works', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            const _StepRow(
              number: '1',
              title: 'Sign up free',
              body: 'Create your account in a few minutes. No subscription, no fees to join.',
            ),
            const _StepRow(
              number: '2',
              title: 'Receive a mission',
              body: 'Advertisers match campaigns to your audience, city and typical views.',
            ),
            const _StepRow(
              number: '3',
              title: 'Post to WhatsApp Status',
              body: 'Download the advert picture and post it to your Status for 24 hours.',
            ),
            const _StepRow(
              number: '4',
              title: 'Submit proof & get paid',
              body: 'Screenshot your views within 24 hours. Verified earnings land in your Sap Moni wallet.',
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    const Text('💸', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Publishers earn Le 0.015–0.03 per verified view and can withdraw from Le 5 via mobile money.',
                        style: TextStyle(color: Colors.grey.shade800, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Try the demo (no signup needed)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      try {
                        await ref.read(appControllerProvider.notifier).loginDemoPublisher();
                        if (context.mounted) {
                          showSapSnack(context, 'Signed in as demo publisher Fatima Kamara');
                        }
                      } catch (error) {
                        if (context.mounted) {
                          showSapError(context, error);
                        }
                      }
                    },
                    child: const Text('Demo Publisher'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      try {
                        await ref.read(appControllerProvider.notifier).loginDemoAdvertiser();
                        if (context.mounted) {
                          showSapSnack(context, 'Signed in as demo advertiser Krio Bites');
                        }
                      } catch (error) {
                        if (context.mounted) {
                          showSapError(context, error);
                        }
                      }
                    },
                    child: const Text('Demo Advertiser'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '133,000+ publishers already earn this way across West Africa. Sap Moni brings the same model home to Sierra Leone 🇸🇱',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.icon, required this.title, required this.subtitle, required this.color, required this.onTap});

  final String icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(icon, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.35)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.title, required this.body});

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 15,
            backgroundColor: SapColors.primary,
            child: Text(number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(body, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
