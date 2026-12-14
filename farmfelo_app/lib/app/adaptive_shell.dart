import 'package:farmfelo/app/app_controller.dart';
import 'package:farmfelo/app/widgets/farmfelo_ui_kit.dart';
import 'package:farmfelo/core/theme/concept06_theme.dart';
import 'package:farmfelo/features/animals/animal_screens.dart';
import 'package:farmfelo/features/dashboard/dashboard_and_farms_screens.dart';
import 'package:farmfelo/features/finance/business_finance_screens.dart';
import 'package:farmfelo/features/knowledge/knowledge_and_reports_screens.dart';
import 'package:farmfelo/features/operations/ops_and_vet_screens.dart';
import 'package:farmfelo/features/settings/backup_and_settings_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _NavItemSpec {
  const _NavItemSpec(this.module, this.icon, this.labelBn, this.labelEn);
  final FarmFeloModule module;
  final IconData icon;
  final String labelBn;
  final String labelEn;
}

const List<_NavItemSpec> _kAllModules = <_NavItemSpec>[
  _NavItemSpec(FarmFeloModule.dashboard, Icons.dashboard_outlined, 'সংক্ষিপ্ত চিত্র', 'Dashboard'),
  _NavItemSpec(FarmFeloModule.farms, Icons.agriculture_outlined, 'খামার ও শেড', 'Farms & Sheds'),
  _NavItemSpec(FarmFeloModule.livestock, Icons.pets_outlined, 'গবাদিপশু', 'Livestock'),
  _NavItemSpec(FarmFeloModule.poultry, Icons.egg_outlined, 'পোল্ট্রি', 'Poultry'),
  _NavItemSpec(FarmFeloModule.pets, Icons.favorite_outline, 'পোষা প্রাণী', 'Pets'),
  _NavItemSpec(FarmFeloModule.operations, Icons.checklist_outlined, 'প্রতিদিনের কাজ', 'Operations'),
  _NavItemSpec(FarmFeloModule.vetDesk, Icons.medical_services_outlined, 'ভেটেরিনারি ডেস্ক', 'Vet Desk'),
  _NavItemSpec(FarmFeloModule.inventory, Icons.inventory_2_outlined, 'খাদ্য ও মজুত', 'Inventory'),
  _NavItemSpec(FarmFeloModule.salesPurchases, Icons.receipt_long_outlined, 'বিক্রয় ও ক্রয়', 'Sales & Bills'),
  _NavItemSpec(FarmFeloModule.finance, Icons.account_balance_wallet_outlined, 'আর্থিক ও ঋণ', 'Finance & Loans'),
  _NavItemSpec(FarmFeloModule.employees, Icons.groups_outlined, 'কর্মী ও বেতন', 'Employees'),
  _NavItemSpec(FarmFeloModule.reports, Icons.picture_as_pdf_outlined, 'প্রতিবেদন ও রপ্তানি', 'Reports'),
  _NavItemSpec(FarmFeloModule.knowledge, Icons.menu_book_outlined, 'তথ্যভান্ডার', 'Knowledge'),
  _NavItemSpec(FarmFeloModule.backupRestore, Icons.backup_outlined, 'ব্যাকআপ ও তথ্য', 'Backup & Restore'),
  _NavItemSpec(FarmFeloModule.settings, Icons.settings_outlined, 'সেটিংস', 'Settings'),
];

/// Adaptive Concept 06 Application Shell:
/// - Desktop / Tablet Landscape (`>= 900px`): Collapsible left sidebar + topbar + `Ctrl+K` global search
/// - Android Phone / Compact (`< 900px`): 5-tab Material 3 `NavigationBar` + Quick-Action FAB + Full More Hub
class FarmFeloAdaptiveShell extends StatefulWidget {
  const FarmFeloAdaptiveShell({super.key, required this.controller});
  final FarmFeloAppController controller;

  @override
  State<FarmFeloAdaptiveShell> createState() => _FarmFeloAdaptiveShellState();
}

class _FarmFeloAdaptiveShellState extends State<FarmFeloAdaptiveShell> {
  bool _sidebarCollapsed = false;

  Widget _buildActiveBody(FarmFeloModule module) {
    final c = widget.controller;
    return switch (module) {
      FarmFeloModule.dashboard => DashboardScreen(controller: c),
      FarmFeloModule.farms => FarmsScreen(controller: c),
      FarmFeloModule.livestock => LivestockScreen(controller: c),
      FarmFeloModule.poultry => PoultryScreen(controller: c),
      FarmFeloModule.pets => PetsScreen(controller: c),
      FarmFeloModule.operations => OperationsScreen(controller: c),
      FarmFeloModule.vetDesk => VetDeskScreen(controller: c),
      FarmFeloModule.inventory => InventoryScreen(controller: c),
      FarmFeloModule.salesPurchases => SalesPurchasesScreen(controller: c),
      FarmFeloModule.finance => FinanceScreen(controller: c),
      FarmFeloModule.employees => EmployeesScreen(controller: c),
      FarmFeloModule.reports => ReportsScreen(controller: c),
      FarmFeloModule.knowledge => KnowledgeLibraryScreen(controller: c),
      FarmFeloModule.backupRestore => BackupRestoreScreen(controller: c),
      FarmFeloModule.settings => SettingsScreen(controller: c),
    };
  }

  Future<void> _showGlobalSearchDialog(BuildContext context) async {
    final s = widget.controller.strings;
    final ctrl = TextEditingController();
    String q = '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final farm = widget.controller.activeFarm;
          final animals = farm == null || q.trim().isEmpty
              ? const <dynamic>[]
              : widget.controller.animalRepo.listAnimals(farmId: farm.id, searchQuery: q, limit: 8);
          final kb = q.trim().isEmpty
              ? const <dynamic>[]
              : widget.controller.knowledgeRepo.searchDocuments(query: q, limit: 6);
          return AlertDialog(
            title: Text(s.tr('সর্বজনীন অনুসন্ধান (Ctrl+K)', 'Global Search (Ctrl+K)')),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: s.tr('প্রাণীর ট্যাগ, নাম বা রোগ (যেমন: COW-001, খুরারোগ, FMD)...', 'Search tag, animal, or disease (e.g., COW-001, FMD)...'),
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (v) => setS(() => q = v),
                  ),
                  const SizedBox(height: 12),
                  if (animals.isEmpty && kb.isEmpty)
                    Text(s.tr('অফলাইন ডেটাবেস ও তথ্যভান্ডারে খুঁজতে টাইপ করুন।', 'Type to search animals and offline veterinary library.'), style: Theme.of(context).textTheme.bodySmall)
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView(
                        shrinkWrap: true,
                        children: <Widget>[
                          ...animals.map((a) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.pets_outlined, size: 18),
                                title: Text('${a.tagCode} — ${a.nameBn}'),
                                subtitle: Text(a.speciesCode),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  widget.controller.selectModule(a.registryKind == 'pet' ? FarmFeloModule.pets : FarmFeloModule.livestock);
                                },
                              )),
                          ...kb.map((d) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.menu_book_outlined, size: 18),
                                title: Text(d.titleBn),
                                subtitle: Text(d.sourceNameBn),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  widget.controller.selectModule(FarmFeloModule.knowledge);
                                },
                              )),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
            ],
          );
        },
      ),
    );
  }

  void _showMobileMoreSheet(BuildContext context) {
    final s = widget.controller.strings;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: <Widget>[
              Text(s.tr('সকল মডিউল', 'All FarmFelo Modules'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              ..._kAllModules.map((item) => ListTile(
                    leading: Icon(item.icon, color: widget.controller.activeModule == item.module ? context.ff.brandOlive : null),
                    title: Text(s.tr(item.labelBn, item.labelEn)),
                    selected: widget.controller.activeModule == item.module,
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.controller.selectModule(item.module);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  int _mobileSelectedIndex(FarmFeloModule m) {
    return switch (m) {
      FarmFeloModule.dashboard => 0,
      FarmFeloModule.livestock || FarmFeloModule.poultry || FarmFeloModule.pets => 1,
      FarmFeloModule.operations => 2,
      FarmFeloModule.vetDesk || FarmFeloModule.knowledge => 3,
      _ => 4,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.strings;
    final tk = context.ff;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => _showGlobalSearchDialog(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: tk.bgCanvas,
          appBar: isDesktop
              ? null
              : AppBar(
                  title: const Concept06Logo(height: 28),
                  actions: <Widget>[
                    IconButton(
                      tooltip: s.search,
                      icon: const Icon(Icons.search),
                      onPressed: () => _showGlobalSearchDialog(context),
                    ),
                    TextButton(
                      onPressed: c.toggleLocale,
                      child: Text(c.isBangla ? 'EN' : 'বাংলা', style: TextStyle(color: tk.brandOlive, fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      icon: Icon(c.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                      onPressed: c.toggleThemeMode,
                    ),
                  ],
                ),
          body: isDesktop
              ? Row(
                  children: <Widget>[
                    // Concept 06 Collapsible Desktop Sidebar
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: _sidebarCollapsed ? 74 : 248,
                      decoration: BoxDecoration(
                        color: tk.bgSurface,
                        border: Border(right: BorderSide(color: tk.borderSubtle)),
                      ),
                      child: Column(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            child: Row(
                              children: <Widget>[
                                Concept06Logo(compact: _sidebarCollapsed, height: 32),
                                if (!_sidebarCollapsed) const Spacer(),
                                if (!_sidebarCollapsed)
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left, size: 20),
                                    onPressed: () => setState(() => _sidebarCollapsed = true),
                                  ),
                              ],
                            ),
                          ),
                          if (_sidebarCollapsed)
                            IconButton(
                              icon: const Icon(Icons.chevron_right, size: 20),
                              onPressed: () => setState(() => _sidebarCollapsed = false),
                            ),
                          Divider(height: 1, color: tk.borderSubtle),
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                              children: _kAllModules.map((item) {
                                final active = c.activeModule == item.module;
                                final label = s.tr(item.labelBn, item.labelEn);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Material(
                                    color: active ? tk.brandOliveSoft : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => c.selectModule(item.module),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: _sidebarCollapsed ? 14 : 12, vertical: 10),
                                        child: Row(
                                          children: <Widget>[
                                            Icon(item.icon, size: 20, color: active ? tk.brandOlive : tk.textSecondary),
                                            if (!_sidebarCollapsed) ...<Widget>[
                                              const SizedBox(width: 11),
                                              Expanded(
                                                child: Text(
                                                  label,
                                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                        color: active ? tk.brandOlive : tk.textPrimary,
                                                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                                      ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Desktop Topbar + Main Workspace
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Container(
                            height: 58,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              color: tk.bgSurface,
                              border: Border(bottom: BorderSide(color: tk.borderSubtle)),
                            ),
                            child: Row(
                              children: <Widget>[
                                if (c.farms.isNotEmpty)
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 240),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          isExpanded: true,
                                          value: c.activeFarm?.id,
                                          items: c.farms
                                              .map((f) => DropdownMenuItem<String>(
                                                    value: f.id,
                                                    child: Text(
                                                      f.nameBn,
                                                      style: Theme.of(context).textTheme.titleMedium,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ))
                                              .toList(),
                                          onChanged: (id) {
                                            if (id != null) c.selectFarm(id);
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 10),
                                FfBadge(
                                  label: s.offlineReady,
                                  foreground: tk.statusPositive,
                                  background: tk.statusPositiveBg,
                                  icon: Icons.offline_pin_outlined,
                                ),
                                const Spacer(),
                                OutlinedButton.icon(
                                  onPressed: () => _showGlobalSearchDialog(context),
                                  icon: const Icon(Icons.search, size: 17),
                                  label: Text(s.tr('খুঁজুন (Ctrl+K)', 'Search (Ctrl+K)')),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  onPressed: c.toggleLocale,
                                  child: Text(c.isBangla ? 'EN' : 'বাংলা'),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: s.tr('থিম পরিবর্তন', 'Toggle Theme'),
                                  icon: Icon(c.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                                  onPressed: c.toggleThemeMode,
                                ),
                                const SizedBox(width: 4),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 210),
                                  child: FfBadge(
                                    label: '${c.currentUser?.displayNameBn ?? ''} • ${c.isBangla ? c.actor.role.labelBn : c.actor.role.labelEn}',
                                    foreground: tk.brandInk,
                                    background: tk.bgSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(child: _buildActiveBody(c.activeModule)),
                        ],
                      ),
                    ),
                  ],
                )
              : _buildActiveBody(c.activeModule),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _mobileSelectedIndex(c.activeModule),
                  onDestinationSelected: (idx) {
                    switch (idx) {
                      case 0:
                        c.selectModule(FarmFeloModule.dashboard);
                      case 1:
                        c.selectModule(FarmFeloModule.livestock);
                      case 2:
                        c.selectModule(FarmFeloModule.operations);
                      case 3:
                        c.selectModule(FarmFeloModule.vetDesk);
                      default:
                        _showMobileMoreSheet(context);
                    }
                  },
                  destinations: <NavigationDestination>[
                    NavigationDestination(icon: const Icon(Icons.dashboard_outlined), label: s.bnavHome),
                    NavigationDestination(icon: const Icon(Icons.pets_outlined), label: s.bnavAnimals),
                    NavigationDestination(icon: const Icon(Icons.checklist_outlined), label: s.bnavOps),
                    NavigationDestination(icon: const Icon(Icons.medical_services_outlined), label: s.bnavHealth),
                    NavigationDestination(icon: const Icon(Icons.apps_outlined), label: s.bnavMore),
                  ],
                ),
        ),
      ),
    );
  }
}
