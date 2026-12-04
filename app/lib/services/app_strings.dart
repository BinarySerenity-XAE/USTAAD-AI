const kAllSkillOptions = [
  'PPR Pipe',
  'Tap & Valve',
  'DB Breaker',
  'Short Circuit',
  'UPS Wiring',
  'Door Hinge',
  'Termite Fix',
  'Inverter AC',
  'Gas Refill',
  'Emergency 24/7',
];

class AppStrings {
  final bool isUrdu;

  const AppStrings(this.isUrdu);

  String t(String en, String ur) => isUrdu ? ur : en;
}
