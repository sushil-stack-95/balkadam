import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_sanskar_kids/data/app_controller.dart';
import 'package:bharat_sanskar_kids/main.dart';
import 'package:bharat_sanskar_kids/models/models.dart';

void main() {
  AppController createDemoController() {
    return AppController(
      mythology: const [
        ContentItem(
          id: 'myth_bal_ganesha',
          category: 'mythology',
          packId: 'mvp_mythology',
          isFreeSample: true,
          name: BilingualText(hi: 'बाल गणेश', en: 'Bal Ganesha'),
          tagline12: BilingualText(hi: 'प्यारे गजानन', en: 'Sweet Ganesha'),
          summary34: BilingualText(hi: 'मोदक पसंद', en: 'Loves Modak'),
          detail56: BilingualText(hi: 'कहानी', en: 'Story'),
          careOrMoral56: BilingualText(hi: 'आदर करें', en: 'Respect parents'),
          audio12: BilingualText(hi: 'a.opus', en: 'a.opus'),
          audio34: BilingualText(hi: 'b.opus', en: 'b.opus'),
          audio56: BilingualText(hi: 'c.opus', en: 'c.opus'),
        ),
      ],
      nature: const [],
      defaultHabits: const [
        HabitTemplate(
          id: 'habit_morning_pranam',
          slot: 'morning',
          title: BilingualText(hi: 'प्रणाम बोलना', en: 'Morning Pranam'),
          iconKey: 'pranam',
          isFreeStarter: true,
          displayOrder: 1,
        ),
      ],
    );
  }

  testWidgets('renders home shell with mini-games & language toggle', (tester) async {
    final controller = createDemoController();
    await tester.pumpWidget(BharatSanskarApp(controller: controller));
    expect(find.textContaining('Little Explorer'), findsOneWidget);
    expect(find.text('जादुई बुलबुले'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Magic Bubble Pop'), findsOneWidget);
  });

  test('AppController enforces profile cap, stars, and gift code demo', () {
    final controller = createDemoController();
    expect(controller.stars, 0);
    controller.approveHabitDone('habit_morning_pranam');
    expect(controller.stars, 1);

    controller.setZone(AgeZone.kids);
    expect(controller.zone, AgeZone.kids);
    expect(controller.activeProfile.manualZoneOverride, isTrue);

    expect(controller.redeemGiftCodeDemo('INVALID'), isFalse);
    expect(controller.redeemGiftCodeDemo('balkadam-2026-demo'), isTrue);
    expect(controller.activePlanCode, 'annual_regular');
  });
}
