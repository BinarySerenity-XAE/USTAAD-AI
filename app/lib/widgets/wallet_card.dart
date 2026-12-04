import 'package:flutter/material.dart';

class WalletCard extends StatelessWidget {
  final int balancePkr;
  final int? coins;
  final bool isUrdu;
  final Future<void> Function(String action, int amount) onTransaction;
  final Future<void> Function(int costCoins, String rewardName)? onRedeemReward;

  const WalletCard({
    super.key,
    required this.balancePkr,
    this.coins,
    required this.isUrdu,
    required this.onTransaction,
    this.onRedeemReward,
  });

  static const _deepGreen = Color(0xFF006B3F);
  static const _lightGreen = Color(0xFF22C55E);

  void _openDialog(BuildContext context, String action) {
    final ctrl = TextEditingController(text: '1000');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(action == 'deposit'
            ? (isUrdu ? 'والیٹ میں رقم جمع کریں' : 'Deposit to Wallet (JazzCash / EasyPaisa)')
            : (isUrdu ? 'رقم نکلوائیں' : 'Withdraw from Wallet')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount (PKR)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [500, 1000, 2500]
                  .map(
                    (amt) => ActionChip(
                      label: Text('PKR $amt'),
                      onPressed: () => ctrl.text = amt.toString(),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _deepGreen),
            onPressed: () async {
              final amt = int.tryParse(ctrl.text.trim()) ?? 0;
              Navigator.pop(context);
              if (amt > 0) await onTransaction(action, amt);
            },
            child: Text(action == 'deposit' ? 'Deposit' : 'Withdraw'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_deepGreen, Color(0xFF15803D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFFBBF7D0)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isUrdu ? 'استاد والیٹ (Ustaad Wallet)' : 'Ustaad Wallet',
                  style: const TextStyle(color: Color(0xFFDCFCE7), fontWeight: FontWeight.w600),
                ),
              ),
              if (coins != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE68A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on, size: 15, color: Color(0xFF92400E)),
                      const SizedBox(width: 4),
                      Text(
                        '$coins Coins',
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'PKR $balancePkr',
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _lightGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _openDialog(context, 'deposit'),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(isUrdu ? 'جمع کریں' : 'Deposit'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFBBF7D0)),
                  ),
                  onPressed: () => _openDialog(context, 'withdraw'),
                  icon: const Icon(Icons.arrow_circle_up_outlined, size: 18),
                  label: Text(isUrdu ? 'نکلوائیں' : 'Withdraw'),
                ),
              ),
            ],
          ),
          if (coins != null && onRedeemReward != null) ...[
            const SizedBox(height: 12),
            Text(
              isUrdu
                  ? 'انعامات (مکمل کاموں پر سکے حاصل کریں اور اوزار کھولیں):'
                  : 'Rewards (Collect coins per completed job to unlock tools):',
              style: const TextStyle(color: Color(0xFFDCFCE7), fontSize: 11),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _rewardPill('Insulated Tool Kit', 100),
                  const SizedBox(width: 6),
                  _rewardPill('Digital Clamp Meter', 250),
                  const SizedBox(width: 6),
                  _rewardPill('PPR Welding Machine', 400),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _rewardPill(String title, int cost) {
    final canRedeem = (coins ?? 0) >= cost;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: canRedeem ? () => onRedeemReward?.call(cost, title) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: canRedeem ? const Color(0xFFDCFCE7) : Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$title • $cost 🪙',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: canRedeem ? _deepGreen : const Color(0xFFA7F3D0),
          ),
        ),
      ),
    );
  }
}
