import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import 'avatar_widgets.dart';
import 'common.dart';
import 'portrait_avatar.dart';

class OwnerProfilePage extends StatefulWidget {
  const OwnerProfilePage({super.key, required this.controller});
  final AppController controller;

  @override
  State<OwnerProfilePage> createState() => _OwnerProfilePageState();
}

class _OwnerProfilePageState extends State<OwnerProfilePage> {
  late final TextEditingController ownerName;
  late String avatar;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    ownerName = TextEditingController(text: widget.controller.ownerName);
    avatar = widget.controller.ownerAvatar;
  }

  @override
  void dispose() {
    ownerName.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final selected = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) =>
        PortraitGalleryPage(selected: avatar)),
    );
    if (selected != null && mounted) {
      setState(() => avatar = selected);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.controller.updateOwnerProfile(ownerName.text, avatar);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(17, 8, 17, 14),
        child: FilledButton.icon(
          onPressed: saving ? null : _save,
          icon: const Icon(Icons.check),
          label: Text(saving ? 'Salvando...' : 'Salvar meu perfil'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Center(child: CustomerAvatar(
            name: ownerName.text,
            emoji: avatar,
            photoBase64: '',
            radius: 63,
          )),
          const SizedBox(height: 14),
          Center(child: Text('O rosto do seu negócio',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900))),
          const SizedBox(height: 7),
          Center(child: Text('Escolha um personagem. '
              'Seus clientes não precisam criar conta.',
            style: theme.textTheme.bodySmall, textAlign: TextAlign.center)),
          const SizedBox(height: 14),
          Center(child: OutlinedButton.icon(
            onPressed: _choose,
            icon: const Icon(Icons.face_outlined),
            label: const Text('Escolher meu avatar'),
          )),
          const SizedBox(height: 28),
          TextField(
            controller: ownerName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nome profissional (opcional)',
              hintText: 'Ex.: João • Eletricista',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 11),
          Text('O nome aparece no painel principal. '
            'Esta identificação é salva somente no seu aparelho e '
            'acompanha o backup criptografado.',
            style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
