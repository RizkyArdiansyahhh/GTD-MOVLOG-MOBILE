/// Domain entity representing a verified cargo / packing list item for Step 3 selection.
class PackingListItem {
  const PackingListItem({
    required this.id,
    required this.label,
    required this.rawName,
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
    return PackingListItem(
      id: map['id']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      rawName: map['raw_name']?.toString() ?? map['label']?.toString() ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: unit,
      measureType: inferredMeasure,
    );
  }

  final String id;
  final String label;
  final String rawName;
  final double quantity;
  final String unit;
  final String measureType;

  bool get isBulk => measureType.toUpperCase() == 'BULK';

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'raw_name': rawName,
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
          quantity == other.quantity &&
          unit == other.unit;

  @override
  int get hashCode =>
      id.hashCode ^
      label.hashCode ^
      rawName.hashCode ^
      quantity.hashCode ^
      unit.hashCode;
}
