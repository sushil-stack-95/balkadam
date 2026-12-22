import 'dart:convert';
import 'package:http/http.dart' as http;

/// REST API client for BalKadam NestJS backend (v1).
/// Pass `--dart-define=API_BASE_URL=https://api.yourdomain.com` in production builds.
class BharatSanskarApiClient {
  BharatSanskarApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'API_BASE_URL',
                  defaultValue: 'https://balkadam.vibears.in',
                ))
            .replaceAll(RegExp(r'/$'), ''),
        _client = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Map<String, String> _headers([String? bearer]) => {
        'Content-Type': 'application/json',
        if (bearer != null && bearer.isNotEmpty) 'Authorization': 'Bearer $bearer',
      };

  Future<Map<String, dynamic>> requestOtp(String target) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/api/v1/auth/otp/request'),
      headers: _headers(),
      body: jsonEncode({'target': target}),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String target,
    required String code,
    required bool dpdpConsentAccepted,
    String dpdpConsentVersion = '1.0',
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/api/v1/auth/otp/verify'),
      headers: _headers(),
      body: jsonEncode({
        'target': target,
        'code': code,
        'dpdpConsentAccepted': dpdpConsentAccepted,
        'dpdpConsentVersion': dpdpConsentVersion,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> getCatalogManifest() async {
    final res = await _client.get(
      Uri.parse('$baseUrl/api/v1/catalog/manifest'),
      headers: _headers(),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> createRazorpayOrder({
    required String authToken,
    required String planCode,
    String billingChannel = 'play_alt_billing',
    bool autoPayRequested = false,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/api/v1/orders/razorpay'),
      headers: _headers(authToken),
      body: jsonEncode({
        'planCode': planCode,
        'billingChannel': billingChannel,
        'autoPayRequested': autoPayRequested,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> verifyRazorpayPayment({
    required String authToken,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String method = 'upi',
    String upiFlow = 'intent',
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/api/v1/payments/razorpay/verify'),
      headers: _headers(authToken),
      body: jsonEncode({
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
        'method': method,
        'upiFlow': upiFlow,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> redeemGiftCode({
    required String authToken,
    required String code,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/api/v1/gifts/redeem'),
      headers: _headers(authToken),
      body: jsonEncode({'code': code}),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> getOrderInvoice({
    required String authToken,
    required String orderId,
  }) async {
    final res = await _client.get(
      Uri.parse('$baseUrl/api/v1/orders/$orderId/invoice'),
      headers: _headers(authToken),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> deleteAccount(String authToken) async {
    final res = await _client.delete(
      Uri.parse('$baseUrl/api/v1/account'),
      headers: _headers(authToken),
    );
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    final body = res.body.isNotEmpty
        ? (jsonDecode(res.body) as Map<String, dynamic>)
        : <String, dynamic>{};
    if (res.statusCode >= 400) {
      throw ApiException(res.statusCode, (body['message'] ?? 'Request failed').toString());
    }
    return body;
  }

  void dispose() => _client.close();
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
