import 'dart:math';
import 'package:flutter/material.dart';

/// Stronger Parental Gate (v2.0): randomized two-digit addition so 5-6 yr olds cannot bypass it.
Future<bool> showParentalGateDialog(
  BuildContext context, {
  String reason = 'Parents Only',
}) async {
  final rand = Random();
  final a = 14 + rand.nextInt(25);
  final b = 12 + rand.nextInt(24);
  final answer = a + b;
  final controller = TextEditingController();
  String? errorText;

  final passed = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.lock_outline, color: Color(0xFFF28C28)),
                const SizedBox(width: 8),
                Expanded(child: Text(reason)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ask Mummy or Papa to solve this:',
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                Text(
                  '$a + $b = ?',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Enter answer',
                    errorText: errorText,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (int.tryParse(controller.text.trim()) == answer) {
                    Navigator.of(ctx).pop(true);
                  } else {
                    setState(() => errorText = 'Try again');
                  }
                },
                child: const Text('Unlock'),
              ),
            ],
          );
        },
      );
    },
  );
  controller.dispose();
  return passed ?? false;
}
