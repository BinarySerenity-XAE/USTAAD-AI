class PresetScenario {
  final String id;
  final String label;
  final String city;
  final String area;
  final String trade;
  final String description;
  final String assetPath;

  const PresetScenario({
    required this.id,
    required this.label,
    required this.city,
    required this.area,
    required this.trade,
    required this.description,
    required this.assetPath,
  });
}

const kPresetScenarios = [
  PresetScenario(
    id: 'pipe-lhr',
    label: 'Lahore: Burst PPR Pipe',
    city: 'Lahore',
    area: 'Gulberg III',
    trade: 'plumbing',
    description:
        'Bathroom 25mm PPR elbow joint is spraying water behind the sink. Need urgent repair.',
    assetPath: 'assets/demo/pipe_leak.jpg',
  ),
  PresetScenario(
    id: 'breaker-khi',
    label: 'Karachi: Burnt DB Breaker',
    city: 'Karachi',
    area: 'DHA Phase 5',
    trade: 'electrical',
    description:
        'Main 32A MCB breaker in the DB box sparked and melted with burnt wire smell.',
    assetPath: 'assets/demo/burnt_breaker.jpg',
  ),
  PresetScenario(
    id: 'door-rwp',
    label: 'Rawalpindi: Termite Door',
    city: 'Rawalpindi',
    area: 'Chaklala Scheme III',
    trade: 'carpentry',
    description:
        'Bedroom wooden door top hinge is loose and frame has termite damage.',
    assetPath: 'assets/demo/termite_door.jpg',
  ),
];

const kKachaParchiAsset = 'assets/demo/kacha_parchi.jpg';
