import '../domain/entities.dart';
import 'in_memory_repositories.dart';

/// In-memory data store + demo seed data for the MVP.
///
/// Everything lives in RAM: restarting the app resets the demo. Swapping in
/// Supabase means replacing `InMemorySapMoniRepository` with a remote one;
/// the store is only used by that implementation.
class InMemoryStore {
  /// Current signed-in user.
  UserProfile? user;

  /// All campaigns.
  final List<Campaign> campaignList = <Campaign>[];

  /// All missions.
  final List<Mission> missionList = <Mission>[];

  /// Wallet history.
  final List<WalletTransaction> transactionList = <WalletTransaction>[];

  /// Notifications.
  final List<AppNotification> notificationList = <AppNotification>[];

  /// Referrals.
  final List<ReferralInvite> referralList = <ReferralInvite>[];

  /// Paid tasks.
  final List<PaidTask> taskList = <PaidTask>[];

  /// Perceptual hashes of submitted proof screenshots (duplicate detection).
  final List<String> proofHashList = <String>[];

  /// Clears everything.
  void reset() {
    user = null;
    campaignList.clear();
    missionList.clear();
    transactionList.clear();
    notificationList.clear();
    referralList.clear();
    taskList.clear();
    proofHashList.clear();
  }

  /// Seeds the default catalogue (campaigns + missions) available to any
  /// publisher, regardless of demo account.
  void seedCatalogue() {
    final DateTime now = DateTime.now();
    campaignList.addAll(<Campaign>[
      Campaign(
        id: 'c-krio-bites',
        advertiserId: 'adv-krio',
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
        id: 'c-rokel-phones',
        advertiserId: 'adv-rok',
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
        id: 'c-sierra-gym',
        advertiserId: 'adv-gym',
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
        id: 'c-mama-put',
        advertiserId: 'adv-mama',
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
        id: 'c-city-ride',
        advertiserId: 'adv-ride',
        businessName: 'City Ride Taxi',
        title: 'Airport ride Le 250 flat',
        caption: 'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕',
        category: 'Transport',
        creativeEmoji: '🚕',
        creativeColor: 0xFF00838F,
        budget: 240,
        spent: 0,
        ratePerView: 0.024,
        durationHours: 24,
        targetPublishers: 100,
        acceptedPublishers: 0,
        verifiedViews: 0,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    ]);

    missionList.addAll(<Mission>[
      Mission(
        id: 'm-jollof',
        campaignId: 'c-krio-bites',
        title: 'Jollof Fridays — Aberdeen',
        businessName: 'Krio Bites Restaurant',
        caption: 'Jollof Fridays at Krio Bites! 🔥 Big plate Le 60, small Le 40. Aberdeen, Freetown. Come hungry!',
        category: 'Food & Drink',
        creativeEmoji: '🍚',
        creativeColor: 0xFFE65100,
        ratePerView: 0.02,
        durationHours: 24,
        status: MissionStatus.available,
      ),
      Mission(
        id: 'm-tecno',
        campaignId: 'c-rokel-phones',
        title: 'Tecno Camon 40 — Bo Road',
        businessName: 'Rokel Mobile Phones',
        caption: 'New Tecno Camon 40 in stock! 256GB, best camera for photos. Pass by Rokel Mobiles, Bo Road, Kenema.',
        category: 'Retail',
        creativeEmoji: '📱',
        creativeColor: 0xFF1565C0,
        ratePerView: 0.03,
        durationHours: 24,
        status: MissionStatus.available,
      ),
      Mission(
        id: 'm-gym-posted',
        campaignId: 'c-sierra-gym',
        title: 'First month Le 100 — Aberdeen',
        businessName: 'Sierra Gym & Fitness',
        caption: 'Train hard for less! First month only Le 100 at Sierra Gym, Aberdeen. Student discount available. 💪',
        category: 'Health & Fitness',
        creativeEmoji: '💪',
        creativeColor: 0xFF2E7D32,
        ratePerView: 0.016,
        durationHours: 24,
        status: MissionStatus.posted,
        postedAt: now.subtract(const Duration(hours: 5)),
      ),
      Mission(
        id: 'm-mamaput',
        campaignId: 'c-mama-put',
        title: 'Best groundnut stew in town',
        businessName: 'Mama Put Cookshop',
        caption: 'Mama Put Cookshop, Tankoro Road, Makeni — fresh groundnut stew & rice daily from Le 35. Order ahead!',
        category: 'Food & Drink',
        creativeEmoji: '🍲',
        creativeColor: 0xFF6A1B9A,
        ratePerView: 0.015,
        durationHours: 24,
        status: MissionStatus.available,
      ),
      Mission(
        id: 'm-airport',
        campaignId: 'c-city-ride',
        title: 'Airport ride Le 250 flat',
        businessName: 'City Ride Taxi',
        caption: 'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕',
        category: 'Transport',
        creativeEmoji: '🚕',
        creativeColor: 0xFF00838F,
        ratePerView: 0.024,
        durationHours: 24,
        status: MissionStatus.available,
      ),
      Mission(
        id: 'm-done-1',
        campaignId: 'c-krio-bites',
        title: 'Weekend suya night',
        businessName: 'Krio Bites Restaurant',
        caption: 'Suya Saturday at Krio Bites from 6pm!',
        category: 'Food & Drink',
        creativeEmoji: '🍢',
        creativeColor: 0xFFE65100,
        ratePerView: 0.02,
        durationHours: 24,
        status: MissionStatus.approved,
        postedAt: now.subtract(const Duration(days: 2, hours: 3)),
        proofViews: 420,
        proofSubmittedAt: now.subtract(const Duration(days: 1, hours: 3)),
        earnedAmount: 8.4,
      ),
    ]);
  }

  /// Seeds a rich demo publisher account (used by "Try demo publisher").
  void seedDemoPublisher() {
    reset();
    seedCatalogue();
    user = UserProfile(
      id: 'u-demo-publisher',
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
    );
    final DateTime now = DateTime.now();
    transactionList.addAll(<WalletTransaction>[
      WalletTransaction(
        id: 'tx-demo-1',
        type: TransactionType.missionEarning,
        title: 'Krio Bites Restaurant',
        subtitle: '420 verified views • Weekend suya night',
        amount: 8.4,
        date: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      WalletTransaction(
        id: 'tx-demo-2',
        type: TransactionType.referralEarning,
        title: 'Referral commission',
        subtitle: 'From 3 active referrals',
        amount: 6.2,
        date: now.subtract(const Duration(days: 2)),
      ),
      WalletTransaction(
        id: 'tx-demo-3',
        type: TransactionType.withdrawal,
        title: 'Withdrawal to Orange Money',
        subtitle: '+23276123456 • Completed',
        amount: -50,
        date: now.subtract(const Duration(days: 3)),
      ),
      WalletTransaction(
        id: 'tx-demo-4',
        type: TransactionType.taskReward,
        title: 'Share your signup link',
        subtitle: 'Paid task completed',
        amount: 1.5,
        date: now.subtract(const Duration(days: 4)),
      ),
    ]);
    referralList.addAll(<ReferralInvite>[
      ReferralInvite(
        id: 'r1',
        name: 'Ibrahim Sesay',
        phone: '+23277111222',
        statusLabel: 'Active',
        earned: 4.8,
        joinedAt: now.subtract(const Duration(days: 12)),
      ),
      ReferralInvite(
        id: 'r2',
        name: 'Mariatu Bangura',
        phone: '+23230888999',
        statusLabel: 'Active',
        earned: 3.1,
        joinedAt: now.subtract(const Duration(days: 9)),
      ),
      ReferralInvite(
        id: 'r3',
        name: 'Joseph Turay',
        phone: '+23279666555',
        statusLabel: 'Active',
        earned: 2.4,
        joinedAt: now.subtract(const Duration(days: 6)),
      ),
      ReferralInvite(
        id: 'r4',
        name: 'Hawa Conteh',
        phone: '+23233000111',
        statusLabel: 'Joined',
        earned: 0,
        joinedAt: now.subtract(const Duration(days: 2)),
      ),
      ReferralInvite(
        id: 'r5',
        name: 'Mohamed Jalloh',
        phone: '+23288111234',
        statusLabel: 'Invited',
        earned: 0,
        joinedAt: now.subtract(const Duration(hours: 20)),
      ),
    ]);
    seedTasks();
    notificationList.addAll(<AppNotification>[
      AppNotification(
        id: 'n-demo-1',
        title: 'New mission near you',
        body: 'City Ride Taxi is offering Le 0.02 per view for a 24h status post.',
        date: now.subtract(const Duration(minutes: 25)),
      ),
      AppNotification(
        id: 'n-demo-2',
        title: 'Earnings credited',
        body: 'Le 8.40 added to your wallet for "Weekend suya night".',
        date: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      AppNotification(
        id: 'n-demo-3',
        title: 'Referral joined',
        body: 'Hawa Conteh joined Sap Moni with your link. You now earn commission on her views.',
        date: now.subtract(const Duration(days: 2)),
      ),
    ]);
  }

  /// Seeds a rich demo advertiser account.
  void seedDemoAdvertiser() {
    reset();
    seedCatalogue();
    user = UserProfile(
      id: 'u-demo-advertiser',
      name: 'Aminata Diallo',
      phone: '+23299555111',
      role: UserRole.advertiser,
      city: 'Freetown',
      businessName: 'Krio Bites Restaurant',
      paymentProvider: PaymentProvider.afriMoney,
      paymentNumber: '+23299555111',
      referralCode: 'AMI9102',
      balance: 412.5,
    );
    // Make the two food campaigns belong to the demo advertiser.
    for (int i = 0; i < campaignList.length; i++) {
      if (campaignList[i].id == 'c-krio-bites' || campaignList[i].id == 'c-mama-put') {
        final Campaign c = campaignList[i];
        campaignList[i] = Campaign(
          id: c.id,
          advertiserId: user!.id,
          businessName: c.businessName,
          title: c.title,
          caption: c.caption,
          category: c.category,
          creativeEmoji: c.creativeEmoji,
          creativeColor: c.creativeColor,
          budget: c.budget,
          spent: c.spent,
          ratePerView: c.ratePerView,
          durationHours: c.durationHours,
          targetPublishers: c.targetPublishers,
          acceptedPublishers: c.acceptedPublishers,
          verifiedViews: c.verifiedViews,
          status: c.status,
          createdAt: c.createdAt,
        );
      }
    }
    final DateTime now = DateTime.now();
    transactionList.addAll(<WalletTransaction>[
      WalletTransaction(
        id: 'tx-adv-1',
        type: TransactionType.campaignFunding,
        title: 'Campaign funding',
        subtitle: 'Jollof Fridays — Aberdeen',
        amount: -300,
        date: now.subtract(const Duration(days: 2)),
      ),
      WalletTransaction(
        id: 'tx-adv-2',
        type: TransactionType.campaignFunding,
        title: 'Campaign funding',
        subtitle: 'Best groundnut stew in town',
        amount: -150,
        date: now.subtract(const Duration(hours: 10)),
      ),
      WalletTransaction(
        id: 'tx-adv-3',
        type: TransactionType.welcomeBonus,
        title: 'Advertiser launch credit',
        subtitle: 'Sap Moni account opened',
        amount: 100,
        date: now.subtract(const Duration(days: 2, hours: 1)),
      ),
    ]);
    seedTasks();
    notificationList.addAll(<AppNotification>[
      AppNotification(
        id: 'n-adv-1',
        title: '84 publishers posted',
        body: '"Jollof Fridays" has reached 4,820 verified views so far. Le 96.40 spent of Le 300 budget.',
        date: now.subtract(const Duration(hours: 1)),
      ),
      AppNotification(
        id: 'n-adv-2',
        title: 'Campaign live',
        body: '"Best groundnut stew in town" is being offered to publishers in Makeni.',
        date: now.subtract(const Duration(hours: 10)),
      ),
    ]);
  }

  /// Ensures catalogue + tasks exist after a fresh sign-up.
  void ensureCatalogue() {
    if (campaignList.isEmpty) {
      seedCatalogue();
    }
    if (taskList.isEmpty) {
      seedTasks();
    }
  }

  /// Seeds paid micro-tasks.
  void seedTasks() {
    taskList.addAll(<PaidTask>[
      const PaidTask(
        id: 'task-share',
        title: 'Share your signup link',
        description: 'Post your Sap Moni referral link to your WhatsApp Status for 4 hours.',
        reward: 1.5,
      ),
      const PaidTask(
        id: 'task-invite3',
        title: 'Invite 3 friends',
        description: 'Invite 3 friends who join as publishers and earn your first referral commission.',
        reward: 3,
      ),
      const PaidTask(
        id: 'task-profile',
        title: 'Complete your audience profile',
        description: 'Add your typical status views and contacts so advertisers can match you faster.',
        reward: 0.5,
      ),
    ]);
  }

  /// Builds the in-memory repository on top of this store.
  SapMoniRepositoryPassThrough get repository => SapMoniRepositoryPassThrough(this);
}

/// Thin pass-through type alias kept for readability in providers.
typedef SapMoniRepositoryPassThrough = InMemorySapMoniRepository;
