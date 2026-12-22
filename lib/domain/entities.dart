/// Domain entities for Sap Moni.
///
/// Sap Moni is the Sierra Leone edition of the WhatsPAY model: publishers
/// earn money by posting advertiser creatives to their WhatsApp Status and
/// submitting proof of views, while advertisers run campaigns distributed
/// through those publishers.
///
/// Amounts of money are stored as doubles in Sierra Leonean Leones (SLE,
/// symbol "Le") for simplicity in this MVP.
library;

/// Who is using the app.
enum UserRole {
  /// Earns money by posting adverts to a WhatsApp Status (diffuseur).
  publisher,

  /// Pays to distribute adverts through publishers (annonceur).
  advertiser,
}

/// Mobile-money providers available in Sierra Leone.
enum PaymentProvider {
  orangeMoney('Orange Money'),
  afriMoney('AfriMoney (Africell)');

  /// Creates a payment provider.
  const PaymentProvider(this.label);

  /// Human readable label.
  final String label;
}

/// Lifecycle of a single publisher mission.
enum MissionStatus {
  /// Offered to the publisher, not yet accepted.
  available,

  /// Accepted by the publisher, creative not posted yet.
  accepted,

  /// Posted to WhatsApp Status, 24h window running.
  posted,

  /// Proof of views submitted, waiting for verification.
  proofSubmitted,

  /// Proof verified, earnings credited.
  approved,

  /// Proof rejected during verification.
  rejected,

  /// Posting window expired without proof.
  expired,
}

/// Lifecycle of an advertiser campaign.
enum CampaignStatus { running, paused, ended }

/// Kinds of wallet entries.
enum TransactionType {
  missionEarning,
  referralEarning,
  taskReward,
  welcomeBonus,
  withdrawal,
  campaignFunding,
}

/// A signed-in Sap Moni user.
class UserProfile {
  /// Creates a user profile.
  const UserProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.city,
    this.whatsappNumber = '',
    this.audienceViews = 0,
    this.contacts = 0,
    this.businessName = '',
    this.paymentProvider = PaymentProvider.orangeMoney,
    this.paymentNumber = '',
    this.referralCode = '',
    this.balance = 0,
  });

  /// Unique identifier.
  final String id;

  /// Display name.
  final String name;

  /// Phone number used to sign up (Sierra Leone, +232 ...).
  final String phone;

  /// Publisher or advertiser.
  final UserRole role;

  /// Home town / city, e.g. Freetown, Bo, Kenema, Makeni.
  final String city;

  /// WhatsApp number where statuses are posted (publishers).
  final String whatsappNumber;

  /// Typical number of views a publisher's status gets.
  final int audienceViews;

  /// Number of WhatsApp contacts (publishers).
  final int contacts;

  /// Business name (advertisers).
  final String businessName;

  /// Preferred mobile-money provider for payouts.
  final PaymentProvider paymentProvider;

  /// Mobile-money number receiving payouts.
  final String paymentNumber;

  /// Personal referral/ambassador code.
  final String referralCode;

  /// Current Sap Moni balance in Leones.
  final double balance;

  /// Returns a copy with the given fields replaced.
  UserProfile copyWith({
    String? name,
    String? city,
    String? whatsappNumber,
    int? audienceViews,
    int? contacts,
    String? businessName,
    PaymentProvider? paymentProvider,
    String? paymentNumber,
    double? balance,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      phone: phone,
      role: role,
      city: city ?? this.city,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      audienceViews: audienceViews ?? this.audienceViews,
      contacts: contacts ?? this.contacts,
      businessName: businessName ?? this.businessName,
      paymentProvider: paymentProvider ?? this.paymentProvider,
      paymentNumber: paymentNumber ?? this.paymentNumber,
      referralCode: referralCode,
      balance: balance ?? this.balance,
    );
  }
}

/// An advertiser campaign distributed through publishers.
class Campaign {
  /// Creates a campaign.
  const Campaign({
    required this.id,
    required this.advertiserId,
    required this.businessName,
    required this.title,
    required this.caption,
    required this.category,
    required this.creativeEmoji,
    required this.creativeColor,
    required this.budget,
    required this.ratePerView,
    required this.durationHours,
    required this.targetPublishers,
    required this.createdAt,
    this.spent = 0,
    this.acceptedPublishers = 0,
    this.verifiedViews = 0,
    this.status = CampaignStatus.running,
    this.trackedLink = '',
    this.linkClicks = 0,
  });

  /// Unique identifier.
  final String id;

  /// Owner advertiser id.
  final String advertiserId;

  /// Advertiser business name shown on the creative.
  final String businessName;

  /// Campaign headline.
  final String title;

  /// Status caption text the publisher must post.
  final String caption;

  /// Category, e.g. Food & Drink.
  final String category;

  /// Emoji used as the creative artwork in this MVP.
  final String creativeEmoji;

  /// Background colour of the creative card.
  final int creativeColor;

  /// Total budget in Leones.
  final double budget;

  /// Amount already paid out / committed, in Leones.
  final double spent;

  /// Leones paid per verified view.
  final double ratePerView;

  /// How long the status must stay up, in hours (24 in WhatsPAY).
  final int durationHours;

  /// How many publishers the advertiser wants to reach.
  final int targetPublishers;

  /// Publishers who accepted/posted so far.
  final int acceptedPublishers;

  /// Total verified views so far.
  final int verifiedViews;

  /// Campaign lifecycle status.
  final CampaignStatus status;

  /// Creation date.
  final DateTime createdAt;

  /// Optional advertiser landing/short link embedded in captions.
  final String trackedLink;

  /// Clicks counted on [trackedLink] from inside the app.
  final int linkClicks;

  /// Fraction of budget spent, 0..1.
  double get spendProgress => budget <= 0 ? 0 : (spent / budget).clamp(0, 1);

  /// Fraction of target publishers reached, 0..1.
  double get reachProgress => targetPublishers <= 0 ? 0 : (acceptedPublishers / targetPublishers).clamp(0, 1);

  /// Returns a copy with the given fields replaced.
  Campaign copyWith({
    double? spent,
    int? acceptedPublishers,
    int? verifiedViews,
    CampaignStatus? status,
    int? linkClicks,
  }) {
    return Campaign(
      id: id,
      advertiserId: advertiserId,
      businessName: businessName,
      title: title,
      caption: caption,
      category: category,
      creativeEmoji: creativeEmoji,
      creativeColor: creativeColor,
      budget: budget,
      ratePerView: ratePerView,
      durationHours: durationHours,
      targetPublishers: targetPublishers,
      createdAt: createdAt,
      spent: spent ?? this.spent,
      acceptedPublishers: acceptedPublishers ?? this.acceptedPublishers,
      verifiedViews: verifiedViews ?? this.verifiedViews,
      status: status ?? this.status,
      trackedLink: trackedLink,
      linkClicks: linkClicks ?? this.linkClicks,
    );
  }
}

/// One publisher's assignment derived from a campaign.
class Mission {
  /// Creates a mission.
  const Mission({
    required this.id,
    required this.campaignId,
    required this.title,
    required this.businessName,
    required this.caption,
    required this.category,
    required this.creativeEmoji,
    required this.creativeColor,
    required this.ratePerView,
    required this.durationHours,
    required this.status,
    this.missionCode = '',
    this.publisherId,
    this.postedAt,
    this.proofViews,
    this.proofSubmittedAt,
    this.proofImagePath,
    this.earnedAmount,
    this.rejectionReason,
    this.proofFlags = const <String>[],
    this.riskScore = 0,
  });

  /// Unique identifier.
  final String id;

  /// Campaign this mission belongs to.
  final String campaignId;

  /// Headline shown to the publisher.
  final String title;

  /// Advertiser business name.
  final String businessName;

  /// Caption to post with the creative.
  final String caption;

  /// Category label.
  final String category;

  /// Emoji artwork for the creative.
  final String creativeEmoji;

  /// Background colour of the creative card.
  final int creativeColor;

  /// Leones earned per verified view.
  final double ratePerView;

  /// Required status duration in hours.
  final int durationHours;

  /// Current lifecycle status.
  final MissionStatus status;

  /// Unique short code (e.g. `SAP-7F3K2`) the publisher must include when
  /// posting, and which must appear in the proof screenshot.
  final String missionCode;

  /// Profile id of the publisher who claimed the mission, if any.
  final String? publisherId;

  /// Anti-fraud findings recorded at proof submission.
  final List<String> proofFlags;

  /// Risk score 0..100 computed at proof submission; >= 40 goes to review.
  final int riskScore;

  /// Deterministic short mission code (e.g. `SAP-7F3K2`) from a mission id.
  /// Confusable characters (0/O, 1/I) are excluded.
  static String codeFor(String missionId) {
    const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    int hash = 7;
    for (final int unit in missionId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final StringBuffer buffer = StringBuffer('SAP-');
    for (int i = 0; i < 5; i++) {
      buffer.write(alphabet[hash % alphabet.length]);
      hash ~/= alphabet.length;
      if (hash == 0) {
        hash = 37 * (i + 2);
      }
    }
    return buffer.toString();
  }

  /// Stored code or one derived from the id for legacy/seeded rows.
  String get effectiveCode => missionCode.isEmpty ? codeFor(id) : missionCode;

  /// Caption to post, including the mission code marker.
  String get captionWithCode => '$caption\n\n#${effectiveCode.replaceAll('-', '')}';

  /// When the publisher posted the status.
  final DateTime? postedAt;

  /// Views reported in the submitted proof screenshot.
  final int? proofViews;

  /// When proof was submitted.
  final DateTime? proofSubmittedAt;

  /// Local path of the proof screenshot (mock in the MVP).
  final String? proofImagePath;

  /// Earnings credited after approval, in Leones.
  final double? earnedAmount;

  /// Reason shown when a proof is rejected.
  final String? rejectionReason;

  /// Deadline for submitting proof (postedAt + duration).
  DateTime? get proofDeadline => postedAt?.add(Duration(hours: durationHours));

  /// Whether proof can still be submitted at [now].
  bool canSubmitProof(DateTime now) {
    final DateTime? deadline = proofDeadline;
    return status == MissionStatus.posted && deadline != null && now.isBefore(deadline);
  }

  /// Expected earnings for a given number of verified views.
  double earningsForViews(int views) => views * ratePerView;

  /// Returns a copy with the given fields replaced.
  Mission copyWith({
    MissionStatus? status,
    DateTime? postedAt,
    int? proofViews,
    DateTime? proofSubmittedAt,
    String? proofImagePath,
    double? earnedAmount,
    String? rejectionReason,
    List<String>? proofFlags,
    int? riskScore,
    String? publisherId,
  }) {
    return Mission(
      id: id,
      campaignId: campaignId,
      title: title,
      businessName: businessName,
      caption: caption,
      category: category,
      creativeEmoji: creativeEmoji,
      creativeColor: creativeColor,
      ratePerView: ratePerView,
      durationHours: durationHours,
      status: status ?? this.status,
      missionCode: missionCode,
      publisherId: publisherId ?? this.publisherId,
      postedAt: postedAt ?? this.postedAt,
      proofViews: proofViews ?? this.proofViews,
      proofSubmittedAt: proofSubmittedAt ?? this.proofSubmittedAt,
      proofImagePath: proofImagePath ?? this.proofImagePath,
      earnedAmount: earnedAmount ?? this.earnedAmount,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      proofFlags: proofFlags ?? this.proofFlags,
      riskScore: riskScore ?? this.riskScore,
    );
  }
}

/// A single wallet entry (earning, payout, funding...).
class WalletTransaction {
  /// Creates a wallet transaction.
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    this.isPending = false,
  });

  /// Unique identifier.
  final String id;

  /// Entry kind.
  final TransactionType type;

  /// Main label.
  final String title;

  /// Secondary label (method, reference...).
  final String subtitle;

  /// Signed amount in Leones: positive credit, negative debit.
  final double amount;

  /// Entry date.
  final DateTime date;

  /// True while a payout is waiting to be settled.
  final bool isPending;
}

/// An in-app notification.
class AppNotification {
  /// Creates a notification.
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    this.isRead = false,
  });

  /// Unique identifier.
  final String id;

  /// Headline.
  final String title;

  /// Message body.
  final String body;

  /// Creation date.
  final DateTime date;

  /// Whether the user has seen it.
  final bool isRead;

  /// Returns a copy with the given fields replaced.
  AppNotification copyWith({bool? isRead}) {
    return AppNotification(id: id, title: title, body: body, date: date, isRead: isRead ?? this.isRead);
  }
}

/// A person invited through the ambassador/referral program.
class ReferralInvite {
  /// Creates a referral invite.
  const ReferralInvite({
    required this.id,
    required this.name,
    required this.phone,
    required this.statusLabel,
    required this.earned,
    required this.joinedAt,
  });

  /// Unique identifier.
  final String id;

  /// Invitee name.
  final String name;

  /// Invitee phone.
  final String phone;

  /// "Active", "Joined" or "Invited".
  final String statusLabel;

  /// Commission earned from this referral, in Leones.
  final double earned;

  /// Invite / join date.
  final DateTime joinedAt;
}

/// A small paid task (e.g. share the signup link).
class PaidTask {
  /// Creates a paid task.
  const PaidTask({
    required this.id,
    required this.title,
    required this.description,
    required this.reward,
    this.isCompleted = false,
  });

  /// Unique identifier.
  final String id;

  /// Task headline.
  final String title;

  /// What to do.
  final String description;

  /// Reward in Leones.
  final double reward;

  /// Whether already claimed.
  final bool isCompleted;

  /// Returns a copy with completion flipped.
  PaidTask copyWith({bool? isCompleted}) {
    return PaidTask(
      id: id,
      title: title,
      description: description,
      reward: reward,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
