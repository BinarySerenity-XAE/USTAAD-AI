import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

class HealthStatus {
  final bool online;
  final bool geminiConnected;

  const HealthStatus({required this.online, required this.geminiConnected});
}

class ApiClient {
  String baseUrl;

  ApiClient({String? initialBaseUrl})
      : baseUrl = initialBaseUrl ?? _defaultBaseUrl();

  static const String _envBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String _defaultBaseUrl() {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://127.0.0.1:8000';
    return 'http://10.0.2.2:8000';
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final parsed = Uri.parse('$baseUrl$path');
    return query == null ? parsed : parsed.replace(queryParameters: query);
  }

  Future<HealthStatus> checkHealthStatus() async {
    try {
      final res = await http.get(_uri('/api/health')).timeout(const Duration(seconds: 3));
      if (res.statusCode != 200) {
        return const HealthStatus(online: false, geminiConnected: false);
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return HealthStatus(
        online: true,
        geminiConnected: data['gemini_connected'] == true,
      );
    } catch (_) {
      return const HealthStatus(online: false, geminiConnected: false);
    }
  }

  // --- Separate Customer Auth ---
  Future<CustomerUser> registerCustomer({
    required String name,
    required String phone,
    required String password,
    required String city,
    required String area,
  }) async {
    final res = await http.post(
      _uri('/api/auth/customer/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'phone': phone,
        'password': password,
        'city': city,
        'area': area,
      }),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Registration failed');
    }
    return CustomerUser.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<CustomerUser> loginCustomer({
    required String phone,
    required String password,
  }) async {
    final res = await http.post(
      _uri('/api/auth/customer/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Login failed');
    }
    return CustomerUser.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // --- Separate Skilled Person (Karigar) Auth ---
  Future<Karigar> registerKarigar({
    required String name,
    required String phone,
    required String password,
    required String trade,
    required String tier,
    required String city,
    required String area,
    required List<String> skills,
  }) async {
    final res = await http.post(
      _uri('/api/auth/karigar/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'phone': phone,
        'password': password,
        'trade': trade,
        'tier': tier,
        'city': city,
        'area': area,
        'skills': skills,
      }),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Registration failed');
    }
    return Karigar.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Karigar> loginKarigarAuth({
    required String phone,
    required String password,
  }) async {
    final res = await http.post(
      _uri('/api/auth/karigar/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Login failed');
    }
    return Karigar.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<CustomerUser?> fetchSyncedCustomer(String userId) async {
    try {
      final res = await http
          .get(_uri('/api/auth/profile/customer/$userId'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        return CustomerUser.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<Karigar?> fetchSyncedKarigar(String userId) async {
    try {
      final res = await http
          .get(_uri('/api/auth/profile/karigar/$userId'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        return Karigar.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<Karigar>> fetchKarigars({
    String trade = '',
    String tier = '',
    String query = '',
  }) async {
    final res = await http.get(_uri('/api/karigars', {
      if (trade.isNotEmpty) 'trade': trade,
      if (tier.isNotEmpty) 'tier': tier,
      if (query.isNotEmpty) 'q': query,
    }));
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.whereType<Map<String, dynamic>>().map(Karigar.fromJson).toList();
  }

  Future<bool> toggleKarigarOnline(String karigarId) async {
    final res = await http.post(_uri('/api/karigars/$karigarId/toggle-online'));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['is_online'] == true;
  }

  Future<Karigar> updateKarigarProfile({
    required String karigarId,
    List<String>? skills,
    String? tier,
  }) async {
    final res = await http.patch(
      _uri('/api/karigars/$karigarId/profile'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'skills': ?skills,
        'tier': ?tier,
      }),
    );
    return Karigar.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<int> walletTransaction({
    required String role,
    required String userId,
    required String action,
    required int amountPkr,
  }) async {
    final res = await http.post(
      _uri('/api/wallet/$role/$userId/transaction'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'action': action, 'amount_pkr': amountPkr}),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Transaction failed');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['wallet_balance_pkr'] as num).toInt();
  }

  Future<int> redeemCoins({
    required String karigarId,
    required int costCoins,
    required String rewardName,
  }) async {
    final res = await http.post(
      _uri('/api/karigars/$karigarId/redeem-coins'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'cost_coins': costCoins, 'reward_name': rewardName}),
    );
    if (res.statusCode >= 400) {
      throw Exception(jsonDecode(res.body)['detail'] ?? 'Redeem failed');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['coins'] as num).toInt();
  }

  Future<DiagnosisResult> diagnoseFault({
    required String tradeHint,
    required String description,
    required String city,
    required String area,
    String? imageB64,
  }) async {
    final res = await http.post(
      _uri('/api/agent/diagnose'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'trade_hint': tradeHint,
        'description': description,
        'city': city,
        'area': area,
        'image_b64': imageB64,
      }),
    );
    return DiagnosisResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> createJob({
    required CustomerUser customer,
    required DiagnosisResult diagnosis,
    required String serviceTier,
    required String city,
    required String area,
    required String description,
    required int offerPkr,
    String? beforeImageB64,
  }) async {
    final res = await http.post(
      _uri('/api/jobs'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'customer_id': customer.id,
        'customer_name': customer.name,
        'title': diagnosis.title,
        'trade': diagnosis.trade,
        'service_tier': serviceTier,
        'city': city,
        'area': area,
        'description': description,
        'customer_offer_pkr': offerPkr,
        'ai_min_pkr': diagnosis.aiMinPkr,
        'ai_max_pkr': diagnosis.aiMaxPkr,
        'danger_level': diagnosis.dangerLevel,
        'danger_alert': diagnosis.dangerAlert,
        'shutoff_steps': diagnosis.shutoffSteps,
        'required_tools': diagnosis.requiredTools,
        'before_image_b64': beforeImageB64,
      }),
    );
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<Job>> fetchJobs({String trade = '', String tier = ''}) async {
    final res = await http.get(_uri('/api/jobs', {
      if (trade.isNotEmpty) 'trade': trade,
      if (tier.isNotEmpty) 'tier': tier,
    }));
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.whereType<Map<String, dynamic>>().map(Job.fromJson).toList();
  }

  Future<Job> getJob(String jobId) async {
    final res = await http.get(_uri('/api/jobs/$jobId'));
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> submitVoiceBid({
    required String jobId,
    required String karigarId,
    required String transcript,
    int? quotedPkr,
    int? etaMinutes,
    bool bringsParts = true,
    List<Map<String, dynamic>> itemsToBring = const [],
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/bids'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'karigar_id': karigarId,
        'transcript_or_text': transcript,
        'quoted_pkr': quotedPkr,
        'eta_minutes': etaMinutes,
        'brings_parts': bringsParts,
        'items_to_bring': itemsToBring,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Job.fromJson(data['job'] as Map<String, dynamic>);
  }

  Future<Job> counterBid(String jobId, String bidId, int counterPkr) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/bids/$bidId/counter'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'counter_pkr': counterPkr}),
    );
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> acceptBid(String jobId, String bidId) async {
    final res = await http.post(_uri('/api/jobs/$jobId/bids/$bidId/accept'));
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> declineBid(String jobId, String bidId) async {
    final res = await http.post(_uri('/api/jobs/$jobId/bids/$bidId/decline'));
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> updateProgress(String jobId, double progress) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/progress'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'progress': progress}),
    );
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> updateJobStatus(String jobId, String status) async {
    final res = await http.post(_uri('/api/jobs/$jobId/status/$status'));
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Job> sendMessage({
    required String jobId,
    required String senderRole,
    required String senderName,
    required String text,
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/messages'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'sender_role': senderRole,
        'sender_name': senderName,
        'text': text,
      }),
    );
    return Job.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> checkItemsInternet({
    required String jobId,
    required List<Map<String, dynamic>> items,
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/check-items'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'items': items}),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Job> auditParchi({
    required String jobId,
    required String notes,
    String? imageB64,
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/audit-parchi'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'notes': notes,
        'image_b64': imageB64,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Job.fromJson(data['job'] as Map<String, dynamic>);
  }

  Future<Job> auditUpsell({
    required String jobId,
    required String claimText,
    String? imageB64,
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/audit-upsell'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'claim_text': claimText,
        'image_b64': imageB64,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Job.fromJson(data['job'] as Map<String, dynamic>);
  }

  Future<Job> verifyComplete({
    required String jobId,
    String? afterImageB64,
  }) async {
    final res = await http.post(
      _uri('/api/jobs/$jobId/verify-complete'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'after_image_b64': afterImageB64,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Job.fromJson(data['job'] as Map<String, dynamic>);
  }
}
