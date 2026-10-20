import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_controller.dart';
import 'clients_page.dart';
import 'finance_page.dart';
import 'home_page.dart';
import 'more_page.dart';
import 'services_page.dart';
import 'profile_page.dart';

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
  void initState() {
    super.initState();
    if (!widget.controller.ownerOnboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.push(context, MaterialPageRoute<bool>(
            builder: (_) => OwnerProfilePage(
              controller: widget.controller, firstRun: true)));
        }
      });
    }
  }

  Future<void> _handleBack() async {
    if (tab != 0) {
      setState(() => tab = 0);
      return;
    }
    final exit = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Sair do Meu Ofício?'),
        content: const Text('Seus dados já salvos continuarão no aparelho.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Continuar trabalhando')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Sair')),
        ],
      ),
    );
    if (exit == true) SystemNavigator.pop();
  }


  @override
  Widget build(BuildContext context) {
    const labels = ['Início', 'Clientes', 'Serviços', 'Financeiro', 'Mais'];
    final brightness = Theme.of(context).brightness;
    final controller = widget.controller;

    return AnimatedBuilder(
        animation: controller,
        builder: (context, _) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _handleBack();
          },
          child: Scaffold(
          appBar: AppBar(
            titleSpacing: 20,
            title: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('M',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 23, color: Colors.white))),
              ),
              const SizedBox(width: 10),
              Flexible(child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MEU OFÍCIO', maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      letterSpacing: 1.45,
                      fontWeight: FontWeight.w900)),
                  const SizedBox(height: 1),
                  Text(labels[tab], maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900)),
                ],
              )),
            ]),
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
        )),
    );
  }
}
