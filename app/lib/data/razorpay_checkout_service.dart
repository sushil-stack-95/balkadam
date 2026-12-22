/// Abstraction over `razorpay_flutter` so checkout logic stays testable & clean.
/// Replace `_openNativeCheckout` with the official `razorpay_flutter` plugin once live KYC keys are issued.
class RazorpayCheckoutRequest {
  const RazorpayCheckoutRequest({
    required this.key,
    required this.orderId,
    required this.amountPaise,
    required this.description,
    required this.upiMode,
    required this.autoPayRequested,
    this.contact,
    this.email,
  });

  final String key;
  final String orderId;
  final int amountPaise;
  final String description;
  final String upiMode; // 'intent', 'qr', 'collect'
  final bool autoPayRequested;
  final String? contact;
  final String? email;

  Map<String, dynamic> toRazorpayOptions() => {
        'key': key,
        'order_id': orderId,
        'amount': amountPaise,
        'currency': 'INR',
        'name': 'BalKadam',
        'description': description,
        'prefill': {
          if (contact != null) 'contact': contact,
          if (email != null) 'email': email,
        },
        'method': {
          'upi': true,
          'card': true,
          'netbanking': true,
          'wallet': false,
        },
        'upi': {
          'flow': upiMode,
        },
        'theme': {'color': '#F28C28'},
        if (autoPayRequested) 'recurring': 1,
      };
}
