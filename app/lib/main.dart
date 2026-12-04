import 'package:flutter/material.dart';

import 'models/models.dart';
import 'screens/auth_screen.dart';
import 'screens/customer_view.dart';
import 'screens/karigar_view.dart';
import 'services/api_client.dart';
import 'services/session_service.dart';
import 'services/voice_service.dart';

void main() {
  runApp(const UstaadAiApp());
}

class UstaadAiApp extends StatelessWidget {
  const UstaadAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    const deepGreen = Color(0xFF006B3F);
    const lightGreen = Color(0xFF22C55E);

    return MaterialApp(
      title: 'UstaadAI — inDrive for Skilled Trades',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: deepGreen,
          primary: deepGreen,
          secondary: lightGreen,
          surface: Colors.white,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF0FDF4),
      ),
      home: const UstaadShell(),
    );
  }
}

class UstaadShell extends StatefulWidget {
  const UstaadShell({super.key});

  @override
  State<UstaadShell> createState() => _UstaadShellState();
}

class _UstaadShellState extends State<UstaadShell> {
  static const _deepGreen = Color(0xFF006B3F);

  final ApiClient _api = ApiClient();
  final SessionService _session = SessionService();
  late final VoiceService _voice = VoiceService(baseUrlProvider: () => _api.baseUrl);

  bool _restoring = true;
  bool _isUrdu = false;
  CustomerUser? _customer;
  Karigar? _karigar;

  // 0 = Live Jobs & Map, 1 = Skills & Tier, 2 = Wallet & Coins
  int _karigarMenuIndex = 0;

  Job? _activeJob;
  DiagnosisResult? _diagnosis;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final saved = await _session.load();
    if (!mounted) return;
    setState(() {
      _isUrdu = saved.isUrdu;
      _customer = saved.customer;
      _karigar = saved.karigar;
      _restoring = false;
    });

    // Sync latest profile (wallet, coins, skills, tier) from cloud backend
    if (saved.customer != null) {
      final fresh = await _api.fetchSyncedCustomer(saved.customer!.id);
      if (fresh != null && mounted) {
        setState(() => _customer = fresh);
        await _session.saveCustomer(fresh);
      }
    } else if (saved.karigar != null) {
      final fresh = await _api.fetchSyncedKarigar(saved.karigar!.id);
      if (fresh != null && mounted) {
        setState(() => _karigar = fresh);
        await _session.saveKarigar(fresh);
      }
    }
  }

  void _setLanguage(bool ur) {
    setState(() => _isUrdu = ur);
    _session.saveLanguage(ur);
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(
        backgroundColor: Color(0xFFF0FDF4),
        body: Center(child: CircularProgressIndicator(color: _deepGreen)),
      );
    }

    if (_customer == null && _karigar == null) {
      return AuthScreen(
        api: _api,
        isUrdu: _isUrdu,
        onToggleLanguage: _setLanguage,
        onCustomerLoggedIn: (c) {
          setState(() {
            _customer = c;
            _karigar = null;
          });
          _session.saveCustomer(c);
        },
        onKarigarLoggedIn: (k) {
          setState(() {
            _karigar = k;
            _customer = null;
            _karigarMenuIndex = 0;
          });
          _session.saveKarigar(k);
        },
      );
    }

    final isCustomer = _customer != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _deepGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.handyman_rounded, color: Color(0xFFBBF7D0)),
            const SizedBox(width: 8),
            Text(
              _isUrdu ? 'استاد اے آئی' : 'UstaadAI',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _setLanguage(!_isUrdu),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    _isUrdu ? 'English' : 'اردو',
                    style: const TextStyle(
                      color: _deepGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              _voice.stop();
              _session.clearAuth();
              setState(() {
                _customer = null;
                _karigar = null;
              });
            },
            icon: const Icon(Icons.logout),
            tooltip: _isUrdu ? 'لاگ آؤٹ' : 'Logout',
          ),
        ],
        bottom: !isCustomer
            ? PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFF15803D),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      _topMenuBtn(
                        index: 0,
                        icon: Icons.work_outline,
                        label: _isUrdu ? 'لائیو کام اور میپ' : 'Live Jobs & Map',
                      ),
                      const SizedBox(width: 8),
                      _topMenuBtn(
                        index: 1,
                        icon: Icons.tune,
                        label: _isUrdu ? 'ہنر اور ٹائر' : 'Skills & Tier',
                      ),
                      const SizedBox(width: 8),
                      _topMenuBtn(
                        index: 2,
                        icon: Icons.account_balance_wallet_outlined,
                        label: _isUrdu ? 'والیٹ اور سکے' : 'Wallet & Coins',
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth >= 600 ? 780.0 : constraints.maxWidth;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: isCustomer
                  ? CustomerView(
                      api: _api,
                      voice: _voice,
                      isUrdu: _isUrdu,
                      customer: _customer!,
                      activeJob: _activeJob,
                      diagnosis: _diagnosis,
                      onCustomerUpdated: (c) {
                        setState(() => _customer = c);
                        _session.saveCustomer(c);
                      },
                      onJobUpdated: (job) => setState(() => _activeJob = job),
                      onDiagnosed: (diag) => setState(() => _diagnosis = diag),
                    )
                  : KarigarView(
                      api: _api,
                      voice: _voice,
                      isUrdu: _isUrdu,
                      activeMenuIndex: _karigarMenuIndex,
                      karigar: _karigar!,
                      onKarigarUpdated: (k) {
                        setState(() => _karigar = k);
                        _session.saveKarigar(k);
                      },
                      onJobUpdated: (job) => setState(() => _activeJob = job),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _topMenuBtn({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _karigarMenuIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _karigarMenuIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFDCFCE7) : const Color(0xFF006B3F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? const Color(0xFFBBF7D0) : const Color(0xFF22C55E),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: selected ? _deepGreen : Colors.white),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: selected ? _deepGreen : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
