import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/trades_catalog.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_strings.dart';

class AuthScreen extends StatefulWidget {
  final ApiClient api;
  final bool isUrdu;
  final ValueChanged<bool> onToggleLanguage;
  final void Function(CustomerUser customer) onCustomerLoggedIn;
  final void Function(Karigar karigar) onKarigarLoggedIn;

  const AuthScreen({
    super.key,
    required this.api,
    required this.isUrdu,
    required this.onToggleLanguage,
    required this.onCustomerLoggedIn,
    required this.onKarigarLoggedIn,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const _deepGreen = Color(0xFF006B3F);
  static const _lightGreen = Color(0xFF22C55E);
  static const _softMint = Color(0xFFF0FDF4);
  static const bool _demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);

  final _formKey = GlobalKey<FormState>();

  int _roleTab = 0; // 0 = Customer, 1 = Skilled Person
  bool _isSignUp = true;
  bool _busy = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '0300-1112233');
  final _passCtrl = TextEditingController(text: 'demo123');
  final _cityCtrl = TextEditingController(text: 'Lahore');
  final _areaCtrl = TextEditingController(text: 'Gulberg III');

  // Anti-agency / Individual Worker Verification (Frontend UI)
  final _cnicCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _otpVerified = false;
  Uint8List? _faceSelfieBytes;
  Uint8List? _toolPhotoBytes;

  String _selectedCategoryId = kTradeCategories.first.id;
  String _tier = 'moderate';
  // Strict: 1 CNIC = 1 Person = Max 2 Skills
  final List<String> _selectedSkillIds = ['plumbing'];

  String? _reqValidator(String? v, String label) {
    if (v == null || v.trim().isEmpty) {
      return widget.isUrdu ? '$label لازمی ہے' : '$label is required';
    }
    return null;
  }

  Future<void> _pickImage({required bool isSelfie}) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      if (isSelfie) {
        _faceSelfieBytes = bytes;
      } else {
        _toolPhotoBytes = bytes;
      }
    });
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_roleTab == 1 && _isSignUp) {
      if (!_otpVerified) {
        setState(() => _error = widget.isUrdu
            ? 'براہ کرم پہلے CNIC اور OTP کی تصدیق کریں'
            : 'Please complete CNIC & OTP verification first');
        return;
      }
      if (_faceSelfieBytes == null) {
        setState(() => _error = widget.isUrdu
            ? 'چہرے کی واضح سیلفی لازمی ہے (کمپنی لوگو کی اجازت نہیں)'
            : 'Clear face selfie is required (company logos/banners are banned)');
        return;
      }
      if (_toolPhotoBytes == null) {
        setState(() => _error = widget.isUrdu
            ? 'اپنے اوزار یا کام کی تصویر اپ لوڈ کریں'
            : 'Please upload a photo of your actual tools or hands-on work');
        return;
      }
      if (_selectedSkillIds.isEmpty) {
        setState(() => _error = widget.isUrdu
            ? 'کم از کم ایک ہنر منتخب کریں (زیادہ سے زیادہ 2)'
            : 'Please select 1–2 skills');
        return;
      }
    }

    setState(() => _busy = true);
    try {
      if (_roleTab == 0) {
        final user = _isSignUp
            ? await widget.api.registerCustomer(
                name: _nameCtrl.text.trim(),
                phone: _phoneCtrl.text.trim(),
                password: _passCtrl.text.trim(),
                city: _cityCtrl.text.trim(),
                area: _areaCtrl.text.trim(),
              )
            : await widget.api.loginCustomer(
                phone: _phoneCtrl.text.trim(),
                password: _passCtrl.text.trim(),
              );
        widget.onCustomerLoggedIn(user);
      } else {
        final primaryTrade = _selectedSkillIds.isNotEmpty ? _selectedSkillIds.first : 'plumbing';
        final karigar = _isSignUp
            ? await widget.api.registerKarigar(
                name: _nameCtrl.text.trim(),
                phone: _phoneCtrl.text.trim(),
                password: _passCtrl.text.trim(),
                trade: primaryTrade,
                tier: _tier,
                city: _cityCtrl.text.trim(),
                area: _areaCtrl.text.trim(),
                skills: _selectedSkillIds,
              )
            : await widget.api.loginKarigarAuth(
                phone: _phoneCtrl.text.trim(),
                password: _passCtrl.text.trim(),
              );
        widget.onKarigarLoggedIn(karigar);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickDemoCustomer() async {
    setState(() => _busy = true);
    try {
      final user = await widget.api.loginCustomer(phone: '0300-1112233', password: 'demo123');
      widget.onCustomerLoggedIn(user);
    } catch (e) {
      if (mounted) setState(() => _error = 'Server error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickDemoKarigar(String phone) async {
    setState(() => _busy = true);
    try {
      final k = await widget.api.loginKarigarAuth(phone: phone, password: 'demo123');
      widget.onKarigarLoggedIn(k);
    } catch (e) {
      if (mounted) setState(() => _error = 'Server error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.isUrdu);
    final activeCategory = kTradeCategories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => kTradeCategories.first,
    );

    return Scaffold(
      backgroundColor: _softMint,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 380;
          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 12 : 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth >= 600 ? 640 : 500),
            child: Column(
              children: [
                // Brand Header + Language Toggle
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_deepGreen, Color(0xFF15803D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => widget.onToggleLanguage(!widget.isUrdu),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.language, size: 15, color: _deepGreen),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.isUrdu ? 'English' : 'اردو',
                                    style: const TextStyle(
                                      color: _deepGreen,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.handyman_rounded, color: Color(0xFFBBF7D0), size: 40),
                      const SizedBox(height: 6),
                      Text(
                        widget.isUrdu ? 'استاد اے آئی' : 'UstaadAI',
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.t(
                          'Individual Skilled Workers Only • Zero Agencies',
                          'صرف انفرادی ہنرمند کاریگروں کے لیے • کوئی ایجنسی نہیں',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFDCFCE7), fontSize: 13),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<int>(
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: _deepGreen,
                            selectedForegroundColor: Colors.white,
                            backgroundColor: _softMint,
                          ),
                          segments: [
                            ButtonSegment(
                              value: 0,
                              icon: const Icon(Icons.person_outline),
                              label: Text(s.t('Customer', 'کسٹمر')),
                            ),
                            ButtonSegment(
                              value: 1,
                              icon: const Icon(Icons.engineering_outlined),
                              label: Text(s.t('Skilled Person', 'کاریگر')),
                            ),
                          ],
                          selected: {_roleTab},
                          onSelectionChanged: (sel) {
                            setState(() {
                              _roleTab = sel.first;
                              _phoneCtrl.text = _roleTab == 0 ? '0300-1112233' : '0321-4489102';
                              _error = null;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ChoiceChip(
                              label: Text(s.t('Create Account', 'نیا اکاؤنٹ بنائیں')),
                              selected: _isSignUp,
                              selectedColor: const Color(0xFFDCFCE7),
                              onSelected: (_) => setState(() => _isSignUp = true),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(s.t('Sign In', 'لاگ اِن کریں')),
                              selected: !_isSignUp,
                              selectedColor: const Color(0xFFDCFCE7),
                              onSelected: (_) => setState(() => _isSignUp = false),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_error != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12)),
                          ),
                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _nameCtrl,
                            validator: (v) => _reqValidator(v, s.t('Full Name', 'پورا نام')),
                            decoration: InputDecoration(
                              labelText: _roleTab == 0
                                  ? s.t('Full Name *', 'پورا نام *')
                                  : s.t('Worker Real Name (No Company Names) *', 'کاریگر کا اصل نام *'),
                              prefixIcon: const Icon(Icons.badge_outlined, color: _deepGreen),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextFormField(
                          controller: _phoneCtrl,
                          validator: (v) => _reqValidator(v, s.t('Mobile Number', 'موبائل نمبر')),
                          decoration: InputDecoration(
                            labelText: s.t('Mobile Number *', 'موبائل نمبر *'),
                            prefixIcon: const Icon(Icons.phone_outlined, color: _deepGreen),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: true,
                          validator: (v) => _reqValidator(v, s.t('Password', 'پاس ورڈ')),
                          decoration: InputDecoration(
                            labelText: s.t('Password / PIN *', 'پاس ورڈ *'),
                            prefixIcon: const Icon(Icons.lock_outline, color: _deepGreen),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _cityCtrl,
                                  validator: (v) => _reqValidator(v, s.t('City', 'شہر')),
                                  decoration: InputDecoration(
                                    labelText: s.t('City *', 'شہر *'),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _areaCtrl,
                                  validator: (v) => _reqValidator(v, s.t('Area', 'علاقہ')),
                                  decoration: InputDecoration(
                                    labelText: s.t('Area *', 'علاقہ *'),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Skilled Person Sign-Up: Anti-Agency Verification + 1 CNIC = Max 2 Skills
                        if (_roleTab == 1 && _isSignUp) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _softMint,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFF86EFAC)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.t(
                                    'Anti-Agency Check: 1 CNIC = 1 Person = Max 2 Skills',
                                    'انفرادی تصدیق: 1 شناختی کارڈ = 1 فرد = زیادہ سے زیادہ 2 ہنر',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _deepGreen,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _cnicCtrl,
                                        validator: (v) => _reqValidator(v, 'CNIC'),
                                        decoration: InputDecoration(
                                          hintText: '35202-1234567-1',
                                          labelText: s.t('CNIC Number *', 'شناختی کارڈ نمبر *'),
                                          fillColor: Colors.white,
                                          filled: true,
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      style: FilledButton.styleFrom(backgroundColor: _deepGreen),
                                      onPressed: () {
                                        if (_cnicCtrl.text.trim().isEmpty) {
                                          setState(() => _error = 'Enter CNIC first');
                                          return;
                                        }
                                        setState(() {
                                          _otpSent = true;
                                          _error = null;
                                        });
                                      },
                                      child: Text(s.t('Send OTP', 'کوڈ بھیجیں')),
                                    ),
                                  ],
                                ),
                                if (_otpSent) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: _otpCtrl,
                                          keyboardType: TextInputType.number,
                                          validator: (v) => _reqValidator(v, 'OTP'),
                                          decoration: InputDecoration(
                                            hintText: '1234',
                                            labelText: s.t('OTP Code *', 'او ٹی پی کوڈ *'),
                                            fillColor: Colors.white,
                                            filled: true,
                                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        style: FilledButton.styleFrom(backgroundColor: _lightGreen),
                                        onPressed: () {
                                          if (_otpCtrl.text.trim().length >= 4) {
                                            setState(() {
                                              _otpVerified = true;
                                              _error = null;
                                            });
                                          } else {
                                            setState(() => _error = 'Enter 4-digit OTP');
                                          }
                                        },
                                        child: Text(_otpVerified ? 'Verified ✓' : s.t('Verify', 'تصدیق')),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 10),
                                // Face Selfie (Ban Logo Avatars) + Tool / Work Photo
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _pickImage(isSelfie: true),
                                        icon: Icon(
                                          _faceSelfieBytes != null ? Icons.check_circle : Icons.face,
                                          color: _deepGreen,
                                          size: 18,
                                        ),
                                        label: Text(
                                          _faceSelfieBytes != null
                                              ? s.t('Face Selfie ✓', 'سیلفی ✓')
                                              : s.t('Face Selfie *\n(No Logos)', 'چہرے کی سیلفی *\n(لوگو منع ہے)'),
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _pickImage(isSelfie: false),
                                        icon: Icon(
                                          _toolPhotoBytes != null ? Icons.check_circle : Icons.build_outlined,
                                          color: _deepGreen,
                                          size: 18,
                                        ),
                                        label: Text(
                                          _toolPhotoBytes != null
                                              ? s.t('Tools Photo ✓', 'اوزار کی تصویر ✓')
                                              : s.t('Tools / Work *\nPhoto', 'اوزار یا کام *\nکی تصویر'),
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _tier,
                            decoration: InputDecoration(
                              labelText: s.t('Service Tier *', 'سروس ٹائر *'),
                              prefixIcon: const Icon(Icons.workspace_premium_outlined, color: _deepGreen),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: ['economy', 'moderate', 'master']
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(localizedTierName(t, widget.isUrdu)),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(() => _tier = v ?? 'moderate'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategoryId,
                            decoration: InputDecoration(
                              labelText: s.t('Trade Category', 'کام کی کیٹیگری'),
                              prefixIcon: const Icon(Icons.category_outlined, color: _deepGreen),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: kTradeCategories
                                .map((c) => DropdownMenuItem(value: c.id, child: Text(c.label(widget.isUrdu))))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedCategoryId = v ?? kTradeCategories.first.id),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.t(
                              'Select Skills (${_selectedSkillIds.length}/2 Max per CNIC) *',
                              'ہنر منتخب کریں (زیادہ سے زیادہ 2: ${_selectedSkillIds.length}/2) *',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _deepGreen),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: activeCategory.skills.map((skill) {
                              final selected = _selectedSkillIds.contains(skill.id);
                              return FilterChip(
                                label: Text(skill.label(widget.isUrdu), style: const TextStyle(fontSize: 12)),
                                selected: selected,
                                selectedColor: const Color(0xFFDCFCE7),
                                checkmarkColor: _deepGreen,
                                onSelected: (val) {
                                  setState(() {
                                    if (val) {
                                      if (_selectedSkillIds.length >= 2) {
                                        _error = s.t(
                                          'Max 2 skills allowed per CNIC to prevent agencies.',
                                          'ایجنسیوں کو روکنے کے لیے فی شناختی کارڈ زیادہ سے زیادہ 2 ہنر کی اجازت ہے۔',
                                        );
                                      } else {
                                        _selectedSkillIds.add(skill.id);
                                        _error = null;
                                      }
                                    } else {
                                      _selectedSkillIds.remove(skill.id);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],

                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _deepGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: _busy ? null : _submit,
                            child: Text(
                              _busy
                                  ? s.t('Connecting...', 'رابطہ ہو رہا ہے...')
                                  : (_isSignUp
                                      ? (_roleTab == 0
                                          ? s.t('Create Customer Account', 'کسٹمر اکاؤنٹ بنائیں')
                                          : s.t('Create Worker Account', 'کاریگر اکاؤنٹ بنائیں'))
                                      : s.t('Sign In', 'لاگ اِن کریں')),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                        ),
                        if (_demoMode) ...[
                          const Divider(height: 24),
                          Text(
                            s.t('Quick 1-Tap Demo Login:', 'فوری ڈیمو لاگ اِن:'),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                backgroundColor: const Color(0xFFDCFCE7),
                                avatar: const Icon(Icons.person, size: 16, color: _deepGreen),
                                label: Text(s.t('Customer (Ayesha)', 'کسٹمر (عائشہ)')),
                                onPressed: _busy ? null : _quickDemoCustomer,
                              ),
                              ActionChip(
                                backgroundColor: const Color(0xFFDCFCE7),
                                avatar: const Icon(Icons.plumbing, size: 16, color: _lightGreen),
                                label: Text(s.t('Plumber (Aslam)', 'پلمبر (اسلم)')),
                                onPressed: _busy ? null : () => _quickDemoKarigar('0321-4489102'),
                              ),
                              ActionChip(
                                backgroundColor: const Color(0xFFDCFCE7),
                                avatar: const Icon(Icons.bolt, size: 16, color: _deepGreen),
                                label: Text(s.t('Electrician (Tariq)', 'الیکٹریشن (طارق)')),
                                onPressed: _busy ? null : () => _quickDemoKarigar('0300-2194812'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
        },
      ),
    );
  }
}
