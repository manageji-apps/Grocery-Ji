import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_ji/core/app_state.dart';
import 'package:grocery_ji/core/db.dart';
import 'package:grocery_ji/core/report_data.dart';
import 'package:grocery_ji/core/store.dart';
import 'package:grocery_ji/core/util.dart';
import 'package:grocery_ji/screens/dashboard.dart';
import 'package:grocery_ji/screens/forms.dart';
import 'package:grocery_ji/screens/notifications_screen.dart';
import 'package:grocery_ji/screens/reports_screen.dart';
import 'package:grocery_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tItem: {"name": "Sample name", "code": "Sample code", "category": "Sample category", "unit": "Piece", "price": "100", "taxPct": "0", "stock": "2", "reorderLevel": "2", "expiry": "2026-12-05", "localName": "Sample local name"},
    tMove: {"moveDate": "2026-11-25", "kind": "Sale", "qty": "2", "batch": "Sample batch", "note": "Sample note"},
    tCustomer: {"name": "Sample name", "mobile": "9000000001", "balance": "100"},
    tKhata: {"entryDate": "2026-11-25", "kind": "Credit given", "amount": "100", "note": "Sample note"},
    tSale: {"saleDate": "2026-11-25", "items": "Sample note", "amount": "100", "discount": "100", "taxPct": "0", "total": "100", "paid": "100", "balance": "100", "mode": "Cash", "status": "Completed"},
    tSupplier: {"name": "Sample name", "mobile": "9000000001", "address": "Sample address", "gstin": "29ABCDE1234F1Z5"},
    tPurchase: {"purDate": "2026-11-25", "invoiceNo": "Sample invoice no", "amount": "100", "paid": "100", "balance": "100", "status": "Unpaid"},
    tExpense: {"expDate": "2026-11-25", "head": "Sample head", "amount": "100", "note": "Sample note"},
    tClosing: {"closeDate": "2026-11-25", "opening": "100", "sales": "100", "expenses": "100", "expected": "100", "counted": "100", "difference": "100", "note": "Sample note"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });
  test('item: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tItem]!);
    final d = await itemBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('move: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tMove]!);
    final d = await moveBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('customer: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tCustomer]!);
    final d = await customerBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('khata: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tKhata]!);
    final d = await khataBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('sale: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tSale]!);
    final d = await saleBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('supplier: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tSupplier]!);
    final d = await supplierBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('purchase: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tPurchase]!);
    final d = await purchaseBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
  test('closing: before-save rules accept the saved sample record', () async {
    final rec = await Store.get(ids[tClosing]!);
    final d = await closingBefore({...rec!.data}, rec);
    expect(d, isNotNull);
  });
}
