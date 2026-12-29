import 'package:flutter/material.dart';

/// Mutable form row state for multi-item Packing List cargo inputs
/// (Step 3 `muat_barang` & Step 4 `penerimaan_site`).
class MultiCargoRow {
  MultiCargoRow({
    this.itemKey,
    String initialQty = '',
    this.prevSavedQty = 0.0,
  }) : qtyController = TextEditingController(text: initialQty);

  String? itemKey;
  final TextEditingController qtyController;
  double prevSavedQty;

  void dispose() {
    qtyController.dispose();
  }
}

/// Mutable form state for a single CIQP agency card (Bea Cukai, Imigrasi,
/// Karantina, Syahbandar) in Step 1.
class CiqpAgencyState {
  CiqpAgencyState({required this.agencyCode, required this.label});

  final String agencyCode;
  final String label;
  bool isRequired = true;
  String status = 'PENDING';
  bool expanded = false;
  String? updatedByName;
  String? updatedAt;
  final TextEditingController docController = TextEditingController();
  final TextEditingController validController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  final List<String> linkedPhotoIds = [];
  final List<({String path, String clientEventId})> linkedLocalPhotos = [];

  void dispose() {
    docController.dispose();
    validController.dispose();
    notesController.dispose();
  }
}
