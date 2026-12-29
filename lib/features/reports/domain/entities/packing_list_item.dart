/// Domain entity representing a verified cargo / packing list item for field selection.
class PackingListItem {
  const PackingListItem({
    required this.id,
    required this.label,
    required this.rawName,
    this.marksNumber,
    required this.quantity,
    required this.unit,
    this.measureType = 'COUNT',
  });

  factory PackingListItem.fromMap(Map<String, dynamic> map) {
    final unit = map['unit']?.toString() ?? 'UNIT';
    final rawMeasure = map['measure_type']?.toString().toUpperCase();
    final inferredMeasure = (rawMeasure == 'BULK' || rawMeasure == 'COUNT')
        ? rawMeasure!
        : (const {'TON', 'MT', 'KG', 'KGS', 'M3', 'CBM'}
                  .contains(unit.trim().toUpperCase())
              ? 'BULK'
              : 'COUNT');
    final rawMarks = map['marks_number']?.toString().trim();
    final normalizedMarks =
        (rawMarks == null ||
            rawMarks.isEmpty ||
            rawMarks == '-' ||
            rawMarks.toUpperCase() == 'N/M')
        ? null
        : rawMarks;
    return PackingListItem(
      id: map['id']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      rawName: map['raw_name']?.toString() ?? map['label']?.toString() ?? '',
      marksNumber: normalizedMarks,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: unit,
      measureType: inferredMeasure,
    );
  }

  final String id;
  final String label;
  final String rawName;
  final String? marksNumber;
  final double quantity;
  final String unit;
  final String measureType;

  bool get isBulk => measureType.toUpperCase() == 'BULK';

  bool get hasMarksNumber =>
      marksNumber != null && marksNumber!.trim().isNotEmpty;

  /// Primary title shown to field workers: Marks Number when present, else item name.
  String get displayTitle => hasMarksNumber ? marksNumber!.trim() : rawName;

  /// Secondary muted subtitle: item name when Marks Number is the primary title.
  String? get displaySubtitle =>
      hasMarksNumber && rawName.trim().isNotEmpty ? rawName.trim() : null;

  /// Matches live search query against Marks Number, item name, label, and unit.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return (marksNumber?.toLowerCase().contains(q) ?? false) ||
        rawName.toLowerCase().contains(q) ||
        label.toLowerCase().contains(q) ||
        unit.toLowerCase().contains(q);
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'raw_name': rawName,
    if (marksNumber != null) 'marks_number': marksNumber,
    'quantity': quantity,
    'unit': unit,
    'measure_type': measureType,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PackingListItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          label == other.label &&
          rawName == other.rawName &&
          marksNumber == other.marksNumber &&
          quantity == other.quantity &&
          unit == other.unit;

  @override
  int get hashCode =>
      id.hashCode ^
      label.hashCode ^
      rawName.hashCode ^
      marksNumber.hashCode ^
      quantity.hashCode ^
      unit.hashCode;
}
