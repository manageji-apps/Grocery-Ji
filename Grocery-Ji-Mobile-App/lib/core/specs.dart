import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tItem = 'item';
const tMove = 'move';
const tCustomer = 'customer';
const tKhata = 'khata';
const tSale = 'sale';
const tSupplier = 'supplier';
const tPurchase = 'purchase';
const tExpense = 'expense';
const tClosing = 'closing';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tItem, tMove, tCustomer, tKhata, tSale, tSupplier, tPurchase, tExpense, tClosing, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tItem, tCustomer, tSupplier, tExpense, tClosing};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const itemUnit = ['Piece', 'Kg', 'Litre', 'Pack', 'Box', 'Metre'];
const moveKind = ['Purchase', 'Sale', 'Return in', 'Return out', 'Damage', 'Count gain', 'Count loss'];
const khataKind = ['Credit given', 'Payment'];
const saleMode = ['Cash', 'UPI', 'Card', 'Bank transfer', 'Cheque', 'Other'];
const saleStatus = ['Completed', 'Held', 'Returned'];
const purchaseStatus = ['Unpaid', 'Part paid', 'Paid'];

final specUnit = Spec(
  type: tUnit, title: 'Branch', plural: 'Branches', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specItem = Spec(
  type: tItem, title: 'Item', plural: 'Items', icon: Icons.people_alt_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('category', 'Category', FT.text),
    Fld('unit', 'Unit', FT.choice, opts: itemUnit, def: 'Piece'),
    Fld('price', 'Price', FT.money),
    Fld('taxPct', 'Tax %', FT.number, def: '0'),
    Fld('stock', 'Stock', FT.number),
    Fld('reorderLevel', 'Reorder level', FT.number),
    Fld('expiry', 'Expiry', FT.date),
    Fld('localName', 'Local name', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('name')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('category'), (r.s('price').isEmpty ? '' : money(num_(r, 'price'))), r.s('stock')]),
  dateKey: 'expiry',
  descending: true,
  alert: (r) => itemAlert(r),
  beforeSave: itemBefore,
  children: [ChildDef(tMove, 'itemId', 'Stock movements')],
);

final specMove = Spec(
  type: tMove, title: 'Stock movement', plural: 'Stock movements', icon: Icons.receipt_long_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('itemId', 'Item', FT.ref, ref: tItem, req: true),
    Fld('moveDate', 'Move date', FT.date, req: true),
    Fld('kind', 'Kind', FT.choice, opts: moveKind, def: 'Sale'),
    Fld('qty', 'Qty', FT.number, req: true),
    Fld('batch', 'Batch', FT.text),
    Fld('note', 'Note', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('itemName'), r.s('kind'), r.s('qty')]),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('moveDate')), r.s('batch')]),
  dateKey: 'moveDate',
  descending: true,
  beforeSave: moveBefore,
  afterSave: moveAfter,
);

final specCustomer = Spec(
  type: tCustomer, title: 'Credit customer', plural: 'Credit customers (khata)', icon: Icons.inventory_2_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('name', 'Name', FT.text, req: true),
    Fld('mobile', 'Mobile', FT.phone),
    Fld('balance', 'Balance', FT.money),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('name')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('mobile'), (r.s('balance').isEmpty ? '' : money(num_(r, 'balance')))]),
  alert: (r) => customerAlert(r),
  beforeSave: customerBefore,
  children: [ChildDef(tKhata, 'customerId', 'Khata entries')],
);

final specKhata = Spec(
  type: tKhata, title: 'Khata entry', plural: 'Khata entries', icon: Icons.event_note_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('customerId', 'Credit customer', FT.ref, ref: tCustomer, req: true),
    Fld('entryDate', 'Entry date', FT.date, req: true),
    Fld('kind', 'Kind', FT.choice, opts: khataKind, def: 'Credit given'),
    Fld('amount', 'Amount', FT.money, req: true),
    Fld('note', 'Note', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('customerName'), r.s('kind'), (r.s('amount').isEmpty ? '' : money(num_(r, 'amount')))]),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('entryDate')), r.s('note')]),
  dateKey: 'entryDate',
  descending: true,
  beforeSave: khataBefore,
  afterSave: khataAfter,
);

final specSale = Spec(
  type: tSale, title: 'Bill', plural: 'Sales and billing', icon: Icons.assignment_rounded, color: const Color(0xFFE5484D),
  fields: [
    Fld('saleDate', 'Sale date', FT.date, req: true),
    Fld('customerId', 'Credit customer', FT.ref, ref: tCustomer),
    Fld('items', 'Items', FT.multiline),
    Fld('amount', 'Amount', FT.money),
    Fld('discount', 'Discount', FT.money),
    Fld('taxPct', 'Tax %', FT.number, def: '0'),
    Fld('total', 'Total', FT.money),
    Fld('paid', 'Paid', FT.money),
    Fld('balance', 'Balance', FT.money),
    Fld('mode', 'Mode', FT.choice, opts: saleMode, def: 'Cash'),
    Fld('status', 'Status', FT.choice, opts: saleStatus, def: 'Completed'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('customerName')]),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('saleDate')), (r.s('total').isEmpty ? '' : money(num_(r, 'total'))), (r.s('balance').isEmpty ? '' : money(num_(r, 'balance')))]),
  statusKey: 'status',
  numberPrefix: 'GRB',
  dateKey: 'saleDate',
  descending: true,
  alert: (r) => saleAlert(r),
  beforeSave: saleBefore,
);

final specSupplier = Spec(
  type: tSupplier, title: 'Supplier', plural: 'Suppliers', icon: Icons.payments_rounded, color: const Color(0xFF0EA5C6),
  fields: [
    Fld('name', 'Name', FT.text, req: true),
    Fld('mobile', 'Mobile', FT.phone),
    Fld('address', 'Address', FT.text),
    Fld('gstin', 'GSTIN', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('name')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('mobile'), r.s('address'), r.s('gstin')]),
  beforeSave: supplierBefore,
);

final specPurchase = Spec(
  type: tPurchase, title: 'Purchase', plural: 'Purchases and payables', icon: Icons.build_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('supplierId', 'Supplier', FT.ref, ref: tSupplier, req: true),
    Fld('purDate', 'Pur date', FT.date, req: true),
    Fld('invoiceNo', 'Invoice no', FT.text),
    Fld('amount', 'Amount', FT.money),
    Fld('paid', 'Paid', FT.money),
    Fld('balance', 'Balance', FT.money),
    Fld('status', 'Status', FT.choice, opts: purchaseStatus, def: 'Unpaid'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('supplierName'), r.s('invoiceNo')]),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('purDate')), (r.s('amount').isEmpty ? '' : money(num_(r, 'amount'))), (r.s('balance').isEmpty ? '' : money(num_(r, 'balance')))]),
  statusKey: 'status',
  numberPrefix: 'PUR',
  dateKey: 'purDate',
  descending: true,
  alert: (r) => purchaseAlert(r),
  beforeSave: purchaseBefore,
);

final specExpense = Spec(
  type: tExpense, title: 'Expense', plural: 'Daily accounts', icon: Icons.folder_rounded, color: const Color(0xFF6B7A90),
  fields: [
    Fld('expDate', 'Exp date', FT.date, req: true),
    Fld('head', 'Head', FT.text, req: true),
    Fld('amount', 'Amount', FT.money, req: true),
    Fld('note', 'Note', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('head')]),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('expDate')), (r.s('amount').isEmpty ? '' : money(num_(r, 'amount')))]),
  dateKey: 'expDate',
  descending: true,
);

final specClosing = Spec(
  type: tClosing, title: 'Day closing', plural: 'Day closing', icon: Icons.local_shipping_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('closeDate', 'Close date', FT.date, req: true),
    Fld('opening', 'Opening', FT.money),
    Fld('sales', 'Sales', FT.money),
    Fld('expenses', 'Expenses', FT.money),
    Fld('expected', 'Expected', FT.money),
    Fld('counted', 'Counted', FT.money),
    Fld('difference', 'Difference', FT.money),
    Fld('note', 'Note', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([fmtDate(r.s('closeDate'))]),
  subtitleOf: (r) => _joinNonEmpty([(r.s('sales').isEmpty ? '' : money(num_(r, 'sales'))), (r.s('counted').isEmpty ? '' : money(num_(r, 'counted'))), (r.s('difference').isEmpty ? '' : money(num_(r, 'difference')))]),
  dateKey: 'closeDate',
  descending: true,
  alert: (r) => closingAlert(r),
  beforeSave: closingBefore,
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tItem: specItem,
  tMove: specMove,
  tCustomer: specCustomer,
  tKhata: specKhata,
  tSale: specSale,
  tSupplier: specSupplier,
  tPurchase: specPurchase,
  tExpense: specExpense,
  tClosing: specClosing,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}

void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

double _r2(double v) => double.parse(v.toStringAsFixed(2));

double _nv(dynamic v) => double.tryParse('${v ?? ''}') ?? 0;


int itemAlert(Rec r) => num_(r, 'stock') <= 0 ? 3 : (num_(r, 'stock') <= num_(r, 'reorderLevel') ? 2 : (dateAlert(r.s('expiry'), 10)) == 3 ? 3 : ((dateAlert(r.s('expiry'), 10)) == 2 ? 2 : 1));

Future<Map<String, dynamic>?> itemBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (existing == null && '${d['name'] ?? ''}'.isNotEmpty) {
    if ((await Store.list(tItem)).any((x) => x.s('name').toLowerCase() == '${d['name'] ?? ''}'.toLowerCase())) {
      _say('This name already exists.');
      return null;
    }
  }
  return d;
}

Future<Map<String, dynamic>?> moveBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (_nv(d['qty']) <= 0) {
    _say('Quantity must be more than zero.');
    return null;
  }
  final pid = '${d['itemId'] ?? ''}';
  if (pid.isNotEmpty) {
    final p = await Store.get(pid);
    if (p != null) {
      var cur = 0.0;
      for (final c in await Store.list(tMove)) {
        if (c.s('itemId') != pid || c.id == existing?.id) continue;
        cur += _nv(c.data['qty']) * ({'Sale', 'Return out', 'Damage', 'Count loss'}.contains('${c.data['kind'] ?? ''}') ? -1 : 1);
      }
      if (cur + _nv(d['qty']) * ({'Sale', 'Return out', 'Damage', 'Count loss'}.contains('${d['kind'] ?? ''}') ? -1 : 1) < -0.0001) {
        _say('Not enough available: only ${cur.toStringAsFixed(0)} left.');
        return null;
      }
    }
  }
  return d;
}

Future<void> moveAfter(Rec rec) async {
  final pid = rec.s('itemId');
  if (pid.isNotEmpty) {
    final p = await Store.get(pid);
    if (p != null) {
      var sum = 0.0;
      for (final c in await Store.list(tMove)) {
        if (c.s('itemId') != pid) continue;
        sum += _nv(c.data['qty']) * ({'Sale', 'Return out', 'Damage', 'Count loss'}.contains('${c.data['kind'] ?? ''}') ? -1 : 1);
      }
      final nd = <String, dynamic>{...p.data, 'stock': double.parse(sum.toStringAsFixed(2))};
      final nd2 = await itemBefore(nd, p);
      if (nd2 == null) return;
      await Store.save(tItem, id: p.id, data: nd2, audit: false);
    }
  }
}

int customerAlert(Rec r) => num_(r, 'balance') > 0 ? 2 : 1;

Future<Map<String, dynamic>?> customerBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (existing == null && '${d['mobile'] ?? ''}'.isNotEmpty) {
    if ((await Store.list(tCustomer)).any((x) => x.s('mobile').toLowerCase() == '${d['mobile'] ?? ''}'.toLowerCase())) {
      _say('This mobile already exists.');
      return null;
    }
  }
  return d;
}

Future<Map<String, dynamic>?> khataBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  return d;
}

Future<void> khataAfter(Rec rec) async {
  final pid = rec.s('customerId');
  if (pid.isNotEmpty) {
    final p = await Store.get(pid);
    if (p != null) {
      var sum = 0.0;
      for (final c in await Store.list(tKhata)) {
        if (c.s('customerId') != pid) continue;
        sum += _nv(c.data['amount']) * ({'Payment'}.contains('${c.data['kind'] ?? ''}') ? -1 : 1);
      }
      final nd = <String, dynamic>{...p.data, 'balance': double.parse(sum.toStringAsFixed(2))};
      final nd2 = await customerBefore(nd, p);
      if (nd2 == null) return;
      await Store.save(tCustomer, id: p.id, data: nd2, audit: false);
    }
  }
}

int saleAlert(Rec r) {
  if ({'Returned'}.contains(r.s('status'))) return 1;
  if (num_(r, 'balance') <= 0.5) return 1;
  return dateAlert(r.s('saleDate'), 0);
}

Map<String, dynamic> _calcSale(Map<String, dynamic> d) {
  d['total'] = double.parse(((_nv(d['amount'])-_nv(d['discount']))*(1+_nv(d['taxPct'])/100)).toStringAsFixed(2));
  d['balance'] = double.parse((_nv(d['total'])-_nv(d['paid'])).toStringAsFixed(2));
  return d;
}

Future<Map<String, dynamic>?> saleBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (_nv(d['discount']) > _nv(d['amount'])) {
    _say('Discount cannot be more than the amount.');
    return null;
  }
  _calcSale(d);
  return d;
}

Future<Map<String, dynamic>?> supplierBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (existing == null && '${d['name'] ?? ''}'.isNotEmpty) {
    if ((await Store.list(tSupplier)).any((x) => x.s('name').toLowerCase() == '${d['name'] ?? ''}'.toLowerCase())) {
      _say('This name already exists.');
      return null;
    }
  }
  return d;
}

int purchaseAlert(Rec r) {
  if ({'Paid'}.contains(r.s('status'))) return 1;
  if (num_(r, 'balance') <= 0.5) return 1;
  return dateAlert(r.s('purDate'), 0);
}

Map<String, dynamic> _calcPurchase(Map<String, dynamic> d) {
  d['balance'] = double.parse((_nv(d['amount'])-_nv(d['paid'])).toStringAsFixed(2));
  return d;
}

Future<Map<String, dynamic>?> purchaseBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  _calcPurchase(d);
  d['status'] = _nv(d['balance']) <= 0.5 ? 'Paid' : (_nv(d['paid']) > 0 ? 'Part paid' : 'Unpaid');
  return d;
}

int closingAlert(Rec r) => num_(r, 'difference').abs() > 0.5 ? 3 : 1;

Map<String, dynamic> _calcClosing(Map<String, dynamic> d) {
  d['expected'] = double.parse((_nv(d['opening'])+_nv(d['sales'])-_nv(d['expenses'])).toStringAsFixed(2));
  d['difference'] = double.parse((_nv(d['counted'])-_nv(d['expected'])).toStringAsFixed(2));
  return d;
}

Future<Map<String, dynamic>?> closingBefore(Map<String, dynamic> data, Rec? existing) async {
  final d = data;
  if (existing == null && '${d['closeDate'] ?? ''}'.isNotEmpty) {
    if ((await Store.list(tClosing)).any((x) => x.s('closeDate').toLowerCase() == '${d['closeDate'] ?? ''}'.toLowerCase())) {
      _say('This close date already exists.');
      return null;
    }
  }
  _calcClosing(d);
  return d;
}