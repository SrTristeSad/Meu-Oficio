import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import 'backup_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        Text('Ferramentas e configurações',
          style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        const _FutureFeature(
          icon: Icons.picture_as_pdf_outlined,
          title: 'Documentos e relatórios PDF',
          details: 'Abra Serviços para orçamento/recibo ou Finanças para relatório.'),
        const _FutureFeature(
          icon: Icons.qr_code_2_outlined,
          title: 'Pix e comprovantes',
          details: 'QR Pix direto para o profissional, em desenvolvimento'),
        Card(child: ListTile(
          leading: Icon(Icons.cloud_upload_outlined,
              color: Theme.of(context).colorScheme.primary),
          title: const Text('Backup e restauração'),
          subtitle: const Text('Cópia criptografada e Google Drive opcional'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => BackupPage(controller: controller),
          )),
        )),
        const _FutureFeature(
          icon: Icons.extension_outlined,
          title: 'Plugins de serviço',
          details: 'Núcleo preparado; loja e compras ficarão para depois'),
        const _FutureFeature(
          icon: Icons.wifi_tethering_outlined,
          title: 'Dispositivos na rede local',
          details: 'Pareamento seguro por Wi-Fi em planejamento'),
        const SizedBox(height: 18),
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.phone_android_outlined,
              color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dados neste aparelho',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text('Os dados são armazenados localmente. '
                    'Antes de desinstalar, exporte uma cópia criptografada '
                    'e confirme que ela foi salva fora do celular.'),
              ],
            )),
          ]),
        )),
      ],
    );
  }
}

class _FutureFeature extends StatelessWidget {
  const _FutureFeature({
    required this.icon, required this.title, required this.details,
  });
  final IconData icon;
  final String title;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(details),
        trailing: const Icon(Icons.schedule_outlined),
      ),
    );
  }
}
