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
  final Set<int> _openedTabs = {0};

  OrderFilter orderFilter = OrderFilter.all;
  int? focusedJob;
  int orderRequest = 0;

  void _openOrders(OrderFilter filter, {int? jobId}) {
    setState(() {
      orderFilter = filter;
      focusedJob = jobId;
      orderRequest++;
      _openedTabs.add(2);
      tab = 2;
    });
  }

  void _selectTab(int next) {
    if (next == 2) return _openOrders(OrderFilter.all);
    if (next == tab) return;
    setState(() {
      tab = next;
      _openedTabs.add(next);
    });
  }

  @override
  void initState() {
    super.initState();
    if (!widget.controller.ownerOnboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute<bool>(
              builder: (_) => OwnerProfilePage(
                controller: widget.controller,
                firstRun: true,
              ),
            ),
          );
        }
      });
    }
  }

  Future<void> _handleBack() async {
    if (tab != 0) {
      _selectTab(0);
      return;
    }
    final exit = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Sair do Meu Ofício?'),
        scrollable: true,
        content: const Text('Seus dados já salvos continuarão no aparelho.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Continuar trabalhando'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (exit == true) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Início', 'Clientes', 'Pedidos', 'Financeiro', 'Mais'];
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
            title: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'M',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 23,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MEU OFÍCIO',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          letterSpacing: 1.45,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        labels[tab],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Alternar aparência',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: IndexedStack(
            index: tab,
            children: [
              HomePage(
                controller: controller,
                navigateTo: _selectTab,
                openOrders: _openOrders,
              ),
              if (_openedTabs.contains(1))
                ClientsPage(controller: controller)
              else
                const SizedBox.shrink(),
              if (_openedTabs.contains(2))
                ServicesPage(
                  key: ValueKey(orderRequest),
                  controller: controller,
                  initialFilter: orderFilter,
                  initialJobId: focusedJob,
                )
              else
                const SizedBox.shrink(),
              if (_openedTabs.contains(3))
                FinancePage(controller: controller)
              else
                const SizedBox.shrink(),
              if (_openedTabs.contains(4))
                MorePage(controller: controller)
              else
                const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: _selectTab,
            labelBehavior:
                MediaQuery.sizeOf(context).width < 410 ||
                    MediaQuery.textScalerOf(context).scale(12) > 15
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Início',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Clientes',
              ),
              NavigationDestination(
                icon: Icon(Icons.work_outline),
                selectedIcon: Icon(Icons.work),
                label: 'Pedidos',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet),
                label: 'Finanças',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view),
                label: 'Mais',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
