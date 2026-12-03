import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';


/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.people_alt_rounded, 'Items', const Color(0xFF2F6AE0), () => Perms.canRead(tItem), () => EntityListScreen(spec: specItem)),
      Module(Icons.receipt_long_rounded, 'Stock movements', const Color(0xFF2EA66B), () => Perms.canRead(tMove), () => EntityListScreen(spec: specMove, prefill: {'moveDate': dateStr(today())})),
      Module(Icons.inventory_2_rounded, 'Credit customers (khata)', const Color(0xFFF08A24), () => Perms.canRead(tCustomer), () => EntityListScreen(spec: specCustomer)),
      Module(Icons.event_note_rounded, 'Khata entries', const Color(0xFF8B6CF0), () => Perms.canRead(tKhata), () => EntityListScreen(spec: specKhata, prefill: {'entryDate': dateStr(today())})),
      Module(Icons.assignment_rounded, 'Sales and billing', const Color(0xFFE5484D), () => Perms.canRead(tSale), () => EntityListScreen(spec: specSale, prefill: {'saleDate': dateStr(today())})),
      Module(Icons.payments_rounded, 'Suppliers', const Color(0xFF0EA5C6), () => Perms.canRead(tSupplier), () => EntityListScreen(spec: specSupplier)),
      Module(Icons.build_rounded, 'Purchases and payables', const Color(0xFFF0668F), () => Perms.canRead(tPurchase), () => EntityListScreen(spec: specPurchase, prefill: {'purDate': dateStr(today())})),
      Module(Icons.folder_rounded, 'Daily accounts', const Color(0xFF6B7A90), () => Perms.canRead(tExpense), () => EntityListScreen(spec: specExpense, prefill: {'expDate': dateStr(today())})),
      Module(Icons.local_shipping_rounded, 'Day closing', const Color(0xFF2F6AE0), () => Perms.canRead(tClosing), () => EntityListScreen(spec: specClosing, prefill: {'closeDate': dateStr(today())})),

      Module(Icons.apartment_rounded, 'Branches', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tItem)) (Icons.people_alt_rounded, 'Add item', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specItem)),
      if (Perms.canWrite(tMove)) (Icons.receipt_long_rounded, 'Add stock movement', const Color(0xFF2EA66B), () => EntityEditScreen(spec: specMove, prefill: {'moveDate': dateStr(today())})),
      if (Perms.canWrite(tCustomer)) (Icons.inventory_2_rounded, 'Add credit customer', const Color(0xFFF08A24), () => EntityEditScreen(spec: specCustomer)),
      if (Perms.canWrite(tKhata)) (Icons.event_note_rounded, 'Add khata entry', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specKhata, prefill: {'entryDate': dateStr(today())})),
      if (Perms.canWrite(tSale)) (Icons.assignment_rounded, 'Add bill', const Color(0xFFE5484D), () => EntityEditScreen(spec: specSale, prefill: {'saleDate': dateStr(today())})),
      if (Perms.canWrite(tSupplier)) (Icons.payments_rounded, 'Add supplier', const Color(0xFF0EA5C6), () => EntityEditScreen(spec: specSupplier)),
      if (Perms.canWrite(tPurchase)) (Icons.build_rounded, 'Add purchase', const Color(0xFFF0668F), () => EntityEditScreen(spec: specPurchase, prefill: {'purDate': dateStr(today())})),
      if (Perms.canWrite(tExpense)) (Icons.folder_rounded, 'Add expense', const Color(0xFF6B7A90), () => EntityEditScreen(spec: specExpense, prefill: {'expDate': dateStr(today())})),

    ];
