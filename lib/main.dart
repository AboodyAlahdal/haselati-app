import 'package:material_ui/material_ui.dart';
import 'models/models.dart';
import 'screens/dashboard_screen.dart';
import 'screens/entries_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/entry_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HaselatiApp());
}

class HaselatiApp extends StatefulWidget {
  final AppController? controller;

  const HaselatiApp({super.key, this.controller});

  @override
  State<HaselatiApp> createState() => _HaselatiAppState();
}

class _HaselatiAppState extends State<HaselatiApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = AppController();
      _ownsController = true;
      _controller.init();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'حصيلتي',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: MainShell(controller: _controller),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  final AppController controller;

  const MainShell({super.key, required this.controller});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.isLoaded) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final pages = [
      DashboardScreen(
        controller: c,
        onOpenEntries: () => setState(() => _tabIndex = 1),
        onOpenReports: () => setState(() => _tabIndex = 2),
      ),
      EntriesScreen(controller: c),
      ReportsScreen(controller: c),
      SettingsScreen(controller: c),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      floatingActionButton: _tabIndex == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showEntrySheet(
                context,
                controller: c,
                initialType: TransactionType.income,
              ),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 3,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'إضافة عملية',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'السجل والفرز',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'التقارير',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
