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

    final double earnings = await useCases.submitProof(
      missionId: 'm-gym-posted',
      views: 500,
    );

    // Sierra Gym mission pays Le 0.016 per view.
    expect(earnings, closeTo(8.0, 0.001));
    expect(store.user!.balance, closeTo(before + 8.0, 0.001));
    expect((await store.repository.missionById('m-gym-posted'))?.status, MissionStatus.approved);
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
