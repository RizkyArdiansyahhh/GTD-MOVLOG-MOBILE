part of 'report_task_form_screen.dart';

extension _ReportTaskFormTaskFieldsPart on _ReportTaskFormScreenState {
  Widget _buildTaskSpecificFields() {
    // 1. Generic Operational Event Toggle for fallback or custom event_toggle
    if (_currentTask.code == 'operational' ||
        _currentTask.code == 'event_toggle') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('STATUS EVENT OPERASIONAL'),
          EventToggleFieldWidget(
            key: ValueKey('event_toggle_${_currentTask.code}'),
            fieldKey: _currentTask.code,
            label: _currentTask.title,
            enabled: !widget.isReadOnly,
            initialValue: _eventToggleValue != null
                ? jsonEncode(_eventToggleValue)
                : null,
            onChanged: (mapVal) {
              _updateState(() {
                _eventToggleValue = mapVal;
              });
            },
          ),
        ],
      );
    }

    switch (_currentTask.code) {
      case 'persiapan_kapal':
        const units = ['Mother Vessel Siap', 'Tongkang Siap', 'Tim PBM Siap'];
        const defaultEqSts = [
          'Forklift',
          'Sling (tali baja)',
          'Hook',
          'Fender',
        ];
        final customEqSts = _selectedEquipments
            .where((e) => !units.contains(e) && !defaultEqSts.contains(e))
            .toList();
        final allEqSts = [...defaultEqSts, ...customEqSts];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Kesiapan Unit'),
                  Text(
                    'Centang unit yang sudah siap di lokasi.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(units.length, (idx) {
                    final u = units[idx];
                    final selected = _selectedEquipments.contains(u);
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: widget.isReadOnly
                          ? null
                          : () {
                              _updateState(() {
                                if (selected) {
                                  _selectedEquipments.remove(u);
                                } else {
                                  _selectedEquipments.add(u);
                                }
                              });
                            },
                      child: Container(
                        margin: EdgeInsets.only(
                          bottom: idx == units.length - 1 ? 0 : 6,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 1.3 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                u,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFieldLabel('Equipment STS'),
                            Text(
                              'Pilih alat yang digunakan pada shipment ini.',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!widget.isReadOnly)
                        IconButton(
                          onPressed: _showEquipmentPickerSheet,
                          tooltip: 'Pilih / Tambah Alat',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (allEqSts
                      .where((e) => _selectedEquipments.contains(e))
                      .isEmpty)
                    Text(
                      'Belum ada alat dipilih. Tekan tombol + di kanan atas.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allEqSts
                          .where((eq) => _selectedEquipments.contains(eq))
                          .map((eq) {
                            return InputChip(
                              label: Text(eq),
                              selected: true,
                              showCheckmark: false,
                              deleteIcon: widget.isReadOnly
                                  ? null
                                  : const Icon(Icons.close_rounded, size: 16),
                              onDeleted: widget.isReadOnly
                                  ? null
                                  : () {
                                      _updateState(() {
                                        _selectedEquipments.remove(eq);
                                      });
                                    },
                              selectedColor: Colors.white,
                              backgroundColor: Colors.white,
                              labelStyle: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                              side: BorderSide(
                                color: AppColors.primary.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                              shape: const StadiumBorder(),
                            );
                          })
                          .toList(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildSlotPhotoCard(
              slotKey: 'foto_equipment_lct',
              title: 'Foto Equipment & Persiapan',
              subtitle: 'Lampirkan foto kondisi alat dan kesiapan kapal.',
            ),
          ],
        );

      case 'persiapan_port':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFieldLabel('Equipment Port'),
                            Text(
                              'Pilih alat bongkar muat yang digunakan di pelabuhan.',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!widget.isReadOnly)
                        IconButton(
                          onPressed: _showEquipmentPickerSheet,
                          tooltip: 'Pilih / Tambah Alat',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_selectedEquipments.isEmpty)
                    Text(
                      'Belum ada peralatan dipilih. Tekan tombol + untuk memilih atau menambah alat.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _selectedEquipments.map((eq) {
                        return InputChip(
                          label: Text(eq),
                          deleteIcon: widget.isReadOnly
                              ? null
                              : const Icon(Icons.close_rounded, size: 16),
                          onDeleted: widget.isReadOnly
                              ? null
                              : () {
                                  _updateState(() {
                                    _selectedEquipments.remove(eq);
                                  });
                                },
                          selectedColor: Colors.white,
                          backgroundColor: Colors.white,
                          labelStyle: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.45),
                          ),
                          shape: const StadiumBorder(),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            if (_selectedEquipments.isNotEmpty) ...[
              const SizedBox(height: 14),
              ..._selectedEquipments.map((eq) {
                final slug = eq
                    .toLowerCase()
                    .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
                    .replaceAll(RegExp(r'^_+|_+$'), '');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildSlotPhotoCard(
                    slotKey: 'foto_equipment_$slug',
                    title: 'Foto $eq',
                    subtitle: 'Lampirkan foto kondisi $eq.',
                  ),
                );
              }),
            ],
          ],
        );

      case 'preparation':
        const allEquipments = ['Forklift', 'Sling', 'Hook', 'Fender'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JENIS EQUIPMENT YANG DIPAKAI'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allEquipments.map((eq) {
                final isChecked = _selectedEquipments.contains(eq);
                return _buildOptionPill(
                  label: eq,
                  isSelected: isChecked,
                  onSelected: widget.isReadOnly
                      ? null
                      : (selected) {
                          _updateState(() {
                            if (selected) {
                              _selectedEquipments.add(eq);
                            } else {
                              _selectedEquipments.remove(eq);
                            }
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO UNTUK SETIAP EQUIPMENT YANG DIPILIH'),
            if (_selectedEquipments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Pilih minimal satu jenis equipment di atas untuk mengunggah foto.',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ..._selectedEquipments.map((eq) {
                return _buildSlotPhotoCard(
                  slotKey: 'foto_equipment_${eq.toLowerCase()}',
                  title: 'Foto Equipment $eq',
                  subtitle: 'Dokumentasi visual kelayakan alat $eq',
                );
              }),
          ],
        );

      case 'ciqp':
        return _buildCiqpAgencySection();

      case 'sandar_longside':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Konfirmasi Sandar Longside'),
                  Text(
                    'Centang saat tongkang sudah merapat di sisi Mother Vessel.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  EventToggleFieldWidget(
                    key: const ValueKey('toggle_sandar_longside'),
                    fieldKey: 'sandar_longside',
                    label: 'Tongkang Sandar Longside ke MV',
                    enabled: !widget.isReadOnly,
                    initialValue: _eventToggles['sandar_longside'] != null
                        ? jsonEncode(_eventToggles['sandar_longside'])
                        : null,
                    onChanged: (mapVal) {
                      _updateState(() => _eventToggles['sandar_longside'] = mapVal);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildSlotPhotoCard(
              slotKey: 'foto_sandar_longside',
              title: 'Foto Sandar Longside',
              subtitle: 'Dokumentasi visual tongkang merapat ke Mother Vessel',
            ),
          ],
        );

      case 'bongkar_mv':
        final hasBongkarItems = _watchHasPackingListItems();
        final bongkarUnit = _watchCargoUnit();
        final serverAlloc = _resolveMovementAllocatedQuantity();
        final allocatedQty =
            serverAlloc ??
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasBongkarItems) ...[
              _buildFieldLabel('ITEM CARGO DARI PACKING LIST'),
              _buildPackingListDropdown(),
              const SizedBox(height: AppSpacing.md),
            ],
            _buildFieldLabel('JUMLAH KARGO DIPINDAH SESI INI'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: bongkarUnit,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PROSES BONGKAR'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
              items: const ['Start', 'In Progress', 'Finished'],
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildDischargeLogsSection(
              allocatedQty: allocatedQty,
              unit: bongkarUnit,
              label: 'PROGRESS BONGKAR BERULANG (DISCHARGE LOGS)',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_progress_bongkar',
              title: 'Foto Progress Bongkar',
              subtitle:
                  'Dokumentasi proses pemindahan kargo dari Mother Vessel ke Tongkang',
            ),
          ],
        );

      case 'jadwal_sandar':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('DERMAGA PELINDO'),
            _buildBerthDropdown(),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('JADWAL SANDAR PELINDO'),
            GestureDetector(
              onTap: widget.isReadOnly
                  ? null
                  : () => _pickDateTimeForController(_textController2),
              child: AbsorbPointer(
                child: _buildTextField(
                  controller: _textController2,
                  hint: 'Pilih tanggal & jam sandar',
                  suffixIcon: AppIcons.calendar,
                ),
              ),
            ),
          ],
        );

      case 'berthing':
        if (_stepSeq == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFieldLabel('KONFIRMASI PROSES SANDAR TONGKANG'),
              EventToggleFieldWidget(
                key: const ValueKey('toggle_barge_berthing_mv'),
                fieldKey: 'barge_berthing_mv',
                label: 'Konfirmasi Proses Sandar ke Mother Vessel',
                enabled: !widget.isReadOnly,
                initialValue: _eventToggles['barge_berthing_mv'] != null
                    ? jsonEncode(_eventToggles['barge_berthing_mv'])
                    : null,
                onChanged: (mapVal) {
                  _updateState(() => _eventToggles['barge_berthing_mv'] = mapVal);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildSlotPhotoCard(
                slotKey: 'foto_proses_sandar_mv',
                title: 'Foto Proses Sandar',
                subtitle: 'Dokumentasi visual tongkang sandar ke Mother Vessel',
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('WAKTU SANDAR AKTUAL'),
            GestureDetector(
              onTap: widget.isReadOnly
                  ? null
                  : () => _pickDateTimeForController(_textController2),
              child: AbsorbPointer(
                child: _buildTextField(
                  controller: _textController2,
                  hint: 'Pilih tanggal & jam sandar aktual',
                  suffixIcon: AppIcons.calendar,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('KONFIRMASI PROSES SANDAR DI PELABUHAN PELINDO'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_berthing_pelindo'),
              fieldKey: 'berthing_pelindo',
              label: 'Konfirmasi Tongkang Tiba & Sandar di Pelindo',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['berthing_pelindo'] != null
                  ? jsonEncode(_eventToggles['berthing_pelindo'])
                  : null,
              onChanged: (mapVal) {
                _updateState(() => _eventToggles['berthing_pelindo'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_berthing_pelindo',
              title: 'Foto Berthing Pelindo',
              subtitle: 'Dokumentasi visual tongkang sandar di dermaga Pelindo',
            ),
          ],
        );

      case 'discharge_port':
        final hasDischargeItems = _watchHasPackingListItems();
        final dischargeUnit = _watchCargoUnit();
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasDischargeItems) ...[
              _buildFieldLabel('ITEM CARGO DARI PACKING LIST'),
              _buildPackingListDropdown(),
              const SizedBox(height: AppSpacing.md),
            ],
            _buildFieldLabel('STATUS BONGKAR PELABUHAN'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
              items: const ['Start', 'In Progress', 'Finished'],
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('JUMLAH KARGO DIDISCHARGE SESI INI'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: dischargeUnit,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildDischargeLogsSection(
              allocatedQty: allocatedQty,
              unit: dischargeUnit,
              label: 'PROGRESS BONGKAR PELABUHAN (DISCHARGE LOGS)',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_port',
              title: 'Foto Discharge Port',
              subtitle:
                  'Dokumentasi visual proses bongkar dari tongkang di dermaga',
            ),
          ],
        );

      case 'storage':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('LOKASI STORAGE / PENUMPUKAN'),
            _buildStorageDropdown(),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_cargo_temporary_storage',
              title: 'Foto Cargo Temporary Storage',
              subtitle: 'Dokumentasi visual kargo di area penumpukan sementara',
            ),
          ],
        );

      case 'detail_kendaraan':
      case 'vehicle':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Plat Nomor Truk'),
                  const SizedBox(height: 4),
                  widget.movementName.trim().isNotEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.borderMd,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _textController1.text.trim().isNotEmpty
                                      ? _textController1.text.trim()
                                      : widget.movementName.trim(),
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        )
                      : _buildTruckSelectionField(),
                  const SizedBox(height: AppSpacing.md),
                  _buildFieldLabel('Nama Supir'),
                  const SizedBox(height: 4),
                  _buildTextField(
                    controller: _textController2,
                    hint: 'Masukkan nama supir truk...',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_depan',
              title: 'Foto Truk Depan',
              subtitle: 'Tampak depan kendaraan beserta plat nomor.',
            ),
            const SizedBox(height: 12),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_samping',
              title: 'Foto Truk Samping',
              subtitle: 'Tampak samping bak/trailer kendaraan.',
            ),
            const SizedBox(height: 12),
            _buildSlotPhotoCard(
              slotKey: 'foto_sim_supir',
              title: 'Foto SIM Supir',
              subtitle: 'Pastikan nama dan masa berlaku terlihat jelas.',
            ),
            const SizedBox(height: 12),
            _buildSlotPhotoCard(
              slotKey: 'foto_stnk_truk',
              title: 'Foto STNK Truk',
              subtitle: 'Pastikan nomor polisi dan pajak terlihat jelas.',
            ),
            const SizedBox(height: 12),
            _buildSlotPhotoCard(
              slotKey: 'tire_photos',
              title: 'Foto Ban',
              subtitle:
                  'Foto kondisi ban truk (bisa memilih lebih dari 1 foto).',
              isMandatory: false,
            ),
          ],
        );

      case 'muat_barang':
      case 'cargo':
        final hasMuatItems = _watchHasPackingListItems();
        final isBulkMuat = _hasAnyBulkSelected;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: hasMuatItems
                  ? _buildMultiCargoList(isSite: false)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Jumlah Muatan (Opsional)'),
                        const SizedBox(height: 4),
                        _buildTextField(
                          controller: _textController1,
                          hint: 'Contoh: 1',
                          suffixText: 'Unit',
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSlotPhotoCard(
              slotKey: 'foto_muat_barang',
              title: 'Foto Muat Barang',
              subtitle: 'Dokumentasi proses pemuatan kargo ke atas truk.',
            ),
            if (isBulkMuat) ...[
              const SizedBox(height: 12),
              _buildSlotPhotoCard(
                slotKey: 'foto_tiket_timbang',
                title: 'Foto Tiket Timbang',
                subtitle:
                    'Wajib untuk muatan curah (BULK) pada tahap muat truk.',
              ),
            ],
          ],
        );

      case 'lashing':
        final isTongkang = _stepSeq == 1;
        const lashingStatuses = [
          'Sudah dilakukan & aman',
          'Perlu perkuatan sling',
          'Dalam proses pengerjaan',
        ];
        final activeLashingStatus = lashingStatuses.contains(_selectedDropdown)
            ? _selectedDropdown
            : lashingStatuses.first;
        Color lashingDotColor(String s) {
          if (s == 'Sudah dilakukan & aman') return AppColors.statusSuccess;
          if (s == 'Perlu perkuatan sling') return AppColors.statusWarning;
          return AppColors.textSecondary;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Status Lashing'),
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppRadius.borderSm,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: activeLashingStatus,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        borderRadius: AppRadius.borderMd,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textSecondary,
                        ),
                        onChanged: widget.isReadOnly
                            ? null
                            : (val) {
                                if (val != null) {
                                  _updateState(() => _selectedDropdown = val);
                                }
                              },
                        items: lashingStatuses.map((s) {
                          return DropdownMenuItem<String>(
                            value: s,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: lashingDotColor(s),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  s,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel(
                    isTongkang
                        ? 'Jenis Pengaman / Wire Sling'
                        : 'Jenis Pengaman / Belt Sling',
                  ),
                  _buildTextField(
                    controller: _textController1,
                    hint: isTongkang
                        ? 'Contoh: Rantai baja 16mm & wire rope 24mm'
                        : 'Contoh: Rantai pengikat baja & belt sling 5 ton',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildSlotPhotoCard(
              slotKey: isTongkang
                  ? 'foto_lashing_tongkang'
                  : 'foto_lashing_truk',
              title: isTongkang ? 'Foto Lashing Tongkang' : 'Foto Lashing Truk',
              subtitle: isTongkang
                  ? 'Foto penguncian muatan & wire lashing tongkang'
                  : 'Foto pengikatan muatan kargo di atas bak truk',
            ),
          ],
        );

      case 'truk_berangkat':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel(
              'KONFIRMASI KEBERANGKATAN TRUK (GPS & WAKTU OTOMATIS)',
            ),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_truk_berangkat'),
              fieldKey: 'truk_berangkat',
              label: 'Konfirmasi Truk Berangkat Menuju Site',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggleValue != null
                  ? jsonEncode(_eventToggleValue)
                  : null,
              onChanged: (mapVal) {
                _updateState(() => _eventToggleValue = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_berangkat',
              title: 'Foto Truk Berangkat',
              subtitle:
                  'Dokumentasi visual saat armada truk keluar pintu pelabuhan',
            ),
          ],
        );

      case 'surat_jalan':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR SURAT JALAN / DELIVERY ORDER'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: DO-PLB-2026-092',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('TANGGAL SURAT JALAN'),
            InkWell(
              onTap: _isSubmitting ? null : _pickDeliveryNoteDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _deliveryNoteDate != null
                            ? _formatDateDdMmYyyy(_deliveryNoteDate!)
                            : 'Pilih tanggal (DD/MM/YYYY)',
                        style: AppTypography.bodyMedium.copyWith(
                          color: _deliveryNoteDate != null
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight: _deliveryNoteDate != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (_deliveryNoteDate != null && !_isSubmitting)
                      GestureDetector(
                        onTap: () => _updateState(() => _deliveryNoteDate = null),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_surat_jalan',
              title: 'Foto Surat Jalan',
              subtitle: 'Foto fisik surat jalan resmi keberangkatan truk',
            ),
          ],
        );

      case 'cast_off':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Konfirmasi Cast Off'),
                  Text(
                    'Centang saat tongkang sudah lepas tali sandar dan siap berlayar.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  EventToggleFieldWidget(
                    key: const ValueKey('toggle_barge_cast_off'),
                    fieldKey: 'barge_cast_off',
                    label: 'Tongkang Lepas Sandar (Cast Off)',
                    enabled: !widget.isReadOnly,
                    initialValue: _eventToggleValue != null
                        ? jsonEncode(_eventToggleValue)
                        : null,
                    onChanged: (mapVal) {
                      _updateState(() => _eventToggleValue = mapVal);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildSlotPhotoCard(
              slotKey: 'foto_barge_cast_off',
              title: 'Foto Barge Cast Off',
              subtitle:
                  'Dokumentasi tongkang lepas tali sandar dari Mother Vessel',
            ),
          ],
        );

      case 'penerimaan_site':
      case 'site_delivery':
        final hasSiteItems = _watchHasPackingListItems();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel(
                    'Nama Penerima di Site (POD)',
                    isRequired: true,
                  ),
                  const SizedBox(height: 4),
                  _buildSiteRecipientField(),
                  const SizedBox(height: AppSpacing.md),
                  if (hasSiteItems)
                    _buildMultiCargoList(isSite: true)
                  else ...[
                    _buildFieldLabel('Jumlah Diterima (Opsional)'),
                    const SizedBox(height: 4),
                    _buildTextField(
                      controller: _textController1,
                      hint: 'Contoh: 1',
                      suffixText: 'Unit',
                      keyboardType: TextInputType.number,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _buildFieldLabel('Kondisi Barang Saat Diterima'),
                  const SizedBox(height: 4),
                  _buildDropdown(
                    value: _selectedDropdown,
                    items: const [
                      'LENGKAP_DAN_BAIK',
                      'RUSAK',
                      'KURANG',
                      'KEMASAN_SOBEK',
                    ],
                    onChanged: (val) {
                      if (val != null) _updateState(() => _selectedDropdown = val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSlotPhotoCard(
              slotKey: 'foto_surat_jalan_ttd_cap',
              title: 'Foto Surat Jalan TTD & Cap',
              subtitle:
                  'Foto bukti serah terima kargo bertanda tangan & berstempel cap penerima site.',
            ),
          ],
        );

      case 'discharge':
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO DIPINDAH'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: _watchCargoUnit(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PROSES BONGKAR'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
              items: const ['Start', 'In Progress', 'Finished'],
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('LAPORAN BONGKAR PER SESI'),
            const SizedBox(height: 4),
            DischargeSessionManagerWidget(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              allocatedQuantity: allocatedQty,
              photoFieldKey: 'foto_progress_bongkar',
              unit: _watchCargoUnit(),
              enabled: !widget.isReadOnly,
            ),
          ],
        );

      case 'discharge_equipment':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('LOKASI DISCHARGE EQUIPMENT'),
            _buildDropdown(
              value: _selectedDropdown.isEmpty ? 'LCT' : _selectedDropdown,
              items: const ['LCT', 'Longside Mother Vessel'],
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_equipment',
              title: 'Foto Discharge Equipment',
              subtitle: 'Foto alat bongkar muat dari LCT / Longside MV',
            ),
          ],
        );

      case 'kargo_mv':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO ON MOTHER VESSEL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 5,000.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_kargo_mv',
              title: 'Foto Kargo on Mother Vessel',
              subtitle: 'Dokumentasi visual kargo di palka / dek MV',
            ),
          ],
        );

      case 'custom_inspection':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('STATUS PEMERIKSAAN BEA CUKAI / CUSTOMS'),
            _buildDropdown(
              value: _selectedDropdown.isEmpty
                  ? 'TIDAK_DIPERLUKAN'
                  : _selectedDropdown,
              items: const ['TIDAK_DIPERLUKAN', 'PROSES', 'SELESAI'],
              onChanged: (val) {
                if (val != null) _updateState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_custom_inspection',
              title: 'Foto Custom Inspection',
              subtitle: 'Dokumentasi pemeriksaan bea cukai di pelabuhan',
              isMandatory: false,
            ),
          ],
        );

      case 'pbm_movement':
      case 'perjalanan_pbm':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel(
              'KONFIRMASI PERGERAKAN PBM (GPS & WAKTU OTOMATIS)',
            ),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_anchorage_arrival'),
              fieldKey: 'anchorage_arrival',
              label: 'PBM Tiba di Anchorage Point',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['anchorage_arrival'] != null
                  ? jsonEncode(_eventToggles['anchorage_arrival'])
                  : null,
              onChanged: (mapVal) {
                _updateState(() => _eventToggles['anchorage_arrival'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_pbm_arrival_mv'),
              fieldKey: 'pbm_arrival_mv',
              label: 'PBM Tiba di Mother Vessel',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['pbm_arrival_mv'] != null
                  ? jsonEncode(_eventToggles['pbm_arrival_mv'])
                  : null,
              onChanged: (mapVal) {
                _updateState(() => _eventToggles['pbm_arrival_mv'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_pbm_onboard_mv'),
              fieldKey: 'pbm_onboard_mv',
              label: 'PBM Onboard Mother Vessel',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['pbm_onboard_mv'] != null
                  ? jsonEncode(_eventToggles['pbm_onboard_mv'])
                  : null,
              onChanged: (mapVal) {
                _updateState(() => _eventToggles['pbm_onboard_mv'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_equipment',
              title: 'Foto Discharge Equipment',
              subtitle: 'Foto alat bongkar muat dari LCT / MV',
            ),
          ],
        );

      case 'quantity':
        final isWaterborne = _stepSeq <= 2;
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('QUANTITY / TONNAGE AKTUAL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: _watchCargoUnit(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('WAKTU PENGUKURAN / SOUNDING'),
            _buildTextField(
              controller: _textController2,
              hint: '12 Sep 2026 14:30 WIB',
              suffixIcon: AppIcons.pending,
            ),
            if (isWaterborne) ...[
              const SizedBox(height: AppSpacing.lg),
              _buildFieldLabel('LAPORAN BONGKAR PER SESI'),
              const SizedBox(height: 4),
              DischargeSessionManagerWidget(
                sessionId: widget.sessionId ?? 'session-demo',
                checkpointId: widget.checkpointId ?? 'checkpoint-demo',
                movementId: widget.movementId,
                allocatedQuantity: allocatedQty,
                photoFieldKey: 'foto_discharge_port',
                unit: _watchCargoUnit(),
                enabled: !widget.isReadOnly,
              ),
            ],
          ],
        );

      case 'dokumen':
        final isStep3 = _stepSeq == 3;
        final isStep4 = _stepSeq == 4;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR SURAT JALAN / MANIFEST'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: DO-PLB-2026-092',
            ),
            if (isStep3) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('ITEM CARGO (PACKING LIST)'),
              _buildPackingListDropdown(),
            ],
            if (isStep4) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('NAMA PENERIMA DI SITE (POD)', isRequired: true),
              _buildTextField(
                controller: _recipientController,
                hint: 'Nama PIC penerima site...',
              ),
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('KONDISI BARANG SAAT DITERIMA'),
              _buildDropdown(
                value: _selectedDropdown,
                items: const [
                  'LENGKAP_DAN_BAIK',
                  'RUSAK',
                  'KURANG',
                  'KEMASAN_SOBEK',
                ],
                onChanged: (val) {
                  if (val != null) _updateState(() => _selectedDropdown = val);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildSlotPhotoCard(
                slotKey: 'foto_surat_jalan_ttd_cap',
                title: 'Foto Surat Jalan TTD & Cap',
                subtitle:
                    'Foto fisik bukti serah terima / POD bertanda tangan dan cap',
              ),
            ],
          ],
        );

      case 'dokumentasi':
      default:
        return const SizedBox.shrink();
    }
  }

}
