import 'package:flutter_test/flutter_test.dart';
import 'package:sap_moni/data/in_memory_store.dart';
import 'package:sap_moni/domain/entities.dart';
import 'package:sap_moni/domain/usecases.dart';

void main() {
  late InMemoryStore store;
  late SapMoniUseCases useCases;

  setUp(() {
    store = InMemoryStore();
    useCases = SapMoniUseCases(store.repository);
  });

  test('signUp credits publisher welcome bonus and seeds catalogue', () async {
    final UserProfile user = await useCases.signUp(
      name: 'Fatima Kamara',
      phone: '076123456',
      role: UserRole.publisher,
      city: 'Freetown',
      paymentProvider: PaymentProvider.orangeMoney,
      paymentNumber: '076123456',
      audienceViews: 400,
      contacts: 900,
    );

    expect(user.balance, kWelcomeBonusLeones);
    expect(user.phone, '+23276123456');
    expect(user.referralCode, isNotEmpty);
    expect(store.missionList, isNotEmpty);
    expect(store.campaignList, isNotEmpty);
  });

  test('signUp rejects invalid Sierra Leone phone numbers', () async {
    expect(
      () => useCases.signUp(
        name: 'Fatima Kamara',
        phone: '123',
        role: UserRole.publisher,
        city: 'Freetown',
        paymentProvider: PaymentProvider.orangeMoney,
        paymentNumber: '076123456',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('submitProof credits earnings for verified views', () async {
    store.seedDemoPublisher();
    final double before = store.user!.balance;

    final ProofOutcome outcome = await useCases.submitProof(
      missionId: 'm-gym-posted',
      views: 500,
    );

    // Sierra Gym mission pays Le 0.016 per view.
    expect(outcome.isApproved, isTrue);
    expect(outcome.earnings, closeTo(8.0, 0.001));
    expect(store.user!.balance, closeTo(before + 8.0, 0.001));
    expect((await store.repository.missionById('m-gym-posted'))?.status, MissionStatus.approved);
  });

  test('submitProof sends a re-used screenshot to manual review', () async {
    store.seedDemoPublisher();
    final String hash = List<String>.filled(64, '1').join();
    store.proofHashList.add(hash);
    final double before = store.user!.balance;

    final ProofOutcome outcome = await useCases.submitProof(
      missionId: 'm-gym-posted',
      views: 500,
      imageHash: hash,
    );

    expect(outcome.isUnderReview, isTrue);
    expect(outcome.flags.any((String flag) => flag.contains('re-used')), isTrue);
    expect(store.user!.balance, closeTo(before, 0.001), reason: 'nothing is paid while under review');
    expect((await store.repository.missionById('m-gym-posted'))?.status, MissionStatus.proofSubmitted);
  });

  test('submitProof flags implausible views against the registered audience', () async {
    store.seedDemoPublisher(); // 850 typical views -> ceiling 2550

    final ProofOutcome outcome = await useCases.submitProof(
      missionId: 'm-gym-posted',
      views: 5000,
    );

    expect(outcome.isUnderReview, isTrue);
    expect(outcome.flags.any((String flag) => flag.contains('too high')), isTrue);
  });

  test('reviewProof approves a queued proof and pays the publisher', () async {
    store.seedDemoPublisher();
    final String hash = List<String>.filled(64, '2').join();
    store.proofHashList.add(hash);
    final double before = store.user!.balance;
    await useCases.submitProof(missionId: 'm-gym-posted', views: 500, imageHash: hash);

    await useCases.reviewProof(missionId: 'm-gym-posted', approve: true);

    expect((await store.repository.missionById('m-gym-posted'))?.status, MissionStatus.approved);
    expect(store.user!.balance, closeTo(before + 8.0, 0.001));
  });

  test('mission codes are deterministic and avoid confusable characters', () {
    final String code = Mission.codeFor('m-jollof');
    expect(code, Mission.codeFor('m-jollof'));
    expect(code, matches(RegExp(r'^SAP-[A-HJ-NP-Z2-9]{5}$')));
    expect(Mission.codeFor('another-mission'), isNot(code));
  });

  test('submitProof rejects proofs with too few views', () async {
    store.seedDemoPublisher();

    await expectLater(
      useCases.submitProof(missionId: 'm-gym-posted', views: 5),
      throwsA(isA<FormatException>()),
    );
    expect((await store.repository.missionById('m-gym-posted'))?.status, MissionStatus.rejected);
  });

  test('withdraw enforces minimum amount', () async {
    store.seedDemoPublisher();

    await expectLater(
      useCases.withdraw(
        amount: 2,
        provider: PaymentProvider.orangeMoney,
        phoneNumber: '076123456',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('createCampaign derives rate per view from budget and target', () async {
    store.seedDemoAdvertiser();

    final Campaign campaign = await useCases.createCampaign(
      businessName: 'Krio Bites Restaurant',
      title: 'New weekend offer',
      caption: 'Weekend suya night at Krio Bites, Aberdeen!',
      category: 'Food & Drink',
      creativeEmoji: '🍢',
      creativeColor: 0xFFE65100,
      budget: 100,
      targetViews: 5000,
      durationHours: 24,
    );

    expect(campaign.ratePerView, closeTo(0.02, 0.0001));
    expect(store.user!.balance, closeTo(412.5 - 100, 0.001));
  });
}
