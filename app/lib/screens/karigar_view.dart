import 'package:flutter/material.dart';

import '../data/trades_catalog.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_strings.dart';
import '../services/voice_service.dart';
import '../widgets/live_map_card.dart';
import '../widgets/wallet_card.dart';

class KarigarView extends StatefulWidget {
  final ApiClient api;
  final VoiceService voice;
  final bool isUrdu;
  final int activeMenuIndex;
  final Karigar karigar;
  final ValueChanged<Karigar> onKarigarUpdated;
  final void Function(Job job) onJobUpdated;

  const KarigarView({
    super.key,
    required this.api,
    required this.voice,
    required this.isUrdu,
    required this.activeMenuIndex,
    required this.karigar,
    required this.onKarigarUpdated,
    required this.onJobUpdated,
  });

  @override
  State<KarigarView> createState() => _KarigarViewState();
}

class _KarigarViewState extends State<KarigarView> {
  static const _deepGreen = Color(0xFF006B3F);
  static const _lightGreen = Color(0xFF22C55E);
  static const _softMint = Color(0xFFF0FDF4);

  late bool _isOnline;
  late String _tier;
  late List<String> _skills;
  late int _walletBalance;
  late int _coins;
  String _selectedCategoryId = kTradeCategories.first.id;

  List<Job> _liveJobs = [];
  bool _isListening = false;
  bool _busy = false;
  bool _bringsParts = true;

  final TextEditingController _voiceBidCtrl = TextEditingController(
    text: 'Main 15 minute mein aa raha hoon, 1200 rupay loon ga, saman sath laoon ga',
  );
  final TextEditingController _bargainPriceCtrl = TextEditingController(text: '1200');
  final TextEditingController _chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
    _loadLiveJobs();
  }

  @override
  void didUpdateWidget(covariant KarigarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.karigar.id != widget.karigar.id) {
      _syncFromWidget();
      _loadLiveJobs();
    }
  }

  void _syncFromWidget() {
    _isOnline = widget.karigar.isOnline;
    _tier = widget.karigar.tier;
    _skills = widget.karigar.skills.take(2).toList();
    _walletBalance = widget.karigar.walletBalancePkr;
    _coins = widget.karigar.coins;
  }

  Future<void> _loadLiveJobs() async {
    try {
      // Load all live jobs when online; prioritize profession match first
      final allJobs = await widget.api.fetchJobs();
      allJobs.sort((a, b) {
        final am = a.trade == widget.karigar.trade ? 0 : 1;
        final bm = b.trade == widget.karigar.trade ? 0 : 1;
        return am.compareTo(bm);
      });
      if (mounted) setState(() => _liveJobs = allJobs);
    } catch (_) {}
  }

  Future<void> _saveProfile({List<String>? skills, String? tier}) async {
    setState(() => _busy = true);
    try {
      final updated = await widget.api.updateKarigarProfile(
        karigarId: widget.karigar.id,
        skills: skills,
        tier: tier,
      );
      widget.onKarigarUpdated(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _deepGreen,
            content: Text(widget.isUrdu ? 'پروفائل محفوظ ہو گئی ✓' : 'Profile updated ✓'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playJobAudio(Job job, {required bool inUrdu}) async {
    final text = inUrdu
        ? 'نیا کام: ${job.title}، علاقہ ${job.area} ${job.city}۔ کسٹمر کی پیشکش ${job.customerOfferPkr} روپے ہے۔'
        : 'New job demand: ${job.title} in ${job.area}, ${job.city}. Customer offer is PKR ${job.customerOfferPkr}.';
    await widget.voice.play(
      text,
      isUrdu: inUrdu,
      onStateChanged: () {
        if (mounted) setState(() {});
      },
    );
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
          setState(() => _voiceBidCtrl.text = words);
        }
      },
    );
    if (mounted) setState(() => _isListening = started);
  }

  Future<void> _submitBargainBid(Job job) async {
    setState(() => _busy = true);
    try {
      final price = int.tryParse(_bargainPriceCtrl.text.trim());
      final updated = await widget.api.submitVoiceBid(
        jobId: job.id,
        karigarId: widget.karigar.id,
        transcript: _voiceBidCtrl.text.trim(),
        quotedPkr: price,
        bringsParts: _bringsParts,
      );
      widget.onJobUpdated(updated);
      await _loadLiveJobs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _deepGreen,
            content: Text(widget.isUrdu ? 'آپ کی بولی بھیج دی گئی ہے ✓' : 'Bargain bid sent live ✓'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isUrdu);
    final k = widget.karigar;

    // Static Customer Demand Pins for Google Map (no real-time lag)
    final demandPins = _liveJobs
        .map(
          (j) => StaticMapPin(
            id: j.id,
            title: j.title,
            subtitle: '${j.area}, ${j.city}',
            lat: j.customerLat,
            lng: j.customerLng,
            badge: 'PKR ${j.customerOfferPkr}',
          ),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Clean Karigar Header Card (NO empty white boxes!)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_deepGreen, Color(0xFF15803D)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFBBF7D0),
                    child: Icon(Icons.engineering, color: _deepGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        Text(
                          '${k.trade.toUpperCase()} • ${_tier.toUpperCase()} • ${k.area}, ${k.city}',
                          style: const TextStyle(color: Color(0xFFDCFCE7), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isOnline,
                    activeThumbColor: const Color(0xFFBBF7D0),
                    onChanged: (_) async {
                      final next = await widget.api.toggleKarigarOnline(k.id);
                      if (mounted) setState(() => _isOnline = next);
                      if (next) await _loadLiveJobs();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Clean custom status & skill pills (solid colors, zero white-box artifacts)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _isOnline ? _lightGreen : const Color(0xFF475569),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _isOnline
                          ? s.t('ONLINE • Live Demands Active', 'آن لائن • لائیو کام دستیاب ہیں')
                          : s.t('OFFLINE', 'آف لائن'),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  ..._skills.take(2).map(
                        (skill) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF166534),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Text(
                            localizedSkillName(skill, widget.isUrdu),
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // TAB 2: Wallet & Ustaad Coins Rewards
        if (widget.activeMenuIndex == 2) ...[
          WalletCard(
            balancePkr: _walletBalance,
            coins: _coins,
            isUrdu: widget.isUrdu,
            onTransaction: (action, amount) async {
              final next = await widget.api.walletTransaction(
                role: 'karigar',
                userId: k.id,
                action: action,
                amountPkr: amount,
              );
              if (mounted) setState(() => _walletBalance = next);
            },
            onRedeemReward: (cost, reward) async {
              final nextCoins = await widget.api.redeemCoins(
                karigarId: k.id,
                costCoins: cost,
                rewardName: reward,
              );
              if (context.mounted) {
                setState(() => _coins = nextCoins);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: _deepGreen,
                    content: Text('Unlocked reward: $reward!'),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 14),
        ],

        // TAB 1: Manage Skills (Max 2 per CNIC) & Change Tier — Fully Bilingual EN/UR
        if (widget.activeMenuIndex == 1) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('Change Your Service Tier', 'اپنا سروس ٹائر تبدیل کریں'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _deepGreen),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: _deepGreen,
                    selectedForegroundColor: Colors.white,
                    backgroundColor: _softMint,
                  ),
                  segments: [
                    ButtonSegment(value: 'economy', label: Text(localizedTierName('economy', widget.isUrdu))),
                    ButtonSegment(value: 'moderate', label: Text(localizedTierName('moderate', widget.isUrdu))),
                    ButtonSegment(value: 'master', label: Text(localizedTierName('master', widget.isUrdu))),
                  ],
                  selected: {_tier},
                  onSelectionChanged: (sel) {
                    setState(() => _tier = sel.first);
                    _saveProfile(tier: _tier);
                  },
                ),
                const Divider(height: 24),
                Text(
                  s.t(
                    'Select Skills (${_skills.length}/2 Max per CNIC)',
                    'اپنے ہنر منتخب کریں (زیادہ سے زیادہ 2: ${_skills.length}/2)',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _deepGreen),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategoryId,
                  decoration: InputDecoration(
                    labelText: s.t('Browse Trade Category', 'کام کی کیٹیگری منتخب کریں'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: kTradeCategories
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.label(widget.isUrdu))))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCategoryId = v ?? kTradeCategories.first.id),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kTradeCategories
                      .firstWhere((c) => c.id == _selectedCategoryId, orElse: () => kTradeCategories.first)
                      .skills
                      .map((skill) {
                    final selected = _skills.contains(skill.id) || _skills.contains(skill.en);
                    return FilterChip(
                      label: Text(skill.label(widget.isUrdu), style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      selectedColor: const Color(0xFFDCFCE7),
                      checkmarkColor: _deepGreen,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            if (_skills.length >= 2) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF991B1B),
                                  content: Text(s.t(
                                    'Max 2 skills per CNIC (individual workers only).',
                                    'انفرادی کاریگروں کے لیے زیادہ سے زیادہ 2 ہنر کی اجازت ہے۔',
                                  )),
                                ),
                              );
                            } else {
                              _skills.add(skill.id);
                            }
                          } else if (_skills.length > 1) {
                            _skills.remove(skill.id);
                            _skills.remove(skill.en);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                    onPressed: _busy ? null : () => _saveProfile(skills: _skills.toList(), tier: _tier),
                    child: Text(s.t('Save Skills & Tier', 'ہنر اور ٹائر محفوظ کریں')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // TAB 0: Live Google Maps with Static Customer Demand Pins + Live Jobs Feed
        if (widget.activeMenuIndex == 0) ...[
          if (!_isOnline)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.wifi_off, size: 36, color: Color(0xFF64748B)),
                  const SizedBox(height: 8),
                  Text(
                    s.t(
                      'You are currently Offline. Switch Online above to view live customer demands & map pins.',
                      'آپ آف لائن ہیں۔ لائیو کام دیکھنے کے لیے اوپر سے آن لائن ہوں۔',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else ...[
            LiveMapCard(
              heading: s.t('Customer Demand Pins (Google Maps)', 'کسٹمر کے کاموں کے پنز (گوگل میپس)'),
              subheading: s.t(
                'Static pins stay on map until fulfilled — tap any pin to focus',
                'کام مکمل ہونے تک پن میپ پر رہتے ہیں — تفصیل کے لیے کلک کریں',
              ),
              pins: demandPins,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.t('Available Live Jobs (${_liveJobs.length})', 'دستیاب لائیو کام (${_liveJobs.length})'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _deepGreen),
                ),
                IconButton(
                  onPressed: _loadLiveJobs,
                  icon: const Icon(Icons.refresh, color: _deepGreen),
                  tooltip: 'Refresh Jobs',
                ),
              ],
            ),
            const SizedBox(height: 6),
            ..._liveJobs.map(
              (job) => Container(
                margin: const EdgeInsets.only(bottom: 14),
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
                        Expanded(
                          child: Text(
                            job.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'PKR ${job.customerOfferPkr}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: _deepGreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.customerName} • ${job.area}, ${job.city} • ${job.trade.toUpperCase()}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                    ),
                    const SizedBox(height: 10),

                    // Play & Pause Soft Female Voice Controls (English & Urdu)
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => _playJobAudio(job, inUrdu: widget.isUrdu),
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

                    const SizedBox(height: 10),

                    if (job.status == 'bidding') ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _bargainPriceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: s.t('Bargain Price (PKR)', 'آپ کی قیمت (روپے)'),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: _bringsParts,
                            selectedColor: const Color(0xFFDCFCE7),
                            label: Text(s.t('Bring Items', 'سامان ساتھ')),
                            onSelected: (v) => setState(() => _bringsParts = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _voiceBidCtrl,
                        decoration: InputDecoration(
                          labelText: s.t('Voice Input (EN / Urdu) or Note', 'آواز یا پیغام'),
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
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                          onPressed: _busy ? null : () => _submitBargainBid(job),
                          icon: const Icon(Icons.gavel),
                          label: Text(s.t('Send Bargain Bid', 'بولی بھیجیں')),
                        ),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _chatCtrl,
                              decoration: InputDecoration(
                                hintText: s.t('Message customer...', 'کسٹمر کو پیغام لکھیں...'),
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
                                senderRole: 'karigar',
                                senderName: k.name,
                                text: txt,
                              );
                              widget.onJobUpdated(u);
                              await _loadLiveJobs();
                            },
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
