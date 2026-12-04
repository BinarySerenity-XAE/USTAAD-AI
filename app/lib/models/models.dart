class TraceStep {
  final String step;
  final int latencyMs;
  final String detail;

  const TraceStep({
    required this.step,
    required this.latencyMs,
    required this.detail,
  });

  factory TraceStep.fromJson(Map<String, dynamic> json) => TraceStep(
        step: json['step']?.toString() ?? '',
        latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 0,
        detail: json['detail']?.toString() ?? '',
      );
}

class CustomerUser {
  final String id;
  final String name;
  final String phone;
  final String city;
  final String area;
  final int walletBalancePkr;

  const CustomerUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.area,
    this.walletBalancePkr = 5000,
  });

  factory CustomerUser.fromJson(Map<String, dynamic> json) => CustomerUser(
        id: json['id']?.toString() ?? 'c-demo',
        name: json['name']?.toString() ?? 'Customer',
        phone: json['phone']?.toString() ?? '',
        city: json['city']?.toString() ?? 'Lahore',
        area: json['area']?.toString() ?? 'Gulberg III',
        walletBalancePkr: (json['wallet_balance_pkr'] as num?)?.toInt() ?? 5000,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'city': city,
        'area': area,
        'wallet_balance_pkr': walletBalancePkr,
      };
}

class Karigar {
  final String id;
  final String name;
  final String urduName;
  final String trade;
  final String tier; // economy | moderate | master
  final List<String> skills;
  final String city;
  final String area;
  final String phone;
  final double rating;
  final int verifiedFixes;
  final bool hasSpareParts;
  final bool isOnline;
  final double distanceKm;
  final int etaMinutes;
  final double lat;
  final double lng;
  final int walletBalancePkr;
  final int coins;
  final List<Map<String, dynamic>> portfolio;

  const Karigar({
    required this.id,
    required this.name,
    required this.urduName,
    required this.trade,
    required this.tier,
    required this.skills,
    required this.city,
    required this.area,
    required this.phone,
    required this.rating,
    required this.verifiedFixes,
    required this.hasSpareParts,
    required this.isOnline,
    required this.distanceKm,
    required this.etaMinutes,
    required this.lat,
    required this.lng,
    this.walletBalancePkr = 3500,
    this.coins = 150,
    required this.portfolio,
  });

  factory Karigar.fromJson(Map<String, dynamic> json) => Karigar(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        urduName: json['urdu_name']?.toString() ?? '',
        trade: json['trade']?.toString() ?? 'plumbing',
        tier: json['tier']?.toString() ?? 'moderate',
        skills: (json['skills'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        city: json['city']?.toString() ?? '',
        area: json['area']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
        verifiedFixes: (json['verified_fixes'] as num?)?.toInt() ?? 0,
        hasSpareParts: json['has_spare_parts'] == true,
        isOnline: json['is_online'] == true,
        distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 2.0,
        etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 15,
        lat: (json['lat'] as num?)?.toDouble() ?? 31.5204,
        lng: (json['lng'] as num?)?.toDouble() ?? 74.3587,
        walletBalancePkr: (json['wallet_balance_pkr'] as num?)?.toInt() ?? 3500,
        coins: (json['coins'] as num?)?.toInt() ?? 150,
        portfolio: (json['portfolio'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'urdu_name': urduName,
        'trade': trade,
        'tier': tier,
        'skills': skills,
        'city': city,
        'area': area,
        'phone': phone,
        'rating': rating,
        'verified_fixes': verifiedFixes,
        'has_spare_parts': hasSpareParts,
        'is_online': isOnline,
        'distance_km': distanceKm,
        'eta_minutes': etaMinutes,
        'lat': lat,
        'lng': lng,
        'wallet_balance_pkr': walletBalancePkr,
        'coins': coins,
        'portfolio': portfolio,
      };
}

class Bid {
  final String id;
  final String jobId;
  final String karigarId;
  final String karigarName;
  final String trade;
  final String tier;
  final int quotedPkr;
  final int? counterOfferPkr;
  final int etaMinutes;
  final double distanceKm;
  final bool bringsParts;
  final List<Map<String, dynamic>> itemsToBring;
  final double rating;
  final int verifiedFixes;
  final String noteUrdu;
  final String noteEnglish;
  final String badge;
  final String status;

  const Bid({
    required this.id,
    required this.jobId,
    required this.karigarId,
    required this.karigarName,
    required this.trade,
    required this.tier,
    required this.quotedPkr,
    this.counterOfferPkr,
    required this.etaMinutes,
    required this.distanceKm,
    required this.bringsParts,
    required this.itemsToBring,
    required this.rating,
    required this.verifiedFixes,
    required this.noteUrdu,
    required this.noteEnglish,
    required this.badge,
    required this.status,
  });

  factory Bid.fromJson(Map<String, dynamic> json) => Bid(
        id: json['id']?.toString() ?? '',
        jobId: json['job_id']?.toString() ?? '',
        karigarId: json['karigar_id']?.toString() ?? '',
        karigarName: json['karigar_name']?.toString() ?? '',
        trade: json['trade']?.toString() ?? '',
        tier: json['tier']?.toString() ?? 'moderate',
        quotedPkr: (json['quoted_pkr'] as num?)?.toInt() ?? 0,
        counterOfferPkr: (json['counter_offer_pkr'] as num?)?.toInt(),
        etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 15,
        distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 2.0,
        bringsParts: json['brings_parts'] == true,
        itemsToBring: (json['items_to_bring'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList(),
        rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
        verifiedFixes: (json['verified_fixes'] as num?)?.toInt() ?? 0,
        noteUrdu: json['note_urdu']?.toString() ?? '',
        noteEnglish: json['note_english']?.toString() ?? '',
        badge: json['badge']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
      );
}

class ChatMessage {
  final String id;
  final String senderRole;
  final String senderName;
  final String originalText;
  final String translatedText;
  final String language;

  const ChatMessage({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.originalText,
    required this.translatedText,
    required this.language,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id']?.toString() ?? '',
        senderRole: json['sender_role']?.toString() ?? 'customer',
        senderName: json['sender_name']?.toString() ?? '',
        originalText: json['original_text']?.toString() ?? '',
        translatedText: json['translated_text']?.toString() ?? '',
        language: json['language']?.toString() ?? 'en',
      );
}

class AuditLog {
  final String id;
  final String auditType;
  final String summary;
  final String verdict;
  final int flaggedOverchargePkr;
  final Map<String, dynamic> details;

  const AuditLog({
    required this.id,
    required this.auditType,
    required this.summary,
    required this.verdict,
    required this.flaggedOverchargePkr,
    required this.details,
  });

  factory AuditLog.fromJson(Map<String, dynamic> json) => AuditLog(
        id: json['id']?.toString() ?? '',
        auditType: json['audit_type']?.toString() ?? '',
        summary: json['summary']?.toString() ?? '',
        verdict: json['verdict']?.toString() ?? '',
        flaggedOverchargePkr: (json['flagged_overcharge_pkr'] as num?)?.toInt() ?? 0,
        details: (json['details'] as Map<String, dynamic>?) ?? {},
      );
}

class WarrantyCard {
  final String warrantyId;
  final String jobTitle;
  final String trade;
  final String validUntil;
  final double qualityScore;
  final String notes;
  final bool verified;

  const WarrantyCard({
    required this.warrantyId,
    required this.jobTitle,
    required this.trade,
    required this.validUntil,
    required this.qualityScore,
    required this.notes,
    required this.verified,
  });

  factory WarrantyCard.fromJson(Map<String, dynamic> json) => WarrantyCard(
        warrantyId: json['warranty_id']?.toString() ?? '',
        jobTitle: json['job_title']?.toString() ?? '',
        trade: json['trade']?.toString() ?? '',
        validUntil: json['valid_until']?.toString() ?? '',
        qualityScore: (json['quality_score'] as num?)?.toDouble() ?? 9.0,
        notes: json['notes']?.toString() ?? '',
        verified: json['verified'] == true,
      );
}

class Job {
  final String id;
  final String customerId;
  final String customerName;
  final String title;
  final String trade;
  final String serviceTier;
  final String city;
  final String area;
  final String description;
  final int customerOfferPkr;
  final int aiMinPkr;
  final int aiMaxPkr;
  final String dangerLevel;
  final String dangerAlert;
  final List<String> shutoffSteps;
  final List<String> requiredTools;
  final List<Map<String, dynamic>> requestedItems;
  final String status;
  final String? acceptedBidId;
  final String? acceptedKarigarId;
  final double karigarProgress;
  final double customerLat;
  final double customerLng;
  final double karigarLat;
  final double karigarLng;
  final String? beforeImageB64;
  final String? afterImageB64;
  final WarrantyCard? warranty;
  final List<Bid> bids;
  final List<ChatMessage> messages;
  final List<AuditLog> audits;

  const Job({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.title,
    required this.trade,
    required this.serviceTier,
    required this.city,
    required this.area,
    required this.description,
    required this.customerOfferPkr,
    required this.aiMinPkr,
    required this.aiMaxPkr,
    required this.dangerLevel,
    required this.dangerAlert,
    required this.shutoffSteps,
    required this.requiredTools,
    required this.requestedItems,
    required this.status,
    this.acceptedBidId,
    this.acceptedKarigarId,
    required this.karigarProgress,
    required this.customerLat,
    required this.customerLng,
    required this.karigarLat,
    required this.karigarLng,
    this.beforeImageB64,
    this.afterImageB64,
    this.warranty,
    required this.bids,
    required this.messages,
    required this.audits,
  });

  factory Job.fromJson(Map<String, dynamic> json) => Job(
        id: json['id']?.toString() ?? '',
        customerId: json['customer_id']?.toString() ?? 'c-demo',
        customerName: json['customer_name']?.toString() ?? 'Customer',
        title: json['title']?.toString() ?? '',
        trade: json['trade']?.toString() ?? 'plumbing',
        serviceTier: json['service_tier']?.toString() ?? 'moderate',
        city: json['city']?.toString() ?? '',
        area: json['area']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        customerOfferPkr: (json['customer_offer_pkr'] as num?)?.toInt() ?? 1000,
        aiMinPkr: (json['ai_min_pkr'] as num?)?.toInt() ?? 800,
        aiMaxPkr: (json['ai_max_pkr'] as num?)?.toInt() ?? 1500,
        dangerLevel: json['danger_level']?.toString() ?? 'MEDIUM',
        dangerAlert: json['danger_alert']?.toString() ?? '',
        shutoffSteps: (json['shutoff_steps'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        requiredTools: (json['required_tools'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        requestedItems: (json['requested_items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList(),
        status: json['status']?.toString() ?? 'bidding',
        acceptedBidId: json['accepted_bid_id']?.toString(),
        acceptedKarigarId: json['accepted_karigar_id']?.toString(),
        karigarProgress: (json['karigar_progress'] as num?)?.toDouble() ?? 0.0,
        customerLat: (json['customer_lat'] as num?)?.toDouble() ?? 31.5105,
        customerLng: (json['customer_lng'] as num?)?.toDouble() ?? 74.3441,
        karigarLat: (json['karigar_lat'] as num?)?.toDouble() ?? 31.5240,
        karigarLng: (json['karigar_lng'] as num?)?.toDouble() ?? 74.3610,
        beforeImageB64: json['before_image_b64']?.toString(),
        afterImageB64: json['after_image_b64']?.toString(),
        warranty: json['warranty'] != null
            ? WarrantyCard.fromJson(json['warranty'] as Map<String, dynamic>)
            : null,
        bids: (json['bids'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(Bid.fromJson)
            .toList(),
        messages: (json['messages'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson)
            .toList(),
        audits: (json['audits'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AuditLog.fromJson)
            .toList(),
      );
}

class DiagnosisResult {
  final String title;
  final String trade;
  final String dangerLevel;
  final String dangerAlert;
  final List<String> shutoffSteps;
  final List<String> requiredTools;
  final int aiMinPkr;
  final int aiMaxPkr;
  final String urduSummary;
  final double confidence;
  final String mode;
  final List<TraceStep> trace;

  const DiagnosisResult({
    required this.title,
    required this.trade,
    required this.dangerLevel,
    required this.dangerAlert,
    required this.shutoffSteps,
    required this.requiredTools,
    required this.aiMinPkr,
    required this.aiMaxPkr,
    required this.urduSummary,
    required this.confidence,
    required this.mode,
    required this.trace,
  });

  factory DiagnosisResult.fromJson(Map<String, dynamic> json) => DiagnosisResult(
        title: json['title']?.toString() ?? 'Fault Diagnosis',
        trade: json['trade']?.toString() ?? 'plumbing',
        dangerLevel: json['danger_level']?.toString() ?? 'MEDIUM',
        dangerAlert: json['danger_alert']?.toString() ?? '',
        shutoffSteps: (json['shutoff_steps'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        requiredTools: (json['required_tools'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        aiMinPkr: (json['ai_min_pkr'] as num?)?.toInt() ?? 800,
        aiMaxPkr: (json['ai_max_pkr'] as num?)?.toInt() ?? 1500,
        urduSummary: json['urdu_summary']?.toString() ?? '',
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
        mode: json['mode']?.toString() ?? 'demo_grounded',
        trace: (json['trace'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(TraceStep.fromJson)
            .toList(),
      );
}
