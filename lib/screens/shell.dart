import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import 'clients_page.dart';
import 'finance_page.dart';
import 'home_page.dart';
import 'more_page.dart';
import 'services_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.onToggleTheme,
  });
  final AppController controller;
  final VoidCallback onToggleTheme;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    const labels = ['Início', 'Clientes', 'Serviços', 'Financeiro', 'Mais'];
    final brightness = Theme.of(context).brightness;
    final controller = widget.controller;

    return AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            titleSpacing: 20,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MEU OFÍCIO',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    letterSpacing: 1.3, fontWeight: FontWeight.bold,
                  )),
                Text(labels[tab], style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Alternar aparência',
                onPressed: widget.onToggleTheme,
                icon: Icon(brightness == Brightness.dark
                    ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: IndexedStack(
            index: tab,
            children: [
              HomePage(controller: controller, navigateTo: (n) {
                setState(() => tab = n);
              }),
              ClientsPage(controller: controller),
              ServicesPage(controller: controller),
              FinancePage(controller: controller),
              MorePage(controller: controller),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (n) => setState(() => tab = n),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home), label: 'Início'),
              NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people), label: 'Clientes'),
              NavigationDestination(
                  icon: Icon(Icons.work_outline),
                  selectedIcon: Icon(Icons.work), label: 'Serviços'),
              NavigationDestination(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  selectedIcon: Icon(Icons.account_balance_wallet),
                  label: 'Finanças'),
              NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view), label: 'Mais'),
            ],
          ),
        ),
    );
  }
}
