/// An interest shown in the bubble picker. [weight] sets the bubble's
/// relative size (longer words get bigger bubbles so the label fits).
class Interest {
  const Interest(this.label, this.weight);

  final String label;
  final double weight;
}

const kInterests = <Interest>[
  Interest('Meditation', 1.12),
  Interest('Philosophy', 1.1),
  Interest('Consciousness', 1.3),
  Interest('Nature', 0.88),
  Interest('Books', 0.82),
  Interest('Science', 0.92),
  Interest('Spirituality', 1.15),
  Interest('Identity', 0.95),
  Interest('Psychology', 1.08),
  Interest('Art', 0.74),
  Interest('Breathwork', 1.05),
  Interest('Sleep', 0.8),
];

const kMinInterests = 3;
