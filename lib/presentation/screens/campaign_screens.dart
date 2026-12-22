import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entities.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Advertiser campaign detail with live stats.
class CampaignDetailScreen extends ConsumerWidget {
  /// Creates the campaign detail screen.
  const CampaignDetailScreen({super.key, required this.campaignId});

  /// Campaign id.
  final String campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppState state = ref.watch(appControllerProvider);
    Campaign? campaign;
    for (final Campaign candidate in state.campaigns) {
      if (candidate.id == campaignId) {
        campaign = candidate;
      }
    }
    if (campaign == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Campaign')),
        body: const EmptyState(icon: Icons.search_off, title: 'Campaign not found', message: 'It may have been removed.'),
      );
    }
    final Campaign current = campaign;
    final ({String label, Color color}) style = campaignStatusStyle(current.status);
    final List<Mission> proofs = state.missions
        .where((Mission m) => m.campaignId == current.id && m.proofViews != null)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Campaign details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          CreativeArtwork(
            emoji: current.creativeEmoji,
            color: current.creativeColor,
            title: current.title,
            businessName: current.businessName,
            height: 170,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(child: Text(current.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
              StatusPill(label: style.label, color: style.color),
            ],
          ),
          const SizedBox(height: 4),
          Text('${current.businessName} • ${current.category} • ${SapMoney.date(current.createdAt)}', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: StatBlock(value: SapMoney.compact(current.verifiedViews), label: 'Verified views')),
                      Expanded(child: StatBlock(value: '${current.acceptedPublishers}', label: 'Publishers')),
                      Expanded(child: StatBlock(value: SapMoney.leones(current.spent), label: 'Spent')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Budget used: ${(current.spendProgress * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: current.spendProgress,
                    backgroundColor: const Color(0xFFE3ECE6),
                    color: SapColors.primary,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${SapMoney.leones(current.budget - current.spent)} of ${SapMoney.leones(current.budget)} left • ${SapMoney.ratePerView(current.ratePerView)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  if (current.trackedLink.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        const Icon(Icons.link, size: 16, color: SapColors.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            current.trackedLink,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                        Text('${current.linkClicks} clicks', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Caption publishers post', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Padding(padding: const EdgeInsets.all(16), child: Text(current.caption, style: const TextStyle(height: 1.45))),
          ),
          const SizedBox(height: 16),
          const Text('Proofs submitted', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (proofs.isEmpty)
            const EmptyState(
              icon: Icons.photo_outlined,
              title: 'No proofs yet',
              message: 'Screenshots from publishers will appear here once missions are posted.',
            )
          else
            ...proofs.map((Mission mission) {
              final ({String label, Color color}) missionStyle = missionStatusStyle(mission.status);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: <Widget>[
                        const Text('📸', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(mission.title, style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(
                                '${mission.proofViews} views • ${SapMoney.dateTime(mission.proofSubmittedAt ?? DateTime.now())}',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(label: missionStyle.label, color: missionStyle.color),
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// Create-campaign form for advertisers.
class CreateCampaignScreen extends ConsumerStatefulWidget {
  /// Creates the create campaign screen.
  const CreateCampaignScreen({super.key});

  @override
  ConsumerState<CreateCampaignScreen> createState() => _CreateCampaignScreenState();
}

class _CreateCampaignScreenState extends ConsumerState<CreateCampaignScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _caption = TextEditingController();
  final TextEditingController _budget = TextEditingController(text: '200');
  final TextEditingController _targetViews = TextEditingController(text: '10000');
  final TextEditingController _customEmoji = TextEditingController(text: '🎉');
  final TextEditingController _trackedLink = TextEditingController();

  String _category = 'Food & Drink';
  int _durationHours = 24;
  int _creativeColor = 0xFF0B7A3E;
  bool _isSubmitting = false;

  static const List<String> _categories = <String>[
    'Food & Drink',
    'Retail',
    'Fashion & Beauty',
    'Health & Fitness',
    'Telecom & Money',
    'Transport',
    'Education',
    'Entertainment',
    'Other',
  ];

  static const Map<String, int> _colorChoices = <String, int>{
    'Green': 0xFF0B7A3E,
    'Orange': 0xFFE65100,
    'Blue': 0xFF1565C0,
    'Purple': 0xFF6A1B9A,
    'Teal': 0xFF00838F,
    'Red': 0xFFC62828,
  };

  static const List<String> _emojiChoices = <String>['🎉', '🍚', '📱', '👗', '💪', '🚕', '💄', '📚', '🎶', '🏠'];

  @override
  void dispose() {
    _businessName.dispose();
    _title.dispose();
    _caption.dispose();
    _budget.dispose();
    _targetViews.dispose();
    _customEmoji.dispose();
    _trackedLink.dispose();
    super.dispose();
  }

  double? get _budgetValue => double.tryParse(_budget.text.trim());
  int? get _viewsValue => int.tryParse(_targetViews.text.trim());

  double? get _ratePerView {
    final double? budget = _budgetValue;
    final int? views = _viewsValue;
    if (budget == null || views == null || views <= 0) {
      return null;
    }
    return budget / views;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final double? budget = _budgetValue;
    final int? targetViews = _viewsValue;
    if (budget == null || targetViews == null) {
      showSapError(context, const FormatException('Enter a valid budget and target views.'));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final AppState state = ref.read(appControllerProvider);
      final Campaign campaign = await ref.read(appControllerProvider.notifier).createCampaign(
            businessName: _businessName.text.trim().isEmpty ? (state.user?.businessName ?? '') : _businessName.text,
            title: _title.text,
            caption: _caption.text,
            category: _category,
            creativeEmoji: _customEmoji.text.trim().isEmpty ? '📣' : _customEmoji.text.trim(),
            creativeColor: _creativeColor,
            budget: budget,
            targetViews: targetViews,
            durationHours: _durationHours,
            trackedLink: _trackedLink.text,
          );
      if (!mounted) {
        return;
      }
      showSapSnack(context, 'Campaign live: "${campaign.title}"');
      context.go('/activity');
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
    final double balance = state.user?.balance ?? 0;
    if (_businessName.text.isEmpty && (state.user?.businessName ?? '').isNotEmpty) {
      _businessName.text = state.user!.businessName;
    }
    final double? rate = _ratePerView;
    return Scaffold(
      appBar: AppBar(title: const Text('Create campaign')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text('Advertise through WhatsApp Statuses', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            'Your wallet balance: ${SapMoney.leones(balance)}. The budget is held and paid out per verified view.',
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _businessName,
                  decoration: const InputDecoration(labelText: 'Business name', prefixIcon: Icon(Icons.storefront_outlined)),
                  validator: (String? value) => (value == null || value.trim().isEmpty) ? 'Business name is required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Campaign title',
                    hintText: 'e.g. Jollof Fridays — Aberdeen',
                    prefixIcon: Icon(Icons.campaign_outlined),
                  ),
                  validator: (String? value) => (value == null || value.trim().length < 4) ? 'Give the campaign a title' : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _caption,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Caption publishers will post',
                    prefixIcon: Icon(Icons.chat_bubble_outline),
                  ),
                  validator: (String? value) => (value == null || value.trim().length < 10) ? 'Caption needs at least 10 characters' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _trackedLink,
                  decoration: const InputDecoration(
                    labelText: 'Tracked link (optional)',
                    hintText: 'e.g. wa.me/23276123456 or your website',
                    prefixIcon: Icon(Icons.link),
                    helperText: 'Publishers can open it from the mission; clicks are counted in the app.',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
                  items: _categories.map((String c) => DropdownMenuItem<String>(value: c, child: Text(c))).toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() => _category = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                const Text('Creative style', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _emojiChoices
                      .map(
                        (String emoji) => ChoiceChip(
                          label: Text(emoji),
                          selected: _customEmoji.text.trim() == emoji,
                          onSelected: (_) => setState(() => _customEmoji.text = emoji),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _colorChoices.entries
                      .map(
                        (MapEntry<String, int> entry) => ChoiceChip(
                          label: Text(entry.key),
                          selected: _creativeColor == entry.value,
                          onSelected: (_) => setState(() => _creativeColor = entry.value),
                          avatar: CircleAvatar(radius: 8, backgroundColor: Color(entry.value)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                CreativeArtwork(
                  emoji: _customEmoji.text.trim().isEmpty ? '📣' : _customEmoji.text.trim(),
                  color: _creativeColor,
                  title: _title.text.trim().isEmpty ? 'Your advert headline' : _title.text.trim(),
                  businessName: _businessName.text.trim().isEmpty ? 'Your Business' : _businessName.text.trim(),
                  height: 130,
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _budget,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Budget (Le)', prefixIcon: Icon(Icons.payments_outlined)),
                        inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        validator: (String? value) {
                          final double? parsed = double.tryParse(value ?? '');
                          return (parsed == null || parsed <= 0) ? 'Enter a budget above Le 0' : null;
                        },
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _targetViews,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Target views', prefixIcon: Icon(Icons.visibility_outlined)),
                        inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                        validator: (String? value) {
                          final int? parsed = int.tryParse(value ?? '');
                          return (parsed == null || parsed <= 0) ? 'Enter target views above 0' : null;
                        },
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _durationHours,
                  decoration: const InputDecoration(labelText: 'Status duration', prefixIcon: Icon(Icons.schedule)),
                  items: const <int>[12, 24, 48]
                      .map((int hours) => DropdownMenuItem<int>(value: hours, child: Text('$hours hours')))
                      .toList(),
                  onChanged: (int? value) {
                    if (value != null) {
                      setState(() => _durationHours = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (rate != null)
                  Card(
                    color: const Color(0xFFF1F8E9),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Publishers earn ${SapMoney.ratePerView(rate)} • approx. ${((_viewsValue ?? 0) / 250).ceil()} publishers needed.',
                        style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                      : const Text('Launch campaign'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
