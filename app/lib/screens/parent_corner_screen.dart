import 'package:flutter/material.dart';
import '../data/app_controller.dart';
import '../models/models.dart';
import '../widgets/warm_theme.dart';

class ParentCornerScreen extends StatefulWidget {
  const ParentCornerScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ParentCornerScreen> createState() => _ParentCornerScreenState();
}

class _ParentCornerScreenState extends State<ParentCornerScreen> {
  String _selectedPlanCode = 'annual_launch';
  String _upiMode = 'intent';
  bool _optionalAutoPay = false;
  final _giftController = TextEditingController();
  final _kidNameController = TextEditingController();
  AgeZone _newKidZone = AgeZone.toddler;

  @override
  void dispose() {
    _giftController.dispose();
    _kidNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Parent Corner (Protected)')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Outcome-Based Dashboard
              Card(
                color: const Color(0xFFE8F5E9),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weekly Progress Milestones (On-Device)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${c.activeProfile.nickname} learned ${c.itemsLearnedCount} cards, '
                        'completed ${c.gamesPlayedCount} mini-game rounds, '
                        'and earned ${c.stars} Golden Stars!',
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('💡 Offline tip: ${c.offlineTipForParent()}'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Profiles & Flexible Age Zone Override
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Child Profiles (${c.profiles.length}/${c.maxChildProfiles})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: AgeZone.values.map((z) {
                          return ChoiceChip(
                            label: Text('${z.label} (${z.key.replaceAll('_', '–')})'),
                            selected: c.zone == z,
                            onSelected: (_) => c.setZone(z),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _kidNameController,
                              decoration: const InputDecoration(
                                labelText: 'Add sibling nickname',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<AgeZone>(
                            value: _newKidZone,
                            items: AgeZone.values
                                .map((z) => DropdownMenuItem(value: z, child: Text(z.key)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _newKidZone = v);
                            },
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final ok = c.addChildProfile(
                                _kidNameController.text,
                                '🌟',
                                _newKidZone,
                              );
                              if (!ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Profile limit reached or empty nickname.'),
                                  ),
                                );
                              } else {
                                _kidNameController.clear();
                              }
                            },
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Bedtime Timer & Low-Light Eye Protection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Screen-Time & Eye Care',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Warm Low-Light Eye-Protection Mode'),
                        value: c.eyeProtectionWarmMode,
                        onChanged: c.toggleEyeProtection,
                      ),
                      const Text('“Chhotu Ko Neend Aa Gayi” Timer:'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final mins in [15, 20, 30])
                            OutlinedButton(
                              onPressed: () => c.startBedtimeTimer(mins),
                              child: Text('$mins min'),
                            ),
                          if (c.bedtimeMinutesLeft != null)
                            TextButton(
                              onPressed: c.clearBedtimeTimer,
                              child: Text('Clear (${c.bedtimeMinutesLeft}m left)'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Structured Good / Better / Best Razorpay + UPI Paywall
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Plans & Razorpay UPI Checkout',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Chip(
                            backgroundColor: Colors.green.shade50,
                            label: Text(
                              'Active: ${c.activePlanCode}',
                              style: const TextStyle(color: WarmPalette.safeGreen),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          '✓ One-Time UPI • No Surprise Auto-Debit • 18% GST Included',
                          style: TextStyle(
                            color: WarmPalette.safeGreen,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final plan in AppController.mainPaywallPlans)
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => setState(() {
                            _selectedPlanCode = plan.code;
                            if (!plan.allowsAutoPay) _optionalAutoPay = false;
                          }),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _selectedPlanCode == plan.code
                                  ? const Color(0xFFFFF3E0)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _selectedPlanCode == plan.code
                                    ? WarmPalette.saffron
                                    : Colors.black12,
                                width: _selectedPlanCode == plan.code ? 2.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${plan.title}  •  ${plan.badge}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '₹${plan.priceInr}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: WarmPalette.saffron,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  plan.subLabel,
                                  style: const TextStyle(color: WarmPalette.mutedInk),
                                ),
                                const SizedBox(height: 6),
                                for (final f in plan.features)
                                  Text('• $f', style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      const Text('Select UPI Method:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('UPI App (GPay/PhonePe)'),
                            selected: _upiMode == 'intent',
                            onSelected: (_) => setState(() => _upiMode = 'intent'),
                          ),
                          ChoiceChip(
                            label: const Text('UPI QR (Best for Tablet)'),
                            selected: _upiMode == 'qr',
                            onSelected: (_) => setState(() => _upiMode = 'qr'),
                          ),
                          ChoiceChip(
                            label: const Text('UPI ID / Card'),
                            selected: _upiMode == 'collect',
                            onSelected: (_) => setState(() => _upiMode = 'collect'),
                          ),
                        ],
                      ),
                      if (AppController.mainPaywallPlans
                          .firstWhere((p) => p.code == _selectedPlanCode)
                          .allowsAutoPay)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Optional: Enable UPI AutoPay for yearly renewal'),
                          value: _optionalAutoPay,
                          onChanged: (v) => setState(() => _optionalAutoPay = v ?? false),
                        ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.verified_user_outlined),
                          label: Text(
                            'Pay ₹${AppController.mainPaywallPlans.firstWhere((p) => p.code == _selectedPlanCode).priceInr} via Razorpay (${_upiMode.toUpperCase()})',
                          ),
                          onPressed: () {
                            final plan = AppController.mainPaywallPlans
                                .firstWhere((p) => p.code == _selectedPlanCode);
                            c.activatePlanAfterVerifiedPayment(plan);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Demo activated ${plan.title}. Production calls NestJS /orders/razorpay & verifies HMAC.',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 5. External Gift Box Code Redemption (Play Store Compliant!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Redeem Gift Box Code',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _giftController,
                              decoration: const InputDecoration(
                                hintText: 'Try BALKADAM-2026-DEMO',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final ok = c.redeemGiftCodeDemo(_giftController.text);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? '🎁 Gift Redeemed! Annual Family Pass unlocked.'
                                        : 'Invalid code. Try BALKADAM-2026-DEMO',
                                  ),
                                ),
                              );
                            },
                            child: const Text('Redeem'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Privacy & Storage: Registrations, Razorpay orders, and default catalogs sync via Server DB. Habit streaks, Golden Stars, game progress, and future Voice Studio recordings remain strictly on your device.',
                style: TextStyle(fontSize: 12, color: WarmPalette.mutedInk),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                label: const Text(
                  'Delete Account & Local Data (DPDP / Play Policy)',
                  style: TextStyle(color: Colors.red),
                ),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Account & Data?'),
                      content: const Text(
                        'This removes your local habits, Golden Stars, child profiles, and cached tokens. Tax invoices remain as required by law.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    await c.resetAndDeleteLocalAccountData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Local account data cleared.'),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
