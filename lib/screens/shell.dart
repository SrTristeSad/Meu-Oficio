import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../app/design.dart';
import 'clients_page.dart';
import 'finance_page.dart';
import 'home_page.dart';
import 'more_page.dart';
import 'services_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});
  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  bool? darkOverride;

  @override
  Widget build(BuildContext context) {
    const labels = ['Início', 'Clientes', 'Serviços', 'Financeiro', 'Mais'];
    final brightness = darkOverride == null
        ? MediaQuery.platformBrightnessOf(context)
        : (darkOverride! ? Brightness.dark : Brightness.light);
    final controller = widget.controller;

    // Themes are controlled at the page root; all tabs share the same data.
    return Theme(
      data: OfDesign.theme(brightness),
      child: AnimatedBuilder(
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
                onPressed: () {
                  setState(() => darkOverride = brightness != Brightness.dark);
                },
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
      ),
    );
  }
}
