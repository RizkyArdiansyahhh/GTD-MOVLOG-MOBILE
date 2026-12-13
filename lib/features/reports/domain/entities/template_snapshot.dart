import 'dart:convert';

/// Domain entity representing the immutable checkpoint template snapshot.
class TemplateSnapshot {
  const TemplateSnapshot({
    required this.templateName,
    this.description,
    this.fields = const [],
    this.photoSlots = const [],
    this.actions = const [],
  });

  factory TemplateSnapshot.fromJsonString(String jsonString) {
    if (jsonString.trim().isEmpty) {
      return const TemplateSnapshot(templateName: '');
    }
    try {
      final map = jsonDecode(jsonString) as Map<String, dynamic>;
      return TemplateSnapshot.fromMap(map);
    } catch (_) {
      return const TemplateSnapshot(templateName: '');
    }
  }

  factory TemplateSnapshot.fromMap(Map<String, dynamic> map) {
    final rawFields = map['fields'] as List<dynamic>? ?? [];
    final rawPhotos = map['photo_slots'] as List<dynamic>? ?? [];
    final rawActions = map['actions'] as List<dynamic>? ?? [];

    final fields = rawFields
        .map((f) => TemplateFieldSnapshot.fromMap(f as Map<String, dynamic>))
        .toList();
    final photoSlots = rawPhotos
        .map((p) => PhotoSlotSnapshot.fromMap(p as Map<String, dynamic>))
        .toList();

    List<ReportActionSnapshot> actions;
    if (rawActions.isNotEmpty) {
      actions = rawActions
          .map((a) => ReportActionSnapshot.fromMap(a as Map<String, dynamic>))
          .toList();
    } else {
      // Automatic fallback grouping by action heuristics
      final grouped = <String, List<TemplateFieldSnapshot>>{};
      final groupedPhotos = <String, List<PhotoSlotSnapshot>>{};

      for (final f in fields) {
        final k = f.actionKey ?? _inferActionKey(f.fieldKey);
        grouped.putIfAbsent(k, () => []).add(f);
      }
      for (final p in photoSlots) {
        final k = p.actionKey ?? _inferActionKey(p.fieldKey);
        groupedPhotos.putIfAbsent(k, () => []).add(p);
      }

      final actionDefs = [
        ('operational', 'Data Operasional'),
        ('ciqp', 'CIQP Clearance'),
        ('lashing', 'Pemeriksaan Lashing'),
        ('quantity', 'Kuantitas & Muatan'),
        ('documentation', 'Dokumentasi'),
      ];

      actions = [];
      for (final (k, title) in actionDefs) {
        final fList = grouped[k] ?? [];
        final pList = groupedPhotos[k] ?? [];
        if (fList.isNotEmpty || pList.isNotEmpty) {
          actions.add(ReportActionSnapshot(
            key: k,
            title: title,
            fields: fList,
            photoSlots: pList,
          ));
        }
      }
    }

    return TemplateSnapshot(
      templateName: map['template_name'] as String? ?? '',
      description: map['description'] as String?,
      fields: fields,
      photoSlots: photoSlots,
      actions: actions,
    );
  }

  static String _inferActionKey(String key) {
    final k = key.toLowerCase();
    if (k.contains('ciqp')) return 'ciqp';
    if (k.contains('lashing')) return 'lashing';
    if (k.contains('qty') || k.contains('quantity') || k.contains('tonase')) {
      return 'quantity';
    }
    if (k.contains('stnk') || k.contains('sim') || k.contains('berkas') || k.contains('doc')) {
      return 'documentation';
    }
    return 'operational';
  }

  final String templateName;
  final String? description;
  final List<TemplateFieldSnapshot> fields;
  final List<PhotoSlotSnapshot> photoSlots;
  final List<ReportActionSnapshot> actions;
}

class ReportActionSnapshot {
  const ReportActionSnapshot({
    required this.key,
    required this.title,
    this.required = false,
    this.scope = 'MOVEMENT',
    this.movementType,
    this.isRepeatable = false,
    this.gateRule,
    this.mode,
    this.fields = const [],
    this.photoSlots = const [],
  });

  factory ReportActionSnapshot.fromMap(Map<String, dynamic> map) {
    final rawFields = map['fields'] as List<dynamic>? ?? [];
    final rawPhotos = map['photo_slots'] as List<dynamic>? ?? [];

    return ReportActionSnapshot(
      key: map['key'] as String? ?? 'operational',
      title: map['title'] as String? ?? 'Aktivitas',
      required: map['required'] as bool? ?? false,
      scope: map['scope'] as String? ?? 'MOVEMENT',
      movementType: map['movement_type'] as String?,
      isRepeatable: map['is_repeatable'] as bool? ?? false,
      gateRule: map['gate_rule'] as String?,
      mode: map['mode'] as String?,
      fields: rawFields
          .map((f) => TemplateFieldSnapshot.fromMap(f as Map<String, dynamic>))
          .toList(),
      photoSlots: rawPhotos
          .map((p) => PhotoSlotSnapshot.fromMap(p as Map<String, dynamic>))
          .toList(),
    );
  }

  final String key;
  final String title;
  final bool required;
  final String scope;
  final String? movementType;
  final bool isRepeatable;
  final String? gateRule;
  final String? mode;
  final List<TemplateFieldSnapshot> fields;
  final List<PhotoSlotSnapshot> photoSlots;
}

class TemplateFieldSnapshot {
  const TemplateFieldSnapshot({
    required this.fieldKey,
    required this.label,
    required this.fieldType,
    this.inputType = 'text',
    this.scope = 'MOVEMENT',
    this.movementType,
    this.required = false,
    this.allowMultiple = false,
    this.isRepeatable = false,
    this.options,
    this.optionsSource,
    this.gateRule,
    this.sortOrder = 0,
    this.actionKey,
  });

  factory TemplateFieldSnapshot.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options_json'] ?? map['options'];
    List<String>? options;
    if (rawOptions is List) {
      options = rawOptions.map((e) => e.toString()).toList();
    }

    final rawKey =
        map['field_key'] as String? ??
        (map['key'] as String? ?? (map['field_name'] as String? ?? ''));
    final labelStr =
        map['label'] as String? ?? (map['field_name'] as String? ?? '');
    final resolvedKey = rawKey.isNotEmpty
        ? rawKey
        : labelStr.toLowerCase().replaceAll(RegExp(r'\s+'), '_');

    return TemplateFieldSnapshot(
      fieldKey: resolvedKey,
      label: labelStr.isNotEmpty ? labelStr : resolvedKey,
      fieldType: map['field_type'] as String? ?? 'text',
      inputType: map['input_type'] as String? ?? (map['field_type'] as String? ?? 'text'),
      scope: map['scope'] as String? ?? 'MOVEMENT',
      movementType: map['movement_type'] as String?,
      required: map['is_required'] as bool? ?? (map['required'] as bool? ?? false),
      allowMultiple: map['allow_multiple'] as bool? ?? false,
      isRepeatable: map['is_repeatable'] as bool? ?? false,
      options: options,
      optionsSource: map['options_source'] as String?,
      gateRule: map['gate_rule'] as String?,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      actionKey: map['action_key'] as String?,
    );
  }

  final String fieldKey;
  final String label;
  final String fieldType;
  final String inputType;
  final String scope;
  final String? movementType;
  final bool required;
  final bool allowMultiple;
  final bool isRepeatable;
  final List<String>? options;
  final String? optionsSource;
  final String? gateRule;
  final int sortOrder;
  final String? actionKey;
}

class PhotoSlotSnapshot {
  const PhotoSlotSnapshot({
    required this.fieldKey,
    required this.label,
    this.required = false,
    this.sortOrder = 0,
    this.actionKey,
    this.scope = 'MOVEMENT',
    this.movementType,
    this.gateRule,
    this.minPhotos = 0,
    this.maxPhotos = 1,
    this.allowMultiple = false,
  });

  factory PhotoSlotSnapshot.fromMap(Map<String, dynamic> map) {
    final rawKey =
        map['field_key'] as String? ??
        (map['key'] as String? ?? (map['field_name'] as String? ?? ''));
    final labelStr =
        map['label'] as String? ?? (map['field_name'] as String? ?? '');
    final resolvedKey = rawKey.isNotEmpty
        ? rawKey
        : labelStr.toLowerCase().replaceAll(RegExp(r'\s+'), '_');

    return PhotoSlotSnapshot(
      fieldKey: resolvedKey,
      label: labelStr.isNotEmpty ? labelStr : resolvedKey,
      required: map['is_required'] as bool? ?? (map['required'] as bool? ?? false),
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      actionKey: map['action_key'] as String?,
      scope: map['scope'] as String? ?? 'MOVEMENT',
      movementType: map['movement_type'] as String?,
      gateRule: map['gate_rule'] as String?,
      minPhotos: (map['min_photos'] as num?)?.toInt() ?? 0,
      maxPhotos: (map['max_photos'] as num?)?.toInt() ?? 1,
      allowMultiple: map['allow_multiple'] as bool? ?? false,
    );
  }

  final String fieldKey;
  final String label;
  final bool required;
  final int sortOrder;
  final String? actionKey;
  final String scope;
  final String? movementType;
  final String? gateRule;
  final int minPhotos;
  final int maxPhotos;
  final bool allowMultiple;
}

