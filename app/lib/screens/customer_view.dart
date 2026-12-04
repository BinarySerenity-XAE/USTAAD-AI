import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/presets.dart';
import '../data/trades_catalog.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_strings.dart';
import '../services/voice_service.dart';
import '../widgets/live_map_card.dart';
import '../widgets/wallet_card.dart';
import '../widgets/warranty_card.dart';

class CustomerView extends StatefulWidget {
  final ApiClient api;
  final VoiceService voice;
  final bool isUrdu;
  final CustomerUser customer;
  final Job? activeJob;
  final DiagnosisResult? diagnosis;
  final ValueChanged<CustomerUser> onCustomerUpdated;
  final void Function(Job job) onJobUpdated;
  final void Function(DiagnosisResult diag) onDiagnosed;

  const CustomerView({
    super.key,
    required this.api,
    required this.voice,
    required this.isUrdu,
    required this.customer,
    required this.activeJob,
    required this.diagnosis,
    required this.onCustomerUpdated,
    required this.onJobUpdated,
    required this.onDiagnosed,
  });

  @override
  State<CustomerView> createState() => _CustomerViewState();
}

class _CustomerViewState extends State<CustomerView> {
  static const _deepGreen = Color(0xFF006B3F);
  static const _lightGreen = Color(0xFF22C55E);
  static const _softMint = Color(0xFFF0FDF4);

  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _offerCtrl = TextEditingController(text: '1200');
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _itemNameCtrl = TextEditingController(text: 'Schneider 32A MCB Breaker');
  final TextEditingController _itemPriceCtrl = TextEditingController(text: '2100');
  final TextEditingController _upsellCtrl = TextEditingController(
    text: 'Baji main coil/valve jala hua hai, 3000 aur lagenge',
  );

  String _selectedCategoryId = 'all';
  String _selectedTrade = '';
  String _selectedTier = 'moderate';
  Uint8List? _localImage;
  List<Karigar> _karigars = [];
  bool _busy = false;
  bool _isListening = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _loadKarigars();
  }

  Future<void> _loadKarigars() async {
    try {
      final list = await widget.api.fetchKarigars(
        trade: _selectedTrade,
        query: _searchCtrl.text.trim(),
      );
      if (mounted) setState(() => _karigars = list);
    } catch (_) {}
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _localImage = bytes);
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await widget.voice.stopListening();
      setState(() => _isListening = false);
      return;
    }
    final started = await widget.voice.startListening(
      isUrdu: widget.isUrdu,
      onResult: (words) {
        if (mounted && words.isNotEmpty) {
          setState(() => _descCtrl.text = words);
        }
      },
    );
    if (mounted) setState(() => _isListening = started);
  }

  Future<void> _runDiagnose() async {
    if (_descCtrl.text.trim().isEmpty) {
      setState(() => _statusMsg = widget.isUrdu
          ? 'براہ کرم مسئلہ بیان کریں یا بول کر لکھیں'
          : 'Please describe the damaged item or use voice input.');
      return;
    }
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final b64 = _localImage != null ? base64Encode(_localImage!) : null;
      final diag = await widget.api.diagnoseFault(
        tradeHint: _selectedTrade,
        description: _descCtrl.text.trim(),
        city: widget.customer.city,
        area: widget.customer.area,
        imageB64: b64,
      );
      widget.onDiagnosed(diag);
      final mid = ((diag.aiMinPkr + diag.aiMaxPkr) / 2).round();
      _offerCtrl.text = mid.toString();
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publishJob() async {
    final diag = widget.diagnosis;
    if (diag == null) return;
    setState(() => _busy = true);
    try {
      final offer = int.tryParse(_offerCtrl.text.trim()) ?? diag.aiMinPkr;
      final b64 = _localImage != null ? base64Encode(_localImage!) : null;
      final job = await widget.api.createJob(
        customer: widget.customer,
        diagnosis: diag,
        serviceTier: _selectedTier,
        city: widget.customer.city,
        area: widget.customer.area,
        description: _descCtrl.text.trim(),
        offerPkr: offer,
        beforeImageB64: b64,
      );
      widget.onJobUpdated(job);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _deepGreen,
            content: Text(widget.isUrdu
                ? 'آپ کا کام میپ اور کاریگر لسٹ میں لائیو ہو گیا ہے ✓'
                : 'Demand pin published live on map & profession feed ✓'),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Could not publish: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showBargainDialog(Job job, Bid bid) async {
    final ctrl = TextEditingController(text: (bid.quotedPkr - 150).clamp(300, 50000).toString());
    final agreed = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Bargain with ${bid.karigarName}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Counter-Offer (PKR)', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _deepGreen),
            onPressed: () => Navigator.pop(context, int.tryParse(ctrl.text.trim())),
            child: const Text('Send Counter'),
          ),
        ],
      ),
    );
    if (agreed == null) return;
    final updated = await widget.api.counterBid(job.id, bid.id, agreed);
    widget.onJobUpdated(updated);
  }

  Future<void> _checkItemsFromInternet() async {
    final job = widget.activeJob;
    if (job == null) return;
    setState(() => _busy = true);
    try {
      final items = [
        {
          'name': _itemNameCtrl.text.trim(),
          'price_pkr': int.tryParse(_itemPriceCtrl.text.trim()) ?? 1500,
        },
        ...job.requestedItems,
      ];
      final res = await widget.api.checkItemsInternet(jobId: job.id, items: items);
      final updated = Job.fromJson(res['job'] as Map<String, dynamic>);
      widget.onJobUpdated(updated);
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Item check failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _auditSampleParchi() async {
    final job = widget.activeJob;
    if (job == null) return;
    setState(() => _busy = true);
    try {
      final data = await rootBundle.load(kKachaParchiAsset);
      final b64 = base64Encode(data.buffer.asUint8List());
      final updated = await widget.api.auditParchi(
        jobId: job.id,
        notes: 'Schneider 32A Breaker 2100, 7/29 Wire 2m 550',
        imageB64: b64,
      );
      widget.onJobUpdated(updated);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _auditUpsell() async {
    final job = widget.activeJob;
    if (job == null) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.api.auditUpsell(
        jobId: job.id,
        claimText: _upsellCtrl.text.trim(),
      );
      widget.onJobUpdated(updated);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyComplete() async {
    final job = widget.activeJob;
    if (job == null) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.api.verifyComplete(jobId: job.id);
      widget.onJobUpdated(updated);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isUrdu);
    final job = widget.activeJob;
    final diag = widget.diagnosis;

    final karigarPins = _karigars
        .map(
          (k) => StaticMapPin(
            id: k.id,
            title: k.name,
            subtitle: '${k.trade.toUpperCase()} • ${k.distanceKm} km away',
            lat: k.lat,
            lng: k.lng,
            badge: '${k.etaMinutes} min',
          ),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_statusMsg != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Text(_statusMsg!, style: const TextStyle(color: Color(0xFF991B1B))),
          ),

        // 1. Customer Wallet Panel (Deposit & Withdraw)
        WalletCard(
          balancePkr: widget.customer.walletBalancePkr,
          isUrdu: widget.isUrdu,
          onTransaction: (action, amount) async {
            final nextBal = await widget.api.walletTransaction(
              role: 'customer',
              userId: widget.customer.id,
              action: action,
              amountPkr: amount,
            );
            widget.onCustomerUpdated(
              CustomerUser(
                id: widget.customer.id,
                name: widget.customer.name,
                phone: widget.customer.phone,
                city: widget.customer.city,
                area: widget.customer.area,
                walletBalancePkr: nextBal,
              ),
            );
          },
        ),

        const SizedBox(height: 14),

        // 2. Live Google Maps Preview with Static Nearby Skilled Person Pins
        LiveMapCard(
          heading: s.t('Nearby Skilled Persons (Google Maps)', 'قریبی کاریگر (گوگل میپس)'),
          subheading: s.t(
            'Tap any static pin to see how near a Karigar is to ${widget.customer.area}',
            'کاریگر کا فاصلہ دیکھنے کے لیے کسی بھی پن پر کلک کریں',
          ),
          pins: karigarPins,
        ),

        const SizedBox(height: 14),

        // 3. Search & Trade Filter
        _sectionCard(
          title: s.t('Search Trades & Verified Karigars', 'کاریگر تلاش کریں'),
          icon: Icons.search,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => _loadKarigars(),
                decoration: InputDecoration(
                  hintText: s.t('Search plumber, electrician, carpenter...', 'پلمبر، الیکٹریشن تلاش کریں...'),
                  prefixIcon: const Icon(Icons.search, color: _deepGreen),
                  filled: true,
                  fillColor: _softMint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFBBF7D0)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _categoryChip('all', s.t('All (46 Trades)', 'تمام (46 ہنر)')),
                    ...kTradeCategories.map((c) => _categoryChip(c.id, c.label(widget.isUrdu))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _tradeChip('', s.t('All', 'سب')),
                    ...(_selectedCategoryId == 'all'
                            ? kAllTradeSkills
                            : kTradeCategories
                                .firstWhere((c) => c.id == _selectedCategoryId, orElse: () => kTradeCategories.first)
                                .skills)
                        .map((sk) => _tradeChip(sk.id, sk.label(widget.isUrdu))),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 4. Snap Photo + Voice/Text Description + Service Tier
        _sectionCard(
          title: s.t('1. Snap Damaged Item & Choose Tier', '1. تصویر لیں اور ٹائر منتخب کریں'),
          icon: Icons.camera_alt_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_camera_outlined, color: _deepGreen),
                  label: Text(_localImage == null
                      ? s.t('Snap / Upload Photo', 'تصویر اپ لوڈ کریں')
                      : s.t('Photo Ready ✓', 'تصویر منسلک ✓')),
                ),
              ),
              if (_localImage != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_localImage!, height: 150, width: double.infinity, fit: BoxFit.cover),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: s.t('Describe fault or tap mic (EN / Urdu)...', 'مسئلہ لکھیں یا مائیک پر بولیں...'),
                  suffixIcon: IconButton(
                    onPressed: _toggleMic,
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? Colors.red : _deepGreen,
                    ),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _tierCard('economy', localizedTierName('economy', widget.isUrdu), s.t('Budget', 'کم قیمت'), Icons.savings_outlined),
                  const SizedBox(width: 8),
                  _tierCard('moderate', localizedTierName('moderate', widget.isUrdu), s.t('Balanced', 'معیاری'), Icons.verified_outlined),
                  const SizedBox(width: 8),
                  _tierCard('master', localizedTierName('master', widget.isUrdu), s.t('Top Rated', 'ماہر استاد'), Icons.workspace_premium),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                  onPressed: _busy ? null : _runDiagnose,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(_busy
                      ? s.t('Inspecting...', 'معائنہ جاری ہے...')
                      : s.t('AI Inspect & Suggest Fair Price', 'اے آئی معائنہ اور مناسب قیمت')),
                ),
              ),
            ],
          ),
        ),

        // 5. Diagnosis + Soft Female Audio Play/Pause + Publish Live
        if (diag != null) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title: s.t('2. Safety Copilot & Publish Pin', '2. حفاظتی ہدایات اور پوسٹ کریں'),
            icon: Icons.warning_amber_rounded,
            accent: diag.dangerLevel == 'HIGH' ? const Color(0xFFDC2626) : _deepGreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: diag.dangerLevel == 'HIGH' ? const Color(0xFFFEF2F2) : _softMint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    diag.dangerAlert,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: diag.dangerLevel == 'HIGH' ? const Color(0xFF991B1B) : _deepGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => widget.voice.play(
                          widget.isUrdu ? diag.urduSummary : '${diag.title}. ${diag.dangerAlert}',
                          isUrdu: widget.isUrdu,
                          onStateChanged: () {
                            if (mounted) setState(() {});
                          },
                        ),
                        icon: const Icon(Icons.play_arrow, color: _deepGreen),
                        label: Text(
                          widget.isUrdu ? 'اردو میں سنیں' : 'Listen (EN)',
                          style: const TextStyle(color: _deepGreen, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      onPressed: () => widget.voice.pauseOrResume(
                        onStateChanged: () {
                          if (mounted) setState(() {});
                        },
                      ),
                      icon: Icon(
                        widget.voice.isPaused ? Icons.play_circle_outline : Icons.pause_circle_outline,
                        color: _deepGreen,
                      ),
                      label: Text(widget.voice.isPaused ? 'Resume' : 'Pause'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...diag.shutoffSteps.asMap().entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('${e.key + 1}. ${e.value}'),
                      ),
                    ),
                const Divider(height: 20),
                Text(
                  'AI Fair Range: PKR ${diag.aiMinPkr} – PKR ${diag.aiMaxPkr}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _deepGreen),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _offerCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: s.t('Suggested Price (PKR)', 'آپ کی قیمت (روپے)'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: _lightGreen, foregroundColor: Colors.white),
                        onPressed: _busy ? null : _publishJob,
                        icon: const Icon(Icons.publish),
                        label: Text(s.t('Publish Pin', 'پوسٹ کریں')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // 6. Active Job Bidding, Chat, Internet Price Verifier, Warranty
        if (job != null) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title: s.t('3. Live Bidding & Bargaining', '3. لائیو بولیاں اور بھاؤ تاؤ'),
            icon: Icons.radar,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...job.bids.map((b) => _bidCard(job, b)),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _sectionCard(
            title: s.t('4. Chat & AI Internet Item Price Check', '4. چیٹ اور انٹرنیٹ سے قیمت کی تصدیق'),
            icon: Icons.travel_explore,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _itemNameCtrl,
                        decoration: InputDecoration(
                          labelText: s.t('Item to Bring', 'سامان کا نام'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _itemPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'PKR',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                    onPressed: _busy ? null : _checkItemsFromInternet,
                    icon: const Icon(Icons.search_outlined),
                    label: Text(s.t('AI Verify Item Prices on Internet', 'انٹرنیٹ سے قیمت چیک کریں')),
                  ),
                ),
                const Divider(height: 20),
                ...job.messages.map(
                  (m) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: m.senderRole == 'customer' ? _softMint : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.senderName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: _deepGreen)),
                        Text(m.originalText),
                        Text('→ ${m.translatedText}', style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatCtrl,
                        decoration: InputDecoration(
                          hintText: s.t('Type message...', 'پیغام لکھیں...'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: _deepGreen),
                      onPressed: () async {
                        if (_chatCtrl.text.trim().isEmpty) return;
                        final txt = _chatCtrl.text.trim();
                        _chatCtrl.clear();
                        final u = await widget.api.sendMessage(
                          jobId: job.id,
                          senderRole: 'customer',
                          senderName: widget.customer.name,
                          text: txt,
                        );
                        widget.onJobUpdated(u);
                      },
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _sectionCard(
            title: s.t('5. Anti-Upsell & Kacha Parchi Auditor', '5. کچا پرچی اور اوورچارج آڈٹ'),
            icon: Icons.receipt_long,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _upsellCtrl,
                  decoration: InputDecoration(
                    labelText: s.t('Extra Charge Claim', 'اضافی چارج کا دعویٰ'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _auditUpsell,
                        icon: const Icon(Icons.shield_outlined, color: _deepGreen),
                        label: const Text('Verify Upsell'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _busy ? null : _auditSampleParchi,
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Audit Kacha Parchi'),
                      ),
                    ),
                  ],
                ),
                if (job.audits.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...job.audits.map(
                    (a) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: a.flaggedOverchargePkr > 0 ? const Color(0xFFFEF2F2) : _softMint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: a.flaggedOverchargePkr > 0 ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${a.auditType.toUpperCase()} • ${a.verdict}'
                            '${a.flaggedOverchargePkr > 0 ? " (Flagged PKR ${a.flaggedOverchargePkr})" : ""}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(a.summary, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          _sectionCard(
            title: s.t('6. Completion & 7-Day Warranty', '6. تصدیق اور 7 دن کی وارنٹی'),
            icon: Icons.verified,
            child: job.warranty != null
                ? WarrantyCardWidget(warranty: job.warranty!)
                : SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                      onPressed: _busy ? null : _verifyComplete,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(s.t('Verify Repair & Issue 7-Day Warranty', 'تصدیق کریں اور وارنٹی حاصل کریں')),
                    ),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _tierCard(String value, String title, String sub, IconData icon) {
    final selected = _selectedTier == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedTier = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFDCFCE7) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _deepGreen : const Color(0xFFCBD5E1),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? _deepGreen : const Color(0xFF64748B), size: 20),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: selected ? _deepGreen : const Color(0xFF0F172A),
                ),
              ),
              Text(sub, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryChip(String value, String label) {
    final selected = _selectedCategoryId == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: selected,
        selectedColor: _deepGreen,
        labelStyle: TextStyle(color: selected ? Colors.white : _deepGreen, fontWeight: FontWeight.bold),
        onSelected: (_) {
          setState(() {
            _selectedCategoryId = value;
            _selectedTrade = '';
          });
          _loadKarigars();
        },
      ),
    );
  }

  Widget _tradeChip(String value, String label) {
    final selected = _selectedTrade == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: const Color(0xFFDCFCE7),
        onSelected: (_) {
          setState(() => _selectedTrade = value);
          _loadKarigars();
        },
      ),
    );
  }

  Widget _bidCard(Job job, Bid b) {
    final isAccepted = b.status == 'accepted';
    final isDeclined = b.status == 'declined';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isAccepted ? _softMint : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAccepted ? _lightGreen : const Color(0xFFBBF7D0),
          width: isAccepted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${b.karigarName} (${b.tier.toUpperCase()})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              if (b.badge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    b.badge,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _deepGreen),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'PKR ${b.quotedPkr} • ${b.etaMinutes} min (${b.distanceKm} km) • ★ ${b.rating}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: _deepGreen, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(b.noteEnglish, style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
          if (!isAccepted && !isDeclined && job.status == 'bidding') ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                  onPressed: () async {
                    final u = await widget.api.acceptBid(job.id, b.id);
                    widget.onJobUpdated(u);
                  },
                  child: const Text('Accept'),
                ),
                OutlinedButton(
                  onPressed: () => _showBargainDialog(job, b),
                  child: const Text('Bargain'),
                ),
                TextButton(
                  onPressed: () async {
                    final u = await widget.api.declineBid(job.id, b.id);
                    widget.onJobUpdated(u);
                  },
                  child: const Text('Decline', style: TextStyle(color: Color(0xFFDC2626))),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Color accent = _deepGreen,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
