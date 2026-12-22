import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'in_memory_store.dart';

/// In-memory implementation of [SapMoniRepository] backed by [InMemoryStore].
class InMemorySapMoniRepository implements SapMoniRepository {
  /// Creates the repository over [store].
  InMemorySapMoniRepository(this.store);

  /// Backing store.
  final InMemoryStore store;

  @override
  UserProfile? get currentUser => store.user;

  @override
  Future<void> saveUser(UserProfile user) async {
    store.user = user;
    store.ensureCatalogue();
  }

  @override
  Future<void> clearSession() async {
    store.reset();
  }

  @override
  Future<void> seedDemoPublisher() async {
    store.seedDemoPublisher();
  }

  @override
  Future<void> seedDemoAdvertiser() async {
    store.seedDemoAdvertiser();
  }

  @override
  Future<List<Campaign>> campaigns() async => List<Campaign>.unmodifiable(store.campaignList);

  @override
  Future<List<Campaign>> myCampaigns() async {
    final String? uid = store.user?.id;
    return store.campaignList.where((Campaign c) => c.advertiserId == uid).toList();
  }

  @override
  Future<Campaign?> campaignById(String id) async {
    for (final Campaign c in store.campaignList) {
      if (c.id == id) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<void> addCampaign(Campaign campaign) async {
    store.campaignList.insert(0, campaign);
  }

  @override
  Future<void> updateCampaign(Campaign campaign) async {
    final int index = store.campaignList.indexWhere((Campaign c) => c.id == campaign.id);
    if (index >= 0) {
      store.campaignList[index] = campaign;
    }
  }

  @override
  Future<List<Mission>> missions() async => List<Mission>.unmodifiable(store.missionList);

  @override
  Future<Mission?> missionById(String id) async {
    for (final Mission m in store.missionList) {
      if (m.id == id) {
        return m;
      }
    }
    return null;
  }

  @override
  Future<void> updateMission(Mission mission) async {
    final int index = store.missionList.indexWhere((Mission m) => m.id == mission.id);
    if (index >= 0) {
      store.missionList[index] = mission;
    }
  }

  @override
  Future<List<WalletTransaction>> transactions() async {
    final List<WalletTransaction> sorted = List<WalletTransaction>.of(store.transactionList)
      ..sort((WalletTransaction a, WalletTransaction b) => b.date.compareTo(a.date));
    return List<WalletTransaction>.unmodifiable(sorted);
  }

  @override
  Future<void> addTransaction(WalletTransaction transaction) async {
    store.transactionList.add(transaction);
  }

  @override
  Future<void> adjustBalance(double delta) async {
    final UserProfile? user = store.user;
    if (user != null) {
      store.user = user.copyWith(balance: user.balance + delta);
    }
  }

  @override
  Future<List<AppNotification>> notifications() async {
    final List<AppNotification> sorted = List<AppNotification>.of(store.notificationList)
      ..sort((AppNotification a, AppNotification b) => b.date.compareTo(a.date));
    return List<AppNotification>.unmodifiable(sorted);
  }

  @override
  Future<void> addNotification(AppNotification notification) async {
    store.notificationList.insert(0, notification);
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (int i = 0; i < store.notificationList.length; i++) {
      store.notificationList[i] = store.notificationList[i].copyWith(isRead: true);
    }
  }

  @override
  Future<List<ReferralInvite>> referrals() async => List<ReferralInvite>.unmodifiable(store.referralList);

  @override
  Future<List<PaidTask>> tasks() async => List<PaidTask>.unmodifiable(store.taskList);

  @override
  Future<void> updateTask(PaidTask task) async {
    final int index = store.taskList.indexWhere((PaidTask t) => t.id == task.id);
    if (index >= 0) {
      store.taskList[index] = task;
    }
  }

  @override
  Future<List<String>> proofHashes() async => List<String>.unmodifiable(store.proofHashList);

  @override
  Future<void> addProofHash(String hash) async {
    if (hash.isNotEmpty && !store.proofHashList.contains(hash)) {
      store.proofHashList.add(hash);
    }
  }

  /// Number of unread notifications in the store.
  int get unreadCount => store.notificationList.where((AppNotification n) => !n.isRead).length;
}
