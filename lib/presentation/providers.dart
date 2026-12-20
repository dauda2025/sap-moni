import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/in_memory_store.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import '../domain/usecases.dart';

/// Immutable snapshot of everything the UI needs.
class AppState {
  /// Creates an app state snapshot.
  const AppState({
    this.user,
    this.campaigns = const <Campaign>[],
    this.missions = const <Mission>[],
    this.transactions = const <WalletTransaction>[],
    this.notifications = const <AppNotification>[],
    this.referrals = const <ReferralInvite>[],
    this.tasks = const <PaidTask>[],
  });

  /// Signed-in user, if any.
  final UserProfile? user;

  /// All campaigns.
  final List<Campaign> campaigns;

  /// All missions.
  final List<Mission> missions;

  /// Wallet history.
  final List<WalletTransaction> transactions;

  /// Notifications.
  final List<AppNotification> notifications;

  /// Referrals.
  final List<ReferralInvite> referrals;

  /// Paid tasks.
  final List<PaidTask> tasks;

  /// Whether a user is signed in.
  bool get isSignedIn => user != null;

  /// Unread notification count.
  int get unreadCount => notifications.where((AppNotification n) => !n.isRead).length;

  /// Campaigns owned by the signed-in advertiser.
  List<Campaign> get myCampaigns =>
      campaigns.where((Campaign c) => c.advertiserId == user?.id).toList();

  /// Missions still open for the publisher.
  List<Mission> get availableMissions =>
      missions.where((Mission m) => m.status == MissionStatus.available).toList();

  /// Missions in progress (accepted/posted/submitted).
  List<Mission> get activeMissions => missions
      .where(
        (Mission m) =>
            m.status == MissionStatus.accepted ||
            m.status == MissionStatus.posted ||
            m.status == MissionStatus.proofSubmitted,
      )
      .toList();

  /// Missions already credited.
  List<Mission> get completedMissions =>
      missions.where((Mission m) => m.status == MissionStatus.approved || m.status == MissionStatus.rejected).toList();

  /// Total referral commission earned.
  double get referralEarnings =>
      referrals.fold<double>(0, (double sum, ReferralInvite r) => sum + r.earned);

  /// Total verified views across this user's missions.
  int get totalVerifiedViews =>
      missions.fold<int>(0, (int sum, Mission m) => sum + (m.proofViews ?? 0));
}

/// Bumped whenever auth state changes so GoRouter can re-evaluate redirects.
final ValueNotifier<int> authRevisionNotifier = ValueNotifier<int>(0);

/// The single in-memory store for the MVP.
final Provider<InMemoryStore> storeProvider = Provider<InMemoryStore>((Ref ref) => InMemoryStore());

/// Repository binding.
final Provider<SapMoniRepository> repositoryProvider = Provider<SapMoniRepository>(
  (Ref ref) => ref.watch(storeProvider).repository,
);

/// Use-case bundle.
final Provider<SapMoniUseCases> useCasesProvider = Provider<SapMoniUseCases>(
  (Ref ref) => SapMoniUseCases(ref.watch(repositoryProvider)),
);

/// Root application controller.
final NotifierProvider<AppController, AppState> appControllerProvider =
    NotifierProvider<AppController, AppState>(AppController.new);

/// Holds UI state and delegates business rules to use cases.
class AppController extends Notifier<AppState> {
  @override
  AppState build() => const AppState();

  SapMoniRepository get _repo => ref.read(repositoryProvider);
  SapMoniUseCases get _usecases => ref.read(useCasesProvider);

  Future<void> _refresh() async {
    state = AppState(
      user: _repo.currentUser,
      campaigns: await _repo.campaigns(),
      missions: await _repo.missions(),
      transactions: await _repo.transactions(),
      notifications: await _repo.notifications(),
      referrals: await _repo.referrals(),
      tasks: await _repo.tasks(),
    );
  }

  /// Signs up a new user.
  Future<UserProfile> signUp({
    required String name,
    required String phone,
    required UserRole role,
    required String city,
    required PaymentProvider paymentProvider,
    required String paymentNumber,
    int audienceViews = 0,
    int contacts = 0,
    String businessName = '',
    String whatsappNumber = '',
  }) async {
    final UserProfile user = await _usecases.signUp(
      name: name,
      phone: phone,
      role: role,
      city: city,
      paymentProvider: paymentProvider,
      paymentNumber: paymentNumber,
      audienceViews: audienceViews,
      contacts: contacts,
      businessName: businessName,
      whatsappNumber: whatsappNumber,
    );
    await _refresh();
    authRevisionNotifier.value++;
    return user;
  }

  /// Signs in with the seeded demo publisher account.
  Future<void> loginDemoPublisher() async {
    await _repo.seedDemoPublisher();
    await _refresh();
    authRevisionNotifier.value++;
  }

  /// Signs in with the seeded demo advertiser account.
  Future<void> loginDemoAdvertiser() async {
    await _repo.seedDemoAdvertiser();
    await _refresh();
    authRevisionNotifier.value++;
  }

  /// Signs out and wipes demo data.
  Future<void> logout() async {
    await _repo.clearSession();
    state = const AppState();
    authRevisionNotifier.value++;
  }

  /// Accepts a mission.
  Future<void> acceptMission(String missionId) async {
    await _usecases.acceptMission(missionId);
    await _refresh();
  }

  /// Marks a mission as posted to WhatsApp Status.
  Future<void> markPosted(String missionId) async {
    await _usecases.markPosted(missionId);
    await _refresh();
  }

  /// Submits proof and returns verified earnings.
  Future<double> submitProof({
    required String missionId,
    required int views,
    String? proofImagePath,
  }) async {
    final double earnings = await _usecases.submitProof(
      missionId: missionId,
      views: views,
      proofImagePath: proofImagePath,
    );
    await _refresh();
    return earnings;
  }

  /// Withdraws to mobile money.
  Future<void> withdraw({
    required double amount,
    required PaymentProvider provider,
    required String phoneNumber,
  }) async {
    await _usecases.withdraw(amount: amount, provider: provider, phoneNumber: phoneNumber);
    await _refresh();
  }

  /// Creates a campaign.
  Future<Campaign> createCampaign({
    required String businessName,
    required String title,
    required String caption,
    required String category,
    required String creativeEmoji,
    required int creativeColor,
    required double budget,
    required int targetViews,
    required int durationHours,
  }) async {
    final Campaign campaign = await _usecases.createCampaign(
      businessName: businessName,
      title: title,
      caption: caption,
      category: category,
      creativeEmoji: creativeEmoji,
      creativeColor: creativeColor,
      budget: budget,
      targetViews: targetViews,
      durationHours: durationHours,
    );
    await _refresh();
    return campaign;
  }

  /// Claims a paid task.
  Future<void> claimTask(String taskId) async {
    await _usecases.claimTask(taskId);
    await _refresh();
  }

  /// Marks all notifications read.
  Future<void> markAllRead() async {
    await _repo.markAllNotificationsRead();
    await _refresh();
  }

  /// Updates publisher audience stats.
  Future<void> updateAudience({int? audienceViews, int? contacts}) async {
    await _usecases.updateAudience(audienceViews: audienceViews, contacts: contacts);
    await _refresh();
  }
}
