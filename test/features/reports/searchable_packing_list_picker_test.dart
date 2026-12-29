import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/packing_list_progress.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/packing_list_progress_card.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/packing_list_multi_select_sheet.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/searchable_packing_list_picker.dart';

void main() {
  final sampleItems = <PackingListItem>[
    const PackingListItem(
      id: 'pl-1',
      rawName: 'Excavator PC200',
      marksNumber: 'MK-EXC-001',
      quantity: 6,
      unit: 'Unit',
      measureType: 'COUNT',
      label: 'MK-EXC-001 — Excavator PC200 (6 Unit)',
    ),
    const PackingListItem(
      id: 'pl-2',
      rawName: 'Sparepart Box Hydraulic',
      marksNumber: 'MK-BOX-002',
      quantity: 12,
      unit: 'Box',
      measureType: 'COUNT',
      label: 'MK-BOX-002 — Sparepart Box Hydraulic (12 Box)',
    ),
    const PackingListItem(
      id: 'pl-3',
      rawName: 'Batu Bara Curah',
      marksNumber: null,
      quantity: 5000,
      unit: 'MT',
      measureType: 'BULK',
      label: 'Batu Bara Curah (5000 MT)',
    ),
  ];

  group('PackingListItem entity', () {
    test('parses marks_number and normalizes N/M to null', () {
      final withMarks = PackingListItem.fromMap({
        'id': '1',
        'raw_name': 'Generator Set',
        'marks_number': '  MK-GEN-009  ',
        'quantity': 2,
        'unit': 'Unit',
        'label': 'MK-GEN-009 — Generator Set (2 Unit)',
      });
      expect(withMarks.marksNumber, 'MK-GEN-009');
      expect(withMarks.displayTitle, 'MK-GEN-009');
      expect(withMarks.displaySubtitle, 'Generator Set');
      expect(withMarks.matchesQuery('gen-009'), isTrue);
      expect(withMarks.matchesQuery('generator'), isTrue);
      expect(withMarks.matchesQuery('unknown'), isFalse);

      final bulkNm = PackingListItem.fromMap({
        'id': '2',
        'raw_name': 'Batu Bara',
        'marks_number': 'N/M',
        'quantity': 1000,
        'unit': 'MT',
        'label': 'Batu Bara (1000 MT)',
      });
      expect(bulkNm.marksNumber, isNull);
      expect(bulkNm.displayTitle, 'Batu Bara');
      expect(bulkNm.displaySubtitle, isNull);
    });
  });

  group('SearchablePackingListPicker widget', () {
    testWidgets(
      'displays marksNumber as primary title and rawName as subtitle, falls back for bulk',
      (tester) async {
        PackingListItem? selected = sampleItems.first;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => SearchablePackingListPicker(
                  items: sampleItems,
                  selectedItem: selected,
                  onChanged: (val) => setState(() => selected = val),
                ),
              ),
            ),
          ),
        );

        expect(find.text('MK-EXC-001'), findsOneWidget);
        expect(find.text('Excavator PC200'), findsOneWidget);

        // Open sheet and select bulk item without marks number
        await tester.tap(find.text('MK-EXC-001'));
        await tester.pumpAndSettle();

        expect(find.text('MK-BOX-002'), findsOneWidget);
        expect(find.text('Batu Bara Curah'), findsOneWidget);

        await tester.tap(find.text('Batu Bara Curah'));
        await tester.pumpAndSettle();

        expect(selected?.id, 'pl-3');
        expect(find.text('Batu Bara Curah'), findsOneWidget);
      },
    );

    testWidgets(
      'filters live by marks number and item name, shows empty state, and invokes onChanged',
      (tester) async {
        PackingListItem? picked;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SearchablePackingListPicker(
                items: sampleItems,
                selectedItem: null,
                onChanged: (val) => picked = val,
              ),
            ),
          ),
        );

        // Open bottom sheet
        await tester.tap(find.text('Cari atau pilih nomor marking'));
        await tester.pumpAndSettle();

        // Filter by marks number (wait past 150ms debounce)
        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);
        await tester.enterText(searchField, 'MK-BOX-002');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('MK-BOX-002'), findsWidgets);
        expect(find.text('Sparepart Box Hydraulic'), findsOneWidget);
        expect(find.text('MK-EXC-001'), findsNothing);
        expect(find.text('Batu Bara Curah'), findsNothing);

        // Filter with unmatched query shows empty message
        await tester.enterText(searchField, 'TIDAK-ADA-999');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Tidak ada barang yang cocok'),
          findsOneWidget,
        );

        // Filter by item name and pick item
        await tester.enterText(searchField, 'Excavator');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(find.text('MK-EXC-001'), findsOneWidget);
        await tester.tap(find.text('MK-EXC-001'));
        await tester.pumpAndSettle();

        expect(picked?.id, 'pl-1');
        expect(picked?.marksNumber, 'MK-EXC-001');
      },
    );
  });

  group('PackingListProgressCard master card + bottom sheet', () {
    testWidgets(
      'shows compact percentage master card and opens searchable detail sheet on tap',
      (tester) async {
        final progress = PackingListProgress.fromMap({
          'session_id': 'ses-1',
          'checkpoint_id': 'chk-1',
          'checkpoint_sequence': 1,
          'stage_label': 'Bongkar MV ke Tongkang',
          'cargo_type': 'COUNT',
          'tolerance_percent': 0.5,
          'overall': {
            'calculation_mode': 'single_unit',
            'total_quantity': 10,
            'done_quantity': 6,
            'remaining_quantity': 4,
            'unit': 'Unit',
            'percentage': 60.0,
            'is_over_100': false,
            'is_within_tolerance': false,
            'status_badge': 'Dalam Proses',
          },
          'items': [
            {
              'id': 'item-1',
              'line_no': 1,
              'item_name': 'Excavator PC200',
              'marks_number': 'MK-EXC-001',
              'measure_type': 'COUNT',
              'unit': 'Unit',
              'is_active': true,
              'total_quantity': 6,
              'done_quantity': 6,
              'remaining_quantity': 0,
              'percentage': 100.0,
              'is_over_100': false,
              'is_within_tolerance': true,
              'status_badge': 'Selesai',
              'exceeds_previous_step': false,
            },
            {
              'id': 'item-2',
              'line_no': 2,
              'item_name': 'Sparepart Box',
              'marks_number': 'MK-BOX-002',
              'measure_type': 'COUNT',
              'unit': 'Unit',
              'is_active': true,
              'total_quantity': 4,
              'done_quantity': 0,
              'remaining_quantity': 4,
              'percentage': 0.0,
              'is_over_100': false,
              'is_within_tolerance': false,
              'status_badge': 'Belum Mulai',
              'exceeds_previous_step': false,
            },
          ],
          'movements': [
            {
              'id': 'mov-1',
              'movement_name': 'BG Prima 01',
              'movement_type': 'transfer',
              'status': 'in_progress',
              'allocated_quantity': 10,
              'allocated_unit': 'Unit',
              'reported_quantity': 6,
              'unit': 'Unit',
              'progress_percent': 60.0,
            },
          ],
          'warnings': const [],
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: PackingListProgressCard(progress: progress),
              ),
            ),
          ),
        );

        // Master card is compact: shows overall percentage & summary, NOT inline item rows
        expect(find.text('60%'), findsOneWidget);
        expect(find.text('Lihat rincian'), findsOneWidget);
        expect(find.text('MK-EXC-001'), findsNothing);
        expect(find.text('MK-BOX-002'), findsNothing);

        // Tapping master card opens bottom sheet with searchable items & tabs
        await tester.tap(find.text('Lihat rincian'));
        await tester.pumpAndSettle();

        expect(find.text('Rincian Packing List'), findsOneWidget);
        expect(find.text('MK-EXC-001'), findsOneWidget);
        expect(find.text('MK-BOX-002'), findsOneWidget);

        // Filter to Belum Selesai
        await tester.tap(find.text('Belum Selesai (1)'));
        await tester.pumpAndSettle();
        expect(find.text('MK-BOX-002'), findsOneWidget);
        expect(find.text('MK-EXC-001'), findsNothing);

        // Switch to Armada tab
        await tester.tap(find.text('Armada (1)'));
        await tester.pumpAndSettle();
        expect(find.text('BG Prima 01'), findsOneWidget);
      },
    );
  });

  group('showPackingListMultiSelectSheet long-press multi-select', () {
    final boxItems = <PackingListItem>[
      const PackingListItem(
        id: 'b-1',
        rawName: 'Sparepart A',
        marksNumber: 'WH-001',
        quantity: 1,
        unit: 'Box',
        measureType: 'COUNT',
        label: 'WH-001 — Sparepart A (1 Box)',
      ),
      const PackingListItem(
        id: 'b-2',
        rawName: 'Sparepart B',
        marksNumber: 'WH-002',
        quantity: 1,
        unit: 'Box',
        measureType: 'COUNT',
        label: 'WH-002 — Sparepart B (1 Box)',
      ),
      const PackingListItem(
        id: 'b-3',
        rawName: 'Excavator',
        marksNumber: 'WH-003',
        quantity: 6,
        unit: 'Unit',
        measureType: 'COUNT',
        label: 'WH-003 — Excavator (6 Unit)',
      ),
    ];

    testWidgets('single tap on 1-unit item picks immediately', (tester) async {
      List<SelectedPackingListEntry>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showPackingListMultiSelectSheet(
                    context,
                    items: boxItems,
                    maxQuantityFor: (it) => it.quantity,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('WH-001'));
      await tester.pumpAndSettle();

      expect(result, hasLength(1));
      expect(result!.first.item.id, 'b-1');
      expect(result!.first.quantity, 1.0);
    });

    testWidgets(
      'long press enters multi-select mode, toggles items, adjusts stepper qty, and submits batch',
      (tester) async {
        List<SelectedPackingListEntry>? result;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showPackingListMultiSelectSheet(
                      context,
                      items: boxItems,
                      maxQuantityFor: (it) => it.quantity,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Long-press WH-001 -> enters multi-select mode with 1 selected
        await tester.longPress(find.text('WH-001'));
        await tester.pumpAndSettle();
        expect(find.text('1 barang dipilih'), findsOneWidget);

        // Tap WH-002 and WH-003 -> toggles into multi-select batch
        await tester.tap(find.text('WH-002'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('WH-003'));
        await tester.pumpAndSettle();
        expect(find.text('3 barang dipilih'), findsOneWidget);

        // Decrement WH-003 (6 Unit -> 5 Unit) via inline stepper
        await tester.tap(find.byIcon(Icons.remove_rounded));
        await tester.pumpAndSettle();

        // Submit all 3 items at once
        await tester.tap(find.text('Tambahkan 3 Barang'));
        await tester.pumpAndSettle();

        expect(result, hasLength(3));
        expect(result![0].item.marksNumber, 'WH-001');
        expect(result![0].quantity, 1.0);
        expect(result![1].item.marksNumber, 'WH-002');
        expect(result![1].quantity, 1.0);
        expect(result![2].item.marksNumber, 'WH-003');
        expect(result![2].quantity, 5.0);
      },
    );

    testWidgets(
      'defaults to per-armada manifest tab when preferredItemIds provided and allows soft fallback to Semua',
      (tester) async {
        final parsedProgress = PackingListProgress.fromMap({
          'session_id': 'ses-1',
          'checkpoint_id': 'chk-2',
          'checkpoint_sequence': 2,
          'stage_label': 'Bongkar Tongkang',
          'cargo_type': 'COUNT',
          'tolerance_percent': 0.5,
          'overall': {
            'calculation_mode': 'single_unit',
            'percentage': 0.0,
            'is_over_100': false,
            'is_within_tolerance': false,
            'status_badge': 'Belum Mulai',
          },
          'items': const [],
          'movements': const [],
          'movement_manifests': {
            'mov-a': {
              'b-1': {
                'loaded_quantity': 1,
                'discharged_quantity': 0,
                'remaining_quantity': 1,
              },
            },
          },
          'warnings': const [],
        });

        final manifest = parsedProgress.manifestForMovement('mov-a');
        expect(manifest, isNotNull);
        expect(manifest!['b-1']?.remainingQuantity, 1.0);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showPackingListMultiSelectSheet(
                      context,
                      items: boxItems,
                      maxQuantityFor: (it) => it.quantity,
                      preferredItemIds: manifest.keys.toSet(),
                      preferredTabLabel: 'Muatan Tongkang Ini',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Default tab shows only this barge's item (WH-001), hiding other barges' items
        expect(find.text('Muatan Tongkang Ini (1)'), findsOneWidget);
        expect(find.text('Semua (3)'), findsOneWidget);
        expect(find.text('WH-001'), findsOneWidget);
        expect(find.text('WH-002'), findsNothing);
        expect(find.text('WH-003'), findsNothing);

        // Soft fallback: tapping Semua (3) exposes all items without blocking PIC
        await tester.tap(find.text('Semua (3)'));
        await tester.pumpAndSettle();
        expect(find.text('WH-001'), findsOneWidget);
        expect(find.text('WH-002'), findsOneWidget);
        expect(find.text('WH-003'), findsOneWidget);
      },
    );
  });
}
