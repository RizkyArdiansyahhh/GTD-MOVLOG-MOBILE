/// Domain entity representing a verified cargo / packing list item for Step 3 selection.
class PackingListItem {
  const PackingListItem({
    required this.id,
    required this.label,
    required this.rawName,
    required this.quantity,
    required this.unit,
  });

  factory PackingListItem.fromMap(Map<String, dynamic> map) {
    return PackingListItem(
      id: map['id']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      rawName: map['raw_name']?.toString() ?? map['label']?.toString() ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit']?.toString() ?? 'UNIT',
    );
  }

  final String id;
  final String label;
  final String rawName;
  final double quantity;
  final String unit;

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'raw_name': rawName,
    'quantity': quantity,
    'unit': unit,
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
