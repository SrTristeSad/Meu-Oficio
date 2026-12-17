import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import 'backup_page.dart';
import 'documents_page.dart';
import 'document_appearance_page.dart';
import 'pix_page.dart';
import 'profile_page.dart';
import 'plugins_page.dart';
import 'avatar_widgets.dart';
import 'privacy_page.dart';
import 'about_page.dart';

/// Only functional destinations appear here. Local device synchronization
/// is deliberately kept out of the core UI and will be an optional plugin.
class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
      children: [
        InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => OwnerProfilePage(controller: controller),
            ),
          ),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
            child: Row(
              children: [
                CustomerAvatar(
                  name: controller.ownerName,
                  emoji: controller.ownerAvatar,
                  photoBase64: controller.ownerPhotoBase64,
                  radius: 28,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.ownerName.isEmpty
                            ? 'Meu perfil profissional'
                            : controller.ownerName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text('Profissão, CNPJ, nome e foto'),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_outward),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Trabalho', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.qr_code_2_rounded,
          tint: const Color(0xFF31A896),
          title: 'Pix e comprovantes',
          description: 'Cobrar pela sua chave e guardar anexos',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PixPage(controller: controller),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.picture_as_pdf_rounded,
          tint: const Color(0xFFE88B58),
          title: 'Documentos e relatórios',
          description: 'Orçamentos, recibos e PDF financeiro',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => DocumentsPage(controller: controller),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.palette_outlined,
          tint: const Color(0xFF855AB5),
          title: 'Personalizar documentos',
          description: 'Modelos, cores, logotipo e prévia dos PDFs',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => DocumentAppearancePage(controller: controller),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Seus dados', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.cloud_upload_outlined,
          tint: const Color(0xFF5B7DA4),
          title: 'Backup e restauração',
          description: 'Cópia criptografada, aparelho ou Drive',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => BackupPage(controller: controller),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.security_outlined,
          tint: const Color(0xFF477B70),
          title: 'Segurança e privacidade',
          description: 'Bloqueio do aplicativo e informações sobre seus dados',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const PrivacyPage()),
          ),
        ),
        const SizedBox(height: 18),
        Text('Extensões', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _ToolCard(
          icon: Icons.extension_outlined,
          tint: const Color(0xFF655CB5),
          title: 'Plugins gratuitos',
          description: 'Ativar ferramentas extras e gerenciar permissões',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PluginsPage(controller: controller),
            ),
          ),
        ),
        const SizedBox(height: 18),
        _ToolCard(
          icon: Icons.info_outline,
          tint: const Color(0xFF477B70),
          title: 'Sobre e licenças',
          description: 'Versão do aplicativo e código aberto',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AboutPage()),
          ),
        ),
      ],
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.description,
    required this.onTap,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 18, 15, 18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: tint.withAlpha(32),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(icon, color: theme.colorScheme.onSurface, size: 27),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(description, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.arrow_outward, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}
