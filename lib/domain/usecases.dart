import '../core/formatters.dart';
import '../core/image_hash.dart';
import 'entities.dart';
import 'repositories.dart';

/// Minimum payout through mobile money, in Leones.
const double kMinWithdrawalLeones = 5;

/// Proofs below this many verified views are rejected by verification.
const int kMinVerifiedViews = 10;

/// Welcome bonus credited on sign-up, in Leones.
const double kWelcomeBonusLeones = 2;

/// Launch credit for new advertisers so they can trial a campaign.
const double kAdvertiserLaunchCreditLeones = 100;

/// Result of a proof submission after anti-fraud checks.
class ProofOutcome {
  /// Creates a proof outcome.
  const ProofOutcome({
    required this.status,
    required this.earnings,
    required this.flags,
    required this.riskScore,
  });

  /// Final mission status (approved or proofSubmitted for review).
  final MissionStatus status;

  /// Earnings credited now (0 when the proof went to review).
  final double earnings;

  /// Anti-fraud findings.
  final List<String> flags;

  /// Risk score 0..100.
  final int riskScore;

  /// Whether the proof was auto-approved and paid.
  bool get isApproved => status == MissionStatus.approved;

  /// Whether the proof was sent to manual review.
  bool get isUnderReview => status == MissionStatus.proofSubmitted;
}

/// Risk threshold above which a proof is not auto-paid.
const int kReviewRiskThreshold = 40;

/// Maximum proofs accepted per publisher per hour.
const int kMaxProofsPerHour = 3;

/// Business rules shared by the presentation layer.
class SapMoniUseCases {
  /// Creates the use-case bundle over [repository].
  SapMoniUseCases(this.repository);

  /// Repository the use cases operate on.
  final SapMoniRepository repository;

  /// Generates a short referral code from a name.
  static String referralCodeFor(String name) {
    final String letters = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final String prefix = letters.length >= 3 ? letters.substring(0, 3) : 'SAP';
    final int suffix = 1000 + (name.length * 137) % 9000;
    return '$prefix$suffix';
  }

  /// Signs up a new user, credits the welcome bonus, seeds missions/tasks.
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
    final String cleanName = name.trim();
    if (cleanName.length < 2) {
      throw const FormatException('Please enter your full name.');
    }
    if (!SlPhone.isValid(phone)) {
      throw const FormatException('Enter a valid Sierra Leone phone number, e.g. 076 123 456.');
    }
    if (!SlPhone.isValid(paymentNumber)) {
      throw const FormatException('Enter a valid mobile-money number for payouts.');
    }
    final String normalisedPhone = SlPhone.normalise(phone);
    final UserProfile user = UserProfile(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      phone: normalisedPhone,
      role: role,
      city: city.trim().isEmpty ? 'Freetown' : city.trim(),
      whatsappNumber: whatsappNumber.trim().isEmpty ? normalisedPhone : SlPhone.normalise(whatsappNumber),
      audienceViews: audienceViews,
      contacts: contacts,
      businessName: businessName.trim(),
      paymentProvider: paymentProvider,
      paymentNumber: SlPhone.normalise(paymentNumber),
      referralCode: referralCodeFor(cleanName),
      balance: 0,
    );
    await repository.saveUser(user);

    final double bonus = role == UserRole.advertiser ? kAdvertiserLaunchCreditLeones : kWelcomeBonusLeones;
    final String bonusTitle = role == UserRole.advertiser ? 'Advertiser launch credit' : 'Welcome bonus';
    await repository.adjustBalance(bonus);
    await repository.addTransaction(
      WalletTransaction(
        id: 'tx-bonus-${DateTime.now().microsecondsSinceEpoch}',
        type: TransactionType.welcomeBonus,
        title: bonusTitle,
        subtitle: 'Sap Moni account opened',
        amount: bonus,
        date: DateTime.now(),
      ),
    );
    await repository.addNotification(
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Welcome to Sap Moni!',
        body: role == UserRole.publisher
            ? 'Your account is ready. Accept a mission, post it to your WhatsApp Status and get paid per verified view.'
            : 'Your advertiser account is ready with Le ${bonus.toStringAsFixed(0)} launch credit. Create your first campaign.',
        date: DateTime.now(),
      ),
    );
    return repository.currentUser!;
  }

  /// Accepts an available mission. Returns the updated mission.
  Future<Mission> acceptMission(String missionId) async {
    final Mission? mission = await repository.missionById(missionId);
    if (mission == null) {
      throw const FormatException('This mission is no longer available.');
    }
    if (mission.status != MissionStatus.available) {
      throw const FormatException('You have already responded to this mission.');
    }
    final Mission updated = mission.copyWith(
      status: MissionStatus.accepted,
      publisherId: repository.currentUser?.id,
    );
    await repository.updateMission(updated);
    final Campaign? campaign = await repository.campaignById(mission.campaignId);
    if (campaign != null) {
      await repository.updateCampaign(
        campaign.copyWith(acceptedPublishers: campaign.acceptedPublishers + 1),
      );
    }
    await repository.addNotification(
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Mission accepted',
        body: 'Post "${mission.title}" to your WhatsApp Status within 24 hours, then submit your proof screenshot.',
        date: DateTime.now(),
      ),
    );
    return updated;
  }

  /// Marks the mission as posted to WhatsApp Status right now.
  Future<Mission> markPosted(String missionId) async {
    final Mission? mission = await repository.missionById(missionId);
    if (mission == null || mission.status != MissionStatus.accepted) {
      throw const FormatException('Accept the mission before posting it.');
    }
    final Mission updated = mission.copyWith(status: MissionStatus.posted, postedAt: DateTime.now());
    await repository.updateMission(updated);
    return updated;
  }

  /// Submits proof of views and runs (mock) verification.
  ///
  /// Runs the anti-fraud checks: mission-code match and views count against
  /// the OCR text of the screenshot, duplicate detection via perceptual hash,
  /// plausibility against the registered audience, and hourly rate limits.
  /// Low-risk proofs are auto-paid; risk >= [kReviewRiskThreshold] goes to
  /// manual review (status [MissionStatus.proofSubmitted]).
  Future<ProofOutcome> submitProof({
    required String missionId,
    required int views,
    String? proofImagePath,
    String? ocrText,
    String? imageHash,
    DateTime? now,
  }) async {
    final DateTime moment = now ?? DateTime.now();
    final Mission? mission = await repository.missionById(missionId);
    if (mission == null) {
      throw const FormatException('Mission not found.');
    }
    if (mission.status != MissionStatus.posted) {
      throw const FormatException('Post the advert to your WhatsApp Status before submitting proof.');
    }
    if (views <= 0) {
      throw const FormatException('Enter the number of views shown in your screenshot.');
    }
    final DateTime? deadline = mission.proofDeadline;
    if (deadline != null && moment.isAfter(deadline)) {
      await repository.updateMission(mission.copyWith(status: MissionStatus.expired));
      throw const FormatException('The 24-hour proof window has closed for this mission.');
    }

    // ------------------------------------------------------ anti-fraud checks
    final List<String> flags = <String>[];
    int risk = 0;
    final String code = mission.effectiveCode;

    if (ocrText == null) {
      flags.add('Screenshot text could not be read on this device');
    } else {
      final String normalised = ocrText.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
      final String codeKey = code.replaceAll('-', '').toUpperCase();
      if (!normalised.contains(codeKey.substring(3))) {
        flags.add('Mission code $code not found in the screenshot');
        risk += 40;
      }
      if (!normalised.contains(views.toString())) {
        flags.add('Views count $views not found in the screenshot');
        risk += 25;
      }
    }

    if (imageHash == null || imageHash.isEmpty) {
      flags.add('No screenshot attached');
      risk += 20;
    } else {
      final List<String> knownHashes = await repository.proofHashes();
      final bool duplicate = knownHashes.any((String known) => hammingDistance(known, imageHash) <= 5);
      if (duplicate) {
        flags.add('Screenshot matches an earlier submission (re-used image)');
        risk += 50;
      }
      await repository.addProofHash(imageHash);
    }

    final int audience = repository.currentUser?.audienceViews ?? 0;
    final int plausibleCeiling = audience * 3 > 1000 ? audience * 3 : 1000;
    if (views > plausibleCeiling) {
      flags.add('Views look too high for your registered audience ($audience typical)');
      risk += 25;
    }

    final int recentProofs = (await repository.missions())
        .where((Mission m) => m.proofSubmittedAt != null && moment.difference(m.proofSubmittedAt!).inHours < 1)
        .length;
    if (recentProofs >= kMaxProofsPerHour) {
      flags.add('Too many submissions in the last hour');
      risk += 30;
    }

    // --------------------------------------------------- hard minimums / reject
    if (views < kMinVerifiedViews) {
      await repository.updateMission(
        mission.copyWith(
          status: MissionStatus.rejected,
          proofViews: views,
          proofSubmittedAt: moment,
          proofImagePath: proofImagePath,
          proofFlags: flags,
          riskScore: risk,
          rejectionReason: 'Proof shows fewer than $kMinVerifiedViews views. Post again from a busier status.',
        ),
      );
      await repository.addNotification(
        AppNotification(
          id: 'n-${DateTime.now().microsecondsSinceEpoch}',
          title: 'Proof needs attention',
          body: '"${mission.title}" was not verified: only $views views shown (minimum $kMinVerifiedViews).',
          date: moment,
        ),
      );
      throw const FormatException('Verification failed: fewer than 10 views in the proof.');
    }

    final double earnings = mission.earningsForViews(views);

    // ------------------------------------------------------------- review path
    if (risk >= kReviewRiskThreshold) {
      await repository.updateMission(
        mission.copyWith(
          status: MissionStatus.proofSubmitted,
          proofViews: views,
          proofSubmittedAt: moment,
          proofImagePath: proofImagePath,
          proofFlags: flags,
          riskScore: risk,
        ),
      );
      await repository.addNotification(
        AppNotification(
          id: 'n-${DateTime.now().microsecondsSinceEpoch}',
          title: 'Proof under review',
          body: '"${mission.title}" needs a quick manual check before ${SapMoney.leones(earnings)} is paid. '
              'You will hear back within 24 hours.',
          date: moment,
        ),
      );
      return ProofOutcome(
        status: MissionStatus.proofSubmitted,
        earnings: 0,
        flags: flags,
        riskScore: risk,
      );
    }

    // ------------------------------------------------------- auto-approve path
    await _creditApprovedMission(mission, views, earnings, moment, flags, risk);
    return ProofOutcome(
      status: MissionStatus.approved,
      earnings: earnings,
      flags: flags,
      riskScore: risk,
    );
  }

  Future<void> _creditApprovedMission(
    Mission mission,
    int views,
    double earnings,
    DateTime moment,
    List<String> flags,
    int risk, {
    String? reviewNote,
  }) async {
    await repository.updateMission(
      mission.copyWith(
        status: MissionStatus.approved,
        proofViews: views,
        proofSubmittedAt: moment,
        proofFlags: flags,
        riskScore: risk,
        earnedAmount: earnings,
        rejectionReason: reviewNote,
      ),
    );
    final UserProfile? user = repository.currentUser;
    if (user != null && (mission.publisherId == null || mission.publisherId == user.id)) {
      await repository.adjustBalance(earnings);
      await repository.addTransaction(
        WalletTransaction(
          id: 'tx-earn-${DateTime.now().microsecondsSinceEpoch}',
          type: TransactionType.missionEarning,
          title: mission.businessName,
          subtitle: '$views verified views • ${mission.title}',
          amount: earnings,
          date: moment,
        ),
      );
    }
    final Campaign? campaign = await repository.campaignById(mission.campaignId);
    if (campaign != null) {
      await repository.updateCampaign(
        campaign.copyWith(
          verifiedViews: campaign.verifiedViews + views,
          spent: campaign.spent + earnings,
        ),
      );
    }
    await repository.addNotification(
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Earnings credited',
        body: '${SapMoney.leones(earnings)} added to your wallet for "${mission.title}". Withdraw via mobile money anytime.',
        date: moment,
      ),
    );
  }

  /// Manual review decision for a proof in [MissionStatus.proofSubmitted].
  ///
  /// Approving pays the publisher (when reviewing your own submission in this
  /// MVP; cross-user payouts must run server-side in production) and rejecting
  /// records the reviewer's reason.
  Future<void> reviewProof({
    required String missionId,
    required bool approve,
    String? reason,
  }) async {
    final Mission? mission = await repository.missionById(missionId);
    if (mission == null || mission.status != MissionStatus.proofSubmitted) {
      throw const FormatException('There is no pending proof for this mission.');
    }
    final int views = mission.proofViews ?? 0;
    final DateTime moment = DateTime.now();
    if (approve) {
      await _creditApprovedMission(
        mission,
        views,
        mission.earningsForViews(views),
        moment,
        mission.proofFlags,
        mission.riskScore,
        reviewNote: reason,
      );
    } else {
      await repository.updateMission(
        mission.copyWith(
          status: MissionStatus.rejected,
          rejectionReason: reason ?? 'Proof rejected during manual review.',
        ),
      );
      await repository.addNotification(
        AppNotification(
          id: 'n-${DateTime.now().microsecondsSinceEpoch}',
          title: 'Proof rejected',
          body: '"${mission.title}": ${reason ?? 'the screenshot could not be verified'}. You can try again with a clear screenshot.',
          date: moment,
        ),
      );
    }
  }

  /// Counts a click on an advertiser's tracked link.
  Future<void> trackLinkClick(Campaign campaign) async {
    await repository.updateCampaign(campaign.copyWith(linkClicks: campaign.linkClicks + 1));
  }

  /// Withdraws [amount] to the user's mobile-money wallet.
  Future<void> withdraw({
    required double amount,
    required PaymentProvider provider,
    required String phoneNumber,
  }) async {
    final UserProfile? user = repository.currentUser;
    if (user == null) {
      throw const FormatException('You are signed out.');
    }
    if (!SlPhone.isValid(phoneNumber)) {
      throw const FormatException('Enter a valid mobile-money number.');
    }
    if (amount < kMinWithdrawalLeones) {
      throw FormatException('Minimum withdrawal is ${SapMoney.leones(kMinWithdrawalLeones)}.');
    }
    if (amount > user.balance) {
      throw const FormatException('Amount is higher than your Sap Moni balance.');
    }
    await repository.adjustBalance(-amount);
    await repository.addTransaction(
      WalletTransaction(
        id: 'tx-wd-${DateTime.now().microsecondsSinceEpoch}',
        type: TransactionType.withdrawal,
        title: 'Withdrawal to ${provider.label}',
        subtitle: '${SlPhone.normalise(phoneNumber)} • Processing',
        amount: -amount,
        date: DateTime.now(),
        isPending: true,
      ),
    );
    await repository.addNotification(
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Payout on its way',
        body: '${SapMoney.leones(amount)} is being sent to your ${provider.label} wallet. Most payouts arrive within a few minutes.',
        date: DateTime.now(),
      ),
    );
  }

  /// Creates an advertiser campaign funded from the wallet balance.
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
    String trackedLink = '',
  }) async {
    final UserProfile? user = repository.currentUser;
    if (user == null || user.role != UserRole.advertiser) {
      throw const FormatException('Only advertiser accounts can create campaigns.');
    }
    if (title.trim().length < 4) {
      throw const FormatException('Give your campaign a clear title.');
    }
    if (caption.trim().length < 10) {
      throw const FormatException('Write the caption publishers will post (at least 10 characters).');
    }
    if (budget <= 0 || targetViews <= 0) {
      throw const FormatException('Budget and target views must be above zero.');
    }
    if (budget > user.balance) {
      throw FormatException('Budget exceeds your balance (${SapMoney.leones(user.balance)}). Lower the budget or top up.');
    }
    final double ratePerView = budget / targetViews;
    final int targetPublishers = (targetViews / 250).ceil().clamp(1, 500);
    final Campaign campaign = Campaign(
      id: 'c-${DateTime.now().microsecondsSinceEpoch}',
      advertiserId: user.id,
      businessName: businessName.trim().isEmpty ? user.businessName : businessName.trim(),
      title: title.trim(),
      caption: caption.trim(),
      category: category,
      creativeEmoji: creativeEmoji.isEmpty ? '📣' : creativeEmoji,
      creativeColor: creativeColor,
      budget: budget,
      ratePerView: ratePerView,
      durationHours: durationHours,
      targetPublishers: targetPublishers,
      createdAt: DateTime.now(),
      trackedLink: trackedLink.trim(),
    );
    await repository.adjustBalance(-budget);
    await repository.addTransaction(
      WalletTransaction(
        id: 'tx-fund-${DateTime.now().microsecondsSinceEpoch}',
        type: TransactionType.campaignFunding,
        title: 'Campaign funding',
        subtitle: campaign.title,
        amount: -budget,
        date: DateTime.now(),
      ),
    );
    await repository.addCampaign(campaign);
    await repository.addNotification(
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Campaign live',
        body: '"${campaign.title}" is now being offered to publishers near you.',
        date: DateTime.now(),
      ),
    );
    return campaign;
  }

  /// Claims a paid micro-task reward.
  Future<void> claimTask(String taskId) async {
    PaidTask? task;
    for (final PaidTask candidate in await repository.tasks()) {
      if (candidate.id == taskId) {
        task = candidate;
      }
    }
    if (task == null || task.isCompleted) {
      throw const FormatException('This task has already been rewarded.');
    }
    await repository.updateTask(task.copyWith(isCompleted: true));
    await repository.adjustBalance(task.reward);
    await repository.addTransaction(
      WalletTransaction(
        id: 'tx-task-${DateTime.now().microsecondsSinceEpoch}',
        type: TransactionType.taskReward,
        title: task.title,
        subtitle: 'Paid task completed',
        amount: task.reward,
        date: DateTime.now(),
      ),
    );
  }

  /// Updates publisher audience stats used for mission matching.
  Future<void> updateAudience({int? audienceViews, int? contacts}) async {
    final UserProfile? user = repository.currentUser;
    if (user == null) {
      return;
    }
    await repository.saveUser(user.copyWith(audienceViews: audienceViews, contacts: contacts));
  }
}
