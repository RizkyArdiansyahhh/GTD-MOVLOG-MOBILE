part of 'report_task_form_screen.dart';

extension _ReportTaskFormCiqpPart on _ReportTaskFormScreenState {
  Widget _buildCiqpAgencySection() {
    _ensureDefaultCiqpAgencies();
    final overallStatus = _deriveCiqpOverallStatus();
    final requiredList = _ciqpAgencies.values
        .where((a) => a.isRequired)
        .toList();
    final clearedCount = requiredList
        .where((a) => a.status == 'CLEARED')
        .length;
    final progress = requiredList.isEmpty
        ? 0.0
        : clearedCount / requiredList.length;

    Color statusColor(String status) {
      switch (status) {
        case 'CLEARED':
          return AppColors.statusSuccess;
        case 'IN_PROGRESS':
          return AppColors.statusWarning;
        case 'REJECTED':
          return AppColors.statusError;
        default:
          return AppColors.textSecondary;
      }
    }

    String statusLabel(String status) {
      switch (status) {
        case 'CLEARED':
          return 'Cleared';
        case 'IN_PROGRESS':
          return 'Proses';
        case 'REJECTED':
          return 'Ditolak';
        default:
          return 'Pending';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Clean Progress Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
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
                        Text(
                          'Progress CIQP',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$clearedCount dari ${requiredList.length} instansi selesai',
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor(overallStatus).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel(overallStatus),
                      style: AppTypography.labelSmall.copyWith(
                        color: statusColor(overallStatus),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.border.withValues(alpha: 0.4),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    statusColor(overallStatus),
                  ),
                ),
              ),
              if (overallStatus != 'CLEARED') ...[
                const SizedBox(height: 8),
                Text(
                  'Perjalanan PBM terbuka otomatis setelah semua instansi aktif Cleared.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Clean Expandable Agency Cards
        ..._ciqpAgencies.values.map((agency) {
          final totalPhotos =
              agency.linkedPhotoIds.length + agency.linkedLocalPhotos.length;
          final badgeColor = agency.isRequired
              ? statusColor(agency.status)
              : AppColors.textSecondary;
          final badgeText = agency.isRequired
              ? statusLabel(agency.status)
              : 'N/A';

          final subtitleParts = <String>[];
          if (!agency.isRequired) {
            subtitleParts.add('Tidak diperlukan');
          } else {
            if (agency.docController.text.trim().isNotEmpty) {
              subtitleParts.add(agency.docController.text.trim());
            }
            if (totalPhotos > 0) {
              subtitleParts.add('$totalPhotos foto');
            }
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.borderMd,
              border: Border.all(
                color: agency.expanded
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.border,
              ),
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: AppRadius.borderMd,
                  onTap: () {
                    _updateState(() => agency.expanded = !agency.expanded);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                agency.label,
                                style: AppTypography.titleSmall.copyWith(
                                  color: agency.isRequired
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (subtitleParts.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitleParts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: AppTypography.labelSmall.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          agency.expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                if (agency.expanded)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Divider(
                          height: 1,
                          color: AppColors.border.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 12),
                        if (agency.isRequired) ...[
                          // Clean Status Dropdown
                          _buildFieldLabel('Status'),
                          _buildCiqpStatusDropdown(
                            agency: agency,
                            statusColor: statusColor,
                            statusLabel: statusLabel,
                          ),
                          const SizedBox(height: 12),

                          // 2-Column Document Number & Valid Until
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFieldLabel('No. Dokumen'),
                                    _buildTextField(
                                      controller: agency.docController,
                                      hint: 'Opsional',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildFieldLabel('Berlaku s/d'),
                                    _buildCiqpDateField(agency.validController),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildFieldLabel('Catatan'),
                          _buildTextField(
                            controller: agency.notesController,
                            hint: 'Catatan singkat (opsional)',
                          ),
                          const SizedBox(height: 12),

                          // Clean Inline Photo Strip + Single "+" Tile
                          _buildFieldLabel('Bukti Foto'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...agency.linkedPhotoIds.map((pid) {
                                final match = _ciqpAvailablePhotos
                                    .cast<Map<String, dynamic>?>()
                                    .firstWhere(
                                      (p) => p?['id']?.toString() == pid,
                                      orElse: () => null,
                                    );
                                final url =
                                    match?['photo_url']?.toString() ?? '';
                                return _buildCiqpThumb(
                                  child: url.isNotEmpty
                                      ? Image.network(
                                          url,
                                          width: 58,
                                          height: 58,
                                          fit: BoxFit.cover,
                                        )
                                      : const Icon(Icons.image_outlined),
                                  onRemove: widget.isReadOnly
                                      ? null
                                      : () => _updateState(
                                          () =>
                                              agency.linkedPhotoIds.remove(pid),
                                        ),
                                );
                              }),
                              ...agency.linkedLocalPhotos.map((lp) {
                                return _buildCiqpThumb(
                                  child: Image.file(
                                    File(lp.path),
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.cover,
                                  ),
                                  onRemove: widget.isReadOnly
                                      ? null
                                      : () => _updateState(
                                          () => agency.linkedLocalPhotos
                                              .removeWhere(
                                                (x) =>
                                                    x.clientEventId ==
                                                    lp.clientEventId,
                                              ),
                                        ),
                                );
                              }),
                              if (!widget.isReadOnly)
                                GestureDetector(
                                  onTap: () =>
                                      _openCiqpPhotoActionSheet(agency),
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_photo_alternate_outlined,
                                          size: 20,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Foto',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: AppColors.primary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (agency.updatedByName != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Diupdate oleh ${agency.updatedByName}',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ] else ...[
                          Text(
                            'Instansi ini ditandai tidak diperlukan untuk shipment ini.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (!widget.isReadOnly) ...[
                          const SizedBox(height: 10),
                          AnimatedBuilder(
                            animation: Listenable.merge([
                              for (final other in _ciqpAgencies.values)
                                if (other.agencyCode != agency.agencyCode) ...[
                                  other.docController,
                                  other.validController,
                                ],
                            ]),
                            builder: (context, _) {
                              final filledOthers = _ciqpAgencies.values
                                  .where(
                                    (other) =>
                                        other.agencyCode != agency.agencyCode &&
                                        _agencyHasSnapshotData(other),
                                  )
                                  .toList();
                              final canPull = filledOthers.isNotEmpty;

                              return Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 32),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: canPull
                                      ? () => _pullCiqpSnapshotInto(
                                          agency,
                                          filledOthers,
                                        )
                                      : null,
                                  icon: const Icon(
                                    Icons.content_paste_go_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    canPull && filledOthers.length == 1
                                        ? 'Salin dokumen & foto dari ${filledOthers.first.label}'
                                        : 'Salin dokumen & foto dari instansi lain',
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Diperlukan untuk shipment ini',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Switch.adaptive(
                                value: agency.isRequired,
                                onChanged: (val) {
                                  _updateState(() => agency.isRequired = val);
                                },
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  bool _agencyHasSnapshotData(CiqpAgencyState agency) {
    return agency.docController.text.trim().isNotEmpty ||
        agency.validController.text.trim().isNotEmpty ||
        agency.linkedPhotoIds.isNotEmpty ||
        agency.linkedLocalPhotos.isNotEmpty;
  }

  Future<void> _pullCiqpSnapshotInto(
    CiqpAgencyState target,
    List<CiqpAgencyState> filledSources,
  ) async {
    if (filledSources.isEmpty) return;

    CiqpAgencyState? selectedSource;
    if (filledSources.length == 1) {
      selectedSource = filledSources.first;
    } else {
      selectedSource = await showModalBottomSheet<CiqpAgencyState>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Salin Dokumen & Foto ke ${target.label}',
                    style: AppTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ...filledSources.map((src) {
                  final photoCount =
                      src.linkedPhotoIds.length + src.linkedLocalPhotos.length;
                  final parts = <String>[
                    if (src.docController.text.trim().isNotEmpty)
                      src.docController.text.trim(),
                    if (src.validController.text.trim().isNotEmpty)
                      src.validController.text.trim(),
                    if (photoCount > 0) '$photoCount foto',
                  ];
                  return ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(src.label),
                    subtitle: Text(parts.join(' · ')),
                    onTap: () => Navigator.of(ctx).pop(src),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
    }

    if (selectedSource == null || !mounted) return;
    final src = selectedSource;

    _updateState(() {
      if (src.docController.text.trim().isNotEmpty) {
        target.docController.text = src.docController.text.trim();
      }
      if (src.validController.text.trim().isNotEmpty) {
        target.validController.text = src.validController.text.trim();
      }
      for (final pid in src.linkedPhotoIds) {
        if (!target.linkedPhotoIds.contains(pid)) {
          target.linkedPhotoIds.add(pid);
        }
      }
      for (final lp in src.linkedLocalPhotos) {
        if (!target.linkedLocalPhotos.any(
          (x) => x.clientEventId == lp.clientEventId,
        )) {
          target.linkedLocalPhotos.add(lp);
        }
      }
    });

    GtdTopToast.show(
      context,
      title: 'Snapshot Disalin',
      description:
          'Dokumen & foto dari ${src.label} diterapkan ke ${target.label}.',
      icon: Icons.content_paste_go_outlined,
    );
  }

  Widget _buildCiqpStatusDropdown({
    required CiqpAgencyState agency,
    required Color Function(String) statusColor,
    required String Function(String) statusLabel,
  }) {
    const statuses = ['PENDING', 'IN_PROGRESS', 'CLEARED', 'REJECTED'];
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.borderSm,
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: statuses.contains(agency.status) ? agency.status : 'PENDING',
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
                    _updateState(() => agency.status = val);
                  }
                },
          items: statuses.map((st) {
            final c = statusColor(st);
            return DropdownMenuItem<String>(
              value: st,
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    statusLabel(st),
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
    );
  }

  Widget _buildCiqpDateField(TextEditingController controller) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.trim().isNotEmpty;
        return InkWell(
          borderRadius: AppRadius.borderSm,
          onTap: widget.isReadOnly
              ? null
              : () async {
                  final now = DateTime.now();
                  DateTime initial = now;
                  final parts = value.text.trim().split('/');
                  if (parts.length == 3) {
                    final d = int.tryParse(parts[0]);
                    final m = int.tryParse(parts[1]);
                    final y = int.tryParse(parts[2]);
                    if (d != null && m != null && y != null) {
                      initial = DateTime(y, m, d);
                    }
                  }
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && mounted) {
                    final dd = picked.day.toString().padLeft(2, '0');
                    final mm = picked.month.toString().padLeft(2, '0');
                    final yyyy = picked.year.toString();
                    controller.text = '$dd/$mm/$yyyy';
                  }
                },
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.borderSm,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hasText ? value.text : 'Pilih tanggal',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: hasText
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                if (hasText && !widget.isReadOnly)
                  GestureDetector(
                    onTap: () => controller.clear(),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCiqpThumb({required Widget child, VoidCallback? onRemove}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 58, height: 58, child: child),
        ),
        if (onRemove != null)
          Positioned(
            top: 3,
            right: 3,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openCiqpPhotoActionSheet(CiqpAgencyState agency) async {
    if (_ciqpAvailablePhotos.isEmpty) {
      await _pickCiqpAgencyPhoto(agency);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add_a_photo_outlined),
                title: const Text('Ambil / Upload Foto Baru'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickCiqpAgencyPhoto(agency);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(
                  'Pilih Foto yang Sudah Ada (${_ciqpAvailablePhotos.length})',
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showCiqpExistingPhotoPicker(agency);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickCiqpAgencyPhoto(CiqpAgencyState agency) async {
    if (_photoPicker.isPicking) return;
    final source = await showPhotoSourcePicker(context);
    if (source == null || !mounted) return;

    try {
      if (source == ImageSource.gallery) {
        final list = await _photoPicker.pickMultiImages();
        if (list.isNotEmpty && mounted) {
          _updateState(() {
            for (final file in list) {
              agency.linkedLocalPhotos.add((
                path: file.path,
                clientEventId: IdGenerator.generateUuid(),
              ));
            }
          });
        }
        return;
      } else {
        final picked = await _photoPicker.pickPhoto(source: source);
        if (picked != null && picked.path.isNotEmpty && mounted) {
          _updateState(() {
            agency.linkedLocalPhotos.add((
              path: picked.path,
              clientEventId: IdGenerator.generateUuid(),
            ));
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _showCiqpExistingPhotoPicker(CiqpAgencyState agency) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pilih Foto CIQP untuk ${agency.label}',
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: _ciqpAvailablePhotos.length,
                      itemBuilder: (_, idx) {
                        final p = _ciqpAvailablePhotos[idx];
                        final pid = p['id']?.toString() ?? '';
                        final url = p['photo_url']?.toString() ?? '';
                        final isSelected = agency.linkedPhotoIds.contains(pid);
                        return GestureDetector(
                          onTap: () {
                            _updateState(() {
                              if (isSelected) {
                                agency.linkedPhotoIds.remove(pid);
                              } else if (pid.isNotEmpty) {
                                agency.linkedPhotoIds.add(pid);
                              }
                            });
                            setModalState(() {});
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(url, fit: BoxFit.cover),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.black45,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    isSelected
                                        ? Icons.check
                                        : Icons.circle_outlined,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Selesai'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

}
