import 'package:flutter/material.dart';

import '../app/release_info.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sobre o Meu Ofício')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Meu Ofício', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        const Text('Versão $appVersion'),
        const Text('Versão candidata para testes.'),
        const SizedBox(height: 16),
        const Text('Organização profissional e financeira offline.'),
        const SizedBox(height: 18),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.description_outlined),
          title: const Text('Licenças de código aberto'),
          subtitle: const Text('Bibliotecas e atribuições de terceiros'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'Meu Ofício',
            applicationVersion: appVersion,
          ),
        ),
      ],
    ),
  );
}
