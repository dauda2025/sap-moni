import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

/// Fixed UUIDs for the seeded catalogue (must match supabase/seed.sql).
const String kDemoAdvertiserProfileId = '11111111-1111-1111-1111-111111111111';
const String kCampaignJollofId = '22222222-2222-2222-2222-222222222201';
const String kCampaignTecnoId = '22222222-2222-2222-2222-222222222202';
const String kCampaignGymId = '22222222-2222-2222-2222-222222222203';
const String kCampaignMamaPutId = '22222222-2222-2222-2222-222222222204';
const String kCampaignAirportId = '22222222-2222-2222-2222-222222222205';
const String kMissionJollofId = '33333333-3333-3333-3333-333333333301';
const String kMissionTecnoId = '33333333-3333-3333-3333-333333333302';
const String kMissionGymId = '33333333-3333-3333-3333-333333333303';
const String kMissionMamaPutId = '33333333-3333-3333-3333-333333333304';
const String kMissionAirportId = '33333333-3333-3333-3333-333333333305';
const String kMissionDoneId = '33333333-3333-3333-3333-333333333306';

final RegExp _uuidPattern =
    RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

bool _isUuid(String value) => _uuidPattern.hasMatch(value);
double _toDouble(Object? value) => value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
int _toInt(Object? value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;
int _signedColor(int argb) => argb > 0x7fffffff ? argb - 0x100000000 : argb;
int _unsignedColor(Object? value) => _toInt(value) & 0xffffffff;
DateTime _toDate(Object? value) => DateTime.tryParse('$value')?.toLocal() ?? DateTime.now();

UserRole _roleOf(Object? value) => value == UserRole.advertiser.name ? UserRole.advertiser : UserRole.publisher;
PaymentProvider _paymentOf(Object? value) =>
    PaymentProvider.values.firstWhere((PaymentProvider p) => p.name == value, orElse: () => PaymentProvider.orangeMoney);
MissionStatus _missionStatusOf(Object? value) =>
    MissionStatus.values.firstWhere((MissionStatus s) => s.name == value, orElse: () => MissionStatus.available);
CampaignStatus _campaignStatusOf(Object? value) =>
    CampaignStatus.values.firstWhere((CampaignStatus s) => s.name == value, orElse: () => CampaignStatus.running);
TransactionType _transactionTypeOf(Object? value) => TransactionType.values.firstWhere(
      (TransactionType t) => t.name == value,
      orElse: () => TransactionType.missionEarning,
    );
String _titleCase(String value) => value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

/// [SapMoniRepository] backed by Supabase (Postgres + anonymous auth + RLS).
///
/// Session model for the MVP: `signInAnonymously()` gives every install an
/// auth user; the Sap Moni profile row is keyed by that user's id
/// (`profiles.auth_id`). Enable **Anonymous** under Dashboard →
/// Authentication → Providers, and run `supabase/schema.sql` first.
class SupabaseSapMoniRepository implements SapMoniRepository {
  /// Creates the repository over [entry] client.
  SupabaseSapMoniRepository(this._client);

  final SupabaseClient _client;
  UserProfile? _cachedUser;
  bool _cacheLoaded = false;

  @override
  UserProfile? get currentUser => _cachedUser;

  SupabaseQueryBuilder _table(String name) => _client.from(name);

  Future<String> _authUid() async {
    final User? user = _client.auth.currentUser;
    if (user != null) {
      return user.id;
    }
    final AuthResponse response = await _client.auth.signInAnonymously();
    return response.user!.id;
  }

  Future<UserProfile?> _fetchOwnProfile() async {
    final User? user = _client.auth.currentUser;
    if (user == null) {
      _cachedUser = null;
      _cacheLoaded = true;
      return null;
    }
    final Map<String, dynamic>? row =
        await _table('profiles').select().eq('auth_id', user.id).maybeSingle();
    _cachedUser = row == null ? null : _profileFromRow(row);
    _cacheLoaded = true;
    return _cachedUser;
  }

  Future<UserProfile?> _ensureUser() async {
    if (!_cacheLoaded) {
      return _fetchOwnProfile();
    }
    return _cachedUser;
  }

  Future<String> _ownProfileId() async {
    final UserProfile? user = await _ensureUser();
    if (user != null) {
      return user.id;
    }
    final String uid = await _authUid();
    final Map<String, dynamic>? row =
        await _table('profiles').select().eq('auth_id', uid).maybeSingle();
    if (row == null) {
      return uid;
    }
    _cachedUser = _profileFromRow(row);
    _cacheLoaded = true;
    return row['id'] as String;
  }

  // ---------------------------------------------------------- row mapping
  UserProfile _profileFromRow(Map<String, dynamic> row) {
    return UserProfile(
      id: row['id'] as String,
      name: row['name'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      role: _roleOf(row['role']),
      city: row['city'] as String? ?? 'Freetown',
      whatsappNumber: row['whatsapp_number'] as String? ?? '',
      audienceViews: _toInt(row['audience_views']),
      contacts: _toInt(row['contacts']),
      businessName: row['business_name'] as String? ?? '',
      paymentProvider: _paymentOf(row['payment_provider']),
      paymentNumber: row['payment_number'] as String? ?? '',
      referralCode: row['referral_code'] as String? ?? '',
      balance: _toDouble(row['balance_leones']),
    );
  }

  Map<String, dynamic> _profileToRow(UserProfile user, String authId) {
    return <String, dynamic>{
      'auth_id': authId,
      'name': user.name,
      'phone': user.phone,
      'role': user.role.name,
      'city': user.city,
      'whatsapp_number': user.whatsappNumber.isEmpty ? user.phone : user.whatsappNumber,
      'audience_views': user.audienceViews,
      'contacts': user.contacts,
      'business_name': user.businessName.isEmpty ? null : user.businessName,
      'payment_provider': user.paymentProvider.name,
      'payment_number': user.paymentNumber.isEmpty ? user.phone : user.paymentNumber,
      'referral_code': user.referralCode,
      'balance_leones': user.balance,
    };
  }

  Campaign _campaignFromRow(Map<String, dynamic> row) {
    return Campaign(
      id: row['id'] as String,
      advertiserId: row['advertiser_id'] as String? ?? '',
      businessName: row['business_name'] as String? ?? '',
      title: row['title'] as String? ?? '',
      caption: row['caption'] as String? ?? '',
      category: row['category'] as String? ?? '',
      creativeEmoji: row['creative_emoji'] as String? ?? '📣',
      creativeColor: _unsignedColor(row['creative_color']),
      budget: _toDouble(row['budget_leones']),
      spent: _toDouble(row['spent_leones']),
      ratePerView: _toDouble(row['rate_per_view']),
      durationHours: _toInt(row['duration_hours']),
      targetPublishers: _toInt(row['target_publishers']),
      acceptedPublishers: _toInt(row['accepted_publishers']),
      verifiedViews: _toInt(row['verified_views']),
      status: _campaignStatusOf(row['status']),
      createdAt: _toDate(row['created_at']),
      trackedLink: row['tracked_link'] as String? ?? '',
      linkClicks: _toInt(row['link_clicks']),
    );
  }

  Map<String, dynamic> _campaignToRow(Campaign campaign) {
    return <String, dynamic>{
      'advertiser_id': campaign.advertiserId,
      'business_name': campaign.businessName,
      'title': campaign.title,
      'caption': campaign.caption,
      'category': campaign.category,
      'creative_emoji': campaign.creativeEmoji,
      'creative_color': _signedColor(campaign.creativeColor),
      'budget_leones': campaign.budget,
      'spent_leones': campaign.spent,
      'rate_per_view': campaign.ratePerView,
      'duration_hours': campaign.durationHours,
      'target_publishers': campaign.targetPublishers,
      'accepted_publishers': campaign.acceptedPublishers,
      'verified_views': campaign.verifiedViews,
      'status': campaign.status.name,
      'created_at': campaign.createdAt.toIso8601String(),
      'tracked_link': campaign.trackedLink,
      'link_clicks': campaign.linkClicks,
    };
  }

  Mission _missionFromRow(Map<String, dynamic> row) {
    return Mission(
      id: row['id'] as String,
      campaignId: row['campaign_id'] as String? ?? '',
      title: row['title'] as String? ?? '',
      businessName: row['business_name'] as String? ?? '',
      caption: row['caption'] as String? ?? '',
      category: row['category'] as String? ?? '',
      creativeEmoji: row['creative_emoji'] as String? ?? '📣',
      creativeColor: _unsignedColor(row['creative_color']),
      ratePerView: _toDouble(row['rate_per_view']),
      durationHours: _toInt(row['duration_hours']),
      status: _missionStatusOf(row['status']),
      missionCode: row['mission_code'] as String? ?? '',
      publisherId: row['publisher_id'] as String?,
      proofFlags: (row['proof_flags'] as List<dynamic>?)?.map((dynamic flag) => '$flag').toList() ??
          const <String>[],
      riskScore: _toInt(row['risk_score']),
      postedAt: row['posted_at'] == null ? null : _toDate(row['posted_at']),
      proofViews: row['proof_views'] == null ? null : _toInt(row['proof_views']),
      proofSubmittedAt: row['proof_submitted_at'] == null ? null : _toDate(row['proof_submitted_at']),
      proofImagePath: row['proof_image_url'] as String?,
      earnedAmount: row['earned_leones'] == null ? null : _toDouble(row['earned_leones']),
      rejectionReason: row['rejection_reason'] as String?,
    );
  }

  Map<String, dynamic> _missionToRow(Mission mission, {String? publisherId}) {
    return <String, dynamic>{
      'campaign_id': mission.campaignId,
      'publisher_id': publisherId,
      'title': mission.title,
      'business_name': mission.businessName,
      'caption': mission.caption,
      'category': mission.category,
      'creative_emoji': mission.creativeEmoji,
      'creative_color': _signedColor(mission.creativeColor),
      'rate_per_view': mission.ratePerView,
      'duration_hours': mission.durationHours,
      'status': mission.status.name,
      'mission_code': mission.effectiveCode,
      'proof_flags': mission.proofFlags,
      'risk_score': mission.riskScore,
      'posted_at': mission.postedAt?.toIso8601String(),
      'proof_views': mission.proofViews,
      'proof_submitted_at': mission.proofSubmittedAt?.toIso8601String(),
      'proof_image_url': mission.proofImagePath,
      'earned_leones': mission.earnedAmount,
      'rejection_reason': mission.rejectionReason,
    };
  }

  WalletTransaction _transactionFromRow(Map<String, dynamic> row) {
    return WalletTransaction(
      id: row['id'] as String,
      type: _transactionTypeOf(row['type']),
      title: row['title'] as String? ?? '',
      subtitle: row['subtitle'] as String? ?? '',
      amount: _toDouble(row['amount_leones']),
      date: _toDate(row['created_at']),
      isPending: row['is_pending'] as bool? ?? false,
    );
  }

  AppNotification _notificationFromRow(Map<String, dynamic> row) {
    return AppNotification(
      id: row['id'] as String,
      title: row['title'] as String? ?? '',
      body: row['body'] as String? ?? '',
      date: _toDate(row['created_at']),
      isRead: row['is_read'] as bool? ?? false,
    );
  }

  ReferralInvite _referralFromRow(Map<String, dynamic> row) {
    return ReferralInvite(
      id: row['id'] as String,
      name: row['invitee_name'] as String? ?? 'Invited friend',
      phone: row['invitee_phone'] as String? ?? '',
      statusLabel: _titleCase(row['status'] as String? ?? 'invited'),
      earned: _toDouble(row['earned_leones']),
      joinedAt: _toDate(row['created_at']),
    );
  }

  // -------------------------------------------------------------- catalogue
  Future<void> _ensureCatalogue() async {
    final List<dynamic> existing = await _table('campaigns').select('id').limit(1);
    if (existing.isNotEmpty) {
      return;
    }
    await _table('profiles').upsert(
      <String, dynamic>{
        'id': kDemoAdvertiserProfileId,
        'auth_id': null,
        'name': 'Aminata Diallo',
        'phone': '+23299555111',
        'role': 'advertiser',
        'city': 'Freetown',
        'business_name': 'Krio Bites Restaurant',
        'payment_provider': 'afriMoney',
        'payment_number': '+23299555111',
        'referral_code': 'AMI9102',
        'balance_leones': 0,
      },
      onConflict: 'id',
      ignoreDuplicates: true,
    );
    final DateTime now = DateTime.now();
    final List<Campaign> seeds = <Campaign>[
      Campaign(
        id: kCampaignJollofId,
        advertiserId: kDemoAdvertiserProfileId,
        businessName: 'Krio Bites Restaurant',
        title: 'Jollof Fridays — Aberdeen',
        caption: 'Jollof Fridays at Krio Bites! 🔥 Big plate Le 60, small Le 40. Aberdeen, Freetown. Come hungry!',
        category: 'Food & Drink',
        creativeEmoji: '🍚',
        creativeColor: 0xFFE65100,
        budget: 300,
        spent: 96.4,
        ratePerView: 0.02,
        durationHours: 24,
        targetPublishers: 120,
        acceptedPublishers: 84,
        verifiedViews: 4820,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      Campaign(
        id: kCampaignTecnoId,
        advertiserId: kDemoAdvertiserProfileId,
        businessName: 'Rokel Mobile Phones',
        title: 'Tecno Camon 40 — Bo Road',
        caption: 'New Tecno Camon 40 in stock! 256GB, best camera for photos. Pass by Rokel Mobiles, Bo Road, Kenema.',
        category: 'Retail',
        creativeEmoji: '📱',
        creativeColor: 0xFF1565C0,
        budget: 450,
        spent: 210,
        ratePerView: 0.03,
        durationHours: 24,
        targetPublishers: 150,
        acceptedPublishers: 102,
        verifiedViews: 7000,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      Campaign(
        id: kCampaignGymId,
        advertiserId: kDemoAdvertiserProfileId,
        businessName: 'Sierra Gym & Fitness',
        title: 'First month Le 100 — Aberdeen',
        caption: 'Train hard for less! First month only Le 100 at Sierra Gym, Aberdeen. Student discount available. 💪',
        category: 'Health & Fitness',
        creativeEmoji: '💪',
        creativeColor: 0xFF2E7D32,
        budget: 200,
        spent: 41.6,
        ratePerView: 0.016,
        durationHours: 24,
        targetPublishers: 80,
        acceptedPublishers: 40,
        verifiedViews: 2600,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      Campaign(
        id: kCampaignMamaPutId,
        advertiserId: kDemoAdvertiserProfileId,
        businessName: 'Mama Put Cookshop',
        title: 'Best groundnut stew in town',
        caption: 'Mama Put Cookshop, Tankoro Road, Makeni — fresh groundnut stew & rice daily from Le 35. Order ahead!',
        category: 'Food & Drink',
        creativeEmoji: '🍲',
        creativeColor: 0xFF6A1B9A,
        budget: 150,
        spent: 22.5,
        ratePerView: 0.015,
        durationHours: 24,
        targetPublishers: 60,
        acceptedPublishers: 31,
        verifiedViews: 1500,
        createdAt: now.subtract(const Duration(hours: 10)),
      ),
      Campaign(
        id: kCampaignAirportId,
        advertiserId: kDemoAdvertiserProfileId,
        businessName: 'City Ride Taxi',
        title: 'Airport ride Le 250 flat',
        caption: 'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕',
        category: 'Transport',
        creativeEmoji: '🚕',
        creativeColor: 0xFF00838F,
        budget: 240,
        ratePerView: 0.024,
        durationHours: 24,
        targetPublishers: 100,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
    await _table('campaigns').upsert(
      seeds.map((Campaign c) => <String, dynamic>{'id': c.id, ..._campaignToRow(c)}).toList(),
      onConflict: 'id',
      ignoreDuplicates: true,
    );
    final List<Mission> missionSeeds = <Mission>[
      _seedMission(kMissionJollofId, kCampaignJollofId, 'Jollof Fridays — Aberdeen', 'Krio Bites Restaurant',
          'Jollof Fridays at Krio Bites! 🔥 Big plate Le 60, small Le 40. Aberdeen, Freetown. Come hungry!',
          'Food & Drink', '🍚', 0xFFE65100, 0.02, MissionStatus.available),
      _seedMission(kMissionTecnoId, kCampaignTecnoId, 'Tecno Camon 40 — Bo Road', 'Rokel Mobile Phones',
          'New Tecno Camon 40 in stock! 256GB, best camera for photos. Pass by Rokel Mobiles, Bo Road, Kenema.',
          'Retail', '📱', 0xFF1565C0, 0.03, MissionStatus.available),
      _seedMission(
        kMissionGymId,
        kCampaignGymId,
        'First month Le 100 — Aberdeen',
        'Sierra Gym & Fitness',
        'Train hard for less! First month only Le 100 at Sierra Gym, Aberdeen. Student discount available. 💪',
        'Health & Fitness',
        '💪',
        0xFF2E7D32,
        0.016,
        MissionStatus.posted,
        postedAt: now.subtract(const Duration(hours: 5)),
      ),
      _seedMission(kMissionMamaPutId, kCampaignMamaPutId, 'Best groundnut stew in town', 'Mama Put Cookshop',
          'Mama Put Cookshop, Tankoro Road, Makeni — fresh groundnut stew & rice daily from Le 35. Order ahead!',
          'Food & Drink', '🍲', 0xFF6A1B9A, 0.015, MissionStatus.available),
      _seedMission(kMissionAirportId, kCampaignAirportId, 'Airport ride Le 250 flat', 'City Ride Taxi',
          'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕',
          'Transport', '🚕', 0xFF00838F, 0.024, MissionStatus.available),
      _seedMission(kMissionDoneId, kCampaignJollofId, 'Weekend suya night', 'Krio Bites Restaurant',
          'Suya Saturday at Krio Bites from 6pm!', 'Food & Drink', '🍢', 0xFFE65100, 0.02, MissionStatus.approved,
          postedAt: now.subtract(const Duration(days: 2, hours: 3)),
          proofViews: 420,
          proofSubmittedAt: now.subtract(const Duration(days: 1, hours: 3)),
          earnedAmount: 8.4),
    ];
    await _table('missions').upsert(
      missionSeeds
          .map((Mission m) => <String, dynamic>{'id': m.id, ..._missionToRow(m)})
          .toList(),
      onConflict: 'id',
      ignoreDuplicates: true,
    );
  }

  Mission _seedMission(
    String id,
    String campaignId,
    String title,
    String businessName,
    String caption,
    String category,
    String emoji,
    int color,
    double rate,
    MissionStatus status, {
    DateTime? postedAt,
    int? proofViews,
    DateTime? proofSubmittedAt,
    double? earnedAmount,
  }) {
    return Mission(
      id: id,
      campaignId: campaignId,
      title: title,
      businessName: businessName,
      caption: caption,
      category: category,
      creativeEmoji: emoji,
      creativeColor: color,
      ratePerView: rate,
      durationHours: 24,
      status: status,
      postedAt: postedAt,
      proofViews: proofViews,
      proofSubmittedAt: proofSubmittedAt,
      earnedAmount: earnedAmount,
    );
  }

  // ---------------------------------------------------------------- session
  @override
  Future<void> saveUser(UserProfile user) async {
    final String uid = await _authUid();
    final Map<String, dynamic> row = _profileToRow(user, uid);
    // claim_profile() resumes the existing account for this phone number
    // instead of failing on the unique phone constraint.
    final dynamic saved = await _client.rpc('claim_profile', params: <String, dynamic>{'profile': row});
    _cachedUser = _profileFromRow((saved as Map<dynamic, dynamic>).cast<String, dynamic>());
    _cacheLoaded = true;
  }

  @override
  Future<void> clearSession() async {
    _cachedUser = null;
    _cacheLoaded = false;
    await _client.auth.signOut();
  }

  @override
  Future<void> seedDemoPublisher() async {
    await _ensureCatalogue();
    await saveUser(
      const UserProfile(
        id: 'demo-publisher',
        name: 'Fatima Kamara',
        phone: '+23276123456',
        role: UserRole.publisher,
        city: 'Freetown',
        whatsappNumber: '+23276123456',
        audienceViews: 850,
        contacts: 1240,
        paymentProvider: PaymentProvider.orangeMoney,
        paymentNumber: '+23276123456',
        referralCode: 'FAT4821',
        balance: 48.6,
      ),
    );
    final String profileId = _cachedUser!.id;
    final List<dynamic> existingTxns =
        await _table('wallet_transactions').select('id').eq('user_id', profileId).limit(1);
    if (existingTxns.isEmpty) {
      final DateTime now = DateTime.now();
      await _table('wallet_transactions').insert(<Map<String, dynamic>>[
        <String, dynamic>{'user_id': profileId, 'type': 'missionEarning', 'title': 'Krio Bites Restaurant', 'subtitle': '420 verified views • Weekend suya night', 'amount_leones': 8.4, 'created_at': now.subtract(const Duration(days: 1, hours: 2)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'type': 'referralEarning', 'title': 'Referral commission', 'subtitle': 'From 3 active referrals', 'amount_leones': 6.2, 'created_at': now.subtract(const Duration(days: 2)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'type': 'withdrawal', 'title': 'Withdrawal to Orange Money', 'subtitle': '+23276123456 • Completed', 'amount_leones': -50, 'created_at': now.subtract(const Duration(days: 3)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'type': 'taskReward', 'title': 'Share your signup link', 'subtitle': 'Paid task completed', 'amount_leones': 1.5, 'created_at': now.subtract(const Duration(days: 4)).toIso8601String()},
      ]);
      await _table('referrals').insert(<Map<String, dynamic>>[
        <String, dynamic>{'referrer_id': profileId, 'invitee_name': 'Ibrahim Sesay', 'invitee_phone': '+23277111222', 'status': 'active', 'earned_leones': 4.8, 'created_at': now.subtract(const Duration(days: 12)).toIso8601String()},
        <String, dynamic>{'referrer_id': profileId, 'invitee_name': 'Mariatu Bangura', 'invitee_phone': '+23230888999', 'status': 'active', 'earned_leones': 3.1, 'created_at': now.subtract(const Duration(days: 9)).toIso8601String()},
        <String, dynamic>{'referrer_id': profileId, 'invitee_name': 'Joseph Turay', 'invitee_phone': '+23279666555', 'status': 'active', 'earned_leones': 2.4, 'created_at': now.subtract(const Duration(days: 6)).toIso8601String()},
        <String, dynamic>{'referrer_id': profileId, 'invitee_name': 'Hawa Conteh', 'invitee_phone': '+23233000111', 'status': 'joined', 'earned_leones': 0, 'created_at': now.subtract(const Duration(days: 2)).toIso8601String()},
        <String, dynamic>{'referrer_id': profileId, 'invitee_name': 'Mohamed Jalloh', 'invitee_phone': '+23288111234', 'status': 'invited', 'earned_leones': 0, 'created_at': now.subtract(const Duration(hours: 20)).toIso8601String()},
      ]);
      await _table('notifications').insert(<Map<String, dynamic>>[
        <String, dynamic>{'user_id': profileId, 'title': 'New mission near you', 'body': 'City Ride Taxi is offering Le 0.02 per view for a 24h status post.', 'created_at': now.subtract(const Duration(minutes: 25)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'title': 'Earnings credited', 'body': 'Le 8.40 added to your wallet for "Weekend suya night".', 'created_at': now.subtract(const Duration(days: 1, hours: 2)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'title': 'Referral joined', 'body': 'Hawa Conteh joined Sap Moni with your link. You now earn commission on her views.', 'created_at': now.subtract(const Duration(days: 2)).toIso8601String()},
      ]);
    }
  }

  @override
  Future<void> seedDemoAdvertiser() async {
    await _ensureCatalogue();
    await saveUser(
      const UserProfile(
        id: 'demo-advertiser',
        name: 'Aminata Diallo',
        phone: '+23299555111',
        role: UserRole.advertiser,
        city: 'Freetown',
        businessName: 'Krio Bites Restaurant',
        paymentProvider: PaymentProvider.afriMoney,
        paymentNumber: '+23299555111',
        referralCode: 'AMI9102',
        balance: 412.5,
      ),
    );
    final String profileId = _cachedUser!.id;
    await _table('campaigns')
        .update(<String, dynamic>{'advertiser_id': profileId})
        .inFilter('id', <String>[kCampaignJollofId, kCampaignMamaPutId]);
    final List<dynamic> existingTxns =
        await _table('wallet_transactions').select('id').eq('user_id', profileId).limit(1);
    if (existingTxns.isEmpty) {
      final DateTime now = DateTime.now();
      await _table('wallet_transactions').insert(<Map<String, dynamic>>[
        <String, dynamic>{'user_id': profileId, 'type': 'campaignFunding', 'title': 'Campaign funding', 'subtitle': 'Jollof Fridays — Aberdeen', 'amount_leones': -300, 'created_at': now.subtract(const Duration(days: 2)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'type': 'campaignFunding', 'title': 'Campaign funding', 'subtitle': 'Best groundnut stew in town', 'amount_leones': -150, 'created_at': now.subtract(const Duration(hours: 10)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'type': 'welcomeBonus', 'title': 'Advertiser launch credit', 'subtitle': 'Sap Moni account opened', 'amount_leones': 100, 'created_at': now.subtract(const Duration(days: 2, hours: 1)).toIso8601String()},
      ]);
      await _table('notifications').insert(<Map<String, dynamic>>[
        <String, dynamic>{'user_id': profileId, 'title': '84 publishers posted', 'body': '"Jollof Fridays" has reached 4,820 verified views so far. Le 96.40 spent of Le 300 budget.', 'created_at': now.subtract(const Duration(hours: 1)).toIso8601String()},
        <String, dynamic>{'user_id': profileId, 'title': 'Campaign live', 'body': '"Best groundnut stew in town" is being offered to publishers in Makeni.', 'created_at': now.subtract(const Duration(hours: 10)).toIso8601String()},
      ]);
    }
  }

  // --------------------------------------------------------------- campaigns
  @override
  Future<List<Campaign>> campaigns() async {
    await _ensureUser();
    await _ensureCatalogue();
    final List<dynamic> rows =
        await _table('campaigns').select().order('created_at', ascending: false);
    return rows.map((dynamic r) => _campaignFromRow(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<Campaign>> myCampaigns() async {
    final String profileId = await _ownProfileId();
    final List<dynamic> rows =
        await _table('campaigns').select().eq('advertiser_id', profileId).order('created_at', ascending: false);
    return rows.map((dynamic r) => _campaignFromRow(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<Campaign?> campaignById(String id) async {
    if (!_isUuid(id)) {
      return null;
    }
    final Map<String, dynamic>? row = await _table('campaigns').select().eq('id', id).maybeSingle();
    return row == null ? null : _campaignFromRow(row);
  }

  @override
  Future<void> addCampaign(Campaign campaign) async {
    final String profileId = await _ownProfileId();
    final Map<String, dynamic> row = _campaignToRow(campaign);
    row['advertiser_id'] = profileId;
    await _table('campaigns').insert(row);
  }

  @override
  Future<void> updateCampaign(Campaign campaign) async {
    if (!_isUuid(campaign.id)) {
      return;
    }
    await _table('campaigns').update(_campaignToRow(campaign)).eq('id', campaign.id);
  }

  // ---------------------------------------------------------------- missions
  @override
  Future<List<Mission>> missions() async {
    await _ensureUser();
    await _ensureCatalogue();
    final List<dynamic> rows =
        await _table('missions').select().order('created_at', ascending: true);
    return rows.map((dynamic r) => _missionFromRow(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<Mission?> missionById(String id) async {
    if (!_isUuid(id)) {
      return null;
    }
    final Map<String, dynamic>? row = await _table('missions').select().eq('id', id).maybeSingle();
    return row == null ? null : _missionFromRow(row);
  }

  @override
  Future<void> updateMission(Mission mission) async {
    if (!_isUuid(mission.id)) {
      return;
    }
    String? publisherId;
    if (mission.status != MissionStatus.available) {
      publisherId = await _ownProfileId();
    }
    await _table('missions').update(_missionToRow(mission, publisherId: publisherId)).eq('id', mission.id);
  }

  // ------------------------------------------------------------------ wallet
  @override
  Future<List<WalletTransaction>> transactions() async {
    final UserProfile? user = await _ensureUser();
    if (user == null) {
      return const <WalletTransaction>[];
    }
    final List<dynamic> rows = await _table('wallet_transactions')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return rows.map((dynamic r) => _transactionFromRow(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> addTransaction(WalletTransaction transaction) async {
    final String profileId = await _ownProfileId();
    await _table('wallet_transactions').insert(<String, dynamic>{
      'user_id': profileId,
      'type': transaction.type.name,
      'title': transaction.title,
      'subtitle': transaction.subtitle,
      'amount_leones': transaction.amount,
      'is_pending': transaction.isPending,
      'created_at': transaction.date.toIso8601String(),
    });
  }

  @override
  Future<void> adjustBalance(double delta) async {
    final UserProfile? user = await _ensureUser();
    if (user == null) {
      return;
    }
    final double newBalance = user.balance + delta;
    await _table('profiles')
        .update(<String, dynamic>{'balance_leones': newBalance}).eq('id', user.id);
    _cachedUser = user.copyWith(balance: newBalance);
  }

  // ------------------------------------------------------------ notifications
  @override
  Future<List<AppNotification>> notifications() async {
    final UserProfile? user = await _ensureUser();
    if (user == null) {
      return const <AppNotification>[];
    }
    final List<dynamic> rows = await _table('notifications')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return rows.map((dynamic r) => _notificationFromRow(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> addNotification(AppNotification notification) async {
    final String profileId = await _ownProfileId();
    await _table('notifications').insert(<String, dynamic>{
      'user_id': profileId,
      'title': notification.title,
      'body': notification.body,
      'is_read': notification.isRead,
      'created_at': notification.date.toIso8601String(),
    });
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final UserProfile? user = await _ensureUser();
    if (user == null) {
      return;
    }
    await _table('notifications').update(<String, dynamic>{'is_read': true}).eq('user_id', user.id);
  }

  // --------------------------------------------------------------- referrals
  @override
  Future<List<ReferralInvite>> referrals() async {
    final UserProfile? user = await _ensureUser();
    if (user == null) {
      return const <ReferralInvite>[];
    }
    final List<dynamic> rows = await _table('referrals')
        .select()
        .eq('referrer_id', user.id)
        .order('created_at', ascending: false);
    return rows.map((dynamic r) => _referralFromRow(r as Map<String, dynamic>)).toList();
  }

  // ------------------------------------------------------------------- tasks
  @override
  Future<List<PaidTask>> tasks() async {
    final List<dynamic> rows = await _table('paid_tasks')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: true);
    final Set<String> completedIds = <String>{};
    final UserProfile? user = await _ensureUser();
    if (user != null) {
      final List<dynamic> completions =
          await _table('task_completions').select('task_id').eq('user_id', user.id);
      for (final dynamic row in completions) {
        completedIds.add((row as Map<String, dynamic>)['task_id'] as String);
      }
    }
    return rows.map((dynamic r) {
      final Map<String, dynamic> row = r as Map<String, dynamic>;
      return PaidTask(
        id: row['id'] as String,
        title: row['title'] as String? ?? '',
        description: row['description'] as String? ?? '',
        reward: _toDouble(row['reward_leones']),
        isCompleted: completedIds.contains(row['id']),
      );
    }).toList();
  }

  @override
  Future<List<String>> proofHashes() async {
    final List<dynamic> rows = await _table('proof_hashes').select('hash');
    return rows.map((dynamic row) => (row as Map<String, dynamic>)['hash'] as String).toList();
  }

  @override
  Future<void> addProofHash(String hash) async {
    if (hash.isEmpty) {
      return;
    }
    String? publisherId;
    try {
      publisherId = await _ownProfileId();
    } catch (_) {
      publisherId = null;
    }
    await _table('proof_hashes').upsert(
      <String, dynamic>{'hash': hash, 'publisher_id': publisherId},
      onConflict: 'hash',
      ignoreDuplicates: true,
    );
  }

  @override
  Future<void> updateTask(PaidTask task) async {
    if (!_isUuid(task.id)) {
      return;
    }
    final String profileId = await _ownProfileId();
    if (task.isCompleted) {
      await _table('task_completions').upsert(
        <String, dynamic>{'user_id': profileId, 'task_id': task.id},
        onConflict: 'user_id,task_id',
        ignoreDuplicates: true,
      );
    } else {
      await _table('task_completions')
          .delete()
          .eq('user_id', profileId)
          .eq('task_id', task.id);
    }
  }
}
