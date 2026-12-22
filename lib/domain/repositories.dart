import 'entities.dart';

/// Persistence boundary for Sap Moni.
///
/// Two implementations exist:
/// - `InMemorySapMoniRepository` (lib/data) — MVP/demo, holds an
///   `InMemoryStore` with seeded demo accounts.
/// - `SupabaseSapMoniRepository` (lib/data) — real backend (Postgres tables
///   defined in supabase/schema.sql, anonymous-auth sessions, RLS).
///
/// Reads are asynchronous because the Supabase backend is remote; the
/// in-memory implementation simply wraps the same calls. [currentUser] is a
/// synchronously readable cache of the signed-in profile.
abstract class SapMoniRepository {
  /// Currently signed-in user, if any (cached; updated by reads/writes).
  UserProfile? get currentUser;

  /// Persists (creates/replaces) the signed-in user.
  Future<void> saveUser(UserProfile user);

  /// Clears the session.
  Future<void> clearSession();

  /// Seeds the demo publisher account (Fatima Kamara) and signs in as her.
  Future<void> seedDemoPublisher();

  /// Seeds the demo advertiser account (Krio Bites) and signs in as her.
  Future<void> seedDemoAdvertiser();

  /// All campaigns visible to the current user.
  Future<List<Campaign>> campaigns();

  /// Campaigns owned by the current advertiser.
  Future<List<Campaign>> myCampaigns();

  /// Campaign by id.
  Future<Campaign?> campaignById(String id);

  /// Adds a new campaign.
  Future<void> addCampaign(Campaign campaign);

  /// Replaces a campaign (matched by id).
  Future<void> updateCampaign(Campaign campaign);

  /// All missions (available + accepted/posted/completed).
  Future<List<Mission>> missions();

  /// Mission by id.
  Future<Mission?> missionById(String id);

  /// Replaces a mission (matched by id).
  Future<void> updateMission(Mission mission);

  /// Wallet history, newest first.
  Future<List<WalletTransaction>> transactions();

  /// Appends a wallet transaction.
  Future<void> addTransaction(WalletTransaction transaction);

  /// Adjusts the current user's balance by [delta] Leones.
  Future<void> adjustBalance(double delta);

  /// Notifications, newest first.
  Future<List<AppNotification>> notifications();

  /// Appends a notification.
  Future<void> addNotification(AppNotification notification);

  /// Marks every notification as read.
  Future<void> markAllNotificationsRead();

  /// Referrals made by the current user.
  Future<List<ReferralInvite>> referrals();

  /// Paid micro-tasks (with this user's completion state applied).
  Future<List<PaidTask>> tasks();

  /// Replaces a task (matched by id). Completing a task records completion.
  Future<void> updateTask(PaidTask task);

  /// Perceptual hashes of previously submitted proof screenshots, used to
  /// detect re-used or reposted images.
  Future<List<String>> proofHashes();

  /// Records a submitted proof's perceptual hash.
  Future<void> addProofHash(String hash);
}
