import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../app/app_controller.dart';
import 'avatar_widgets.dart';
import 'common.dart';
import 'open_source_avatar.dart';

class OwnerProfilePage extends StatefulWidget {
  const OwnerProfilePage({
    super.key, required this.controller, this.firstRun = false,
  });
  final AppController controller;
  final bool firstRun;

  @override
  State<OwnerProfilePage> createState() => _OwnerProfilePageState();
}

class _OwnerProfilePageState extends State<OwnerProfilePage> {
  late final TextEditingController ownerName;
  late final TextEditingController profession;
  late final TextEditingController business;
  late final TextEditingController cnpj;
  late final TextEditingController phone;
  late final TextEditingController city;
  late String avatar;
  late String photoBase64;
  bool saving = false;

  static const jobs = <String>[
    'Eletricista', 'Encanador', 'Pedreiro', 'Pintor',
    'Mecânico', 'Técnico de informática', 'Diarista',
    'Cabeleireiro', 'Jardineiro', 'Fotógrafo',
    'Professor', 'Montador', 'Outros',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    ownerName = TextEditingController(text: c.ownerName);
    profession = TextEditingController(text: c.ownerProfession);
    business = TextEditingController(text: c.ownerBusiness);
    cnpj = TextEditingController(text: c.ownerCnpj);
    phone = TextEditingController(text: c.ownerPhone);
    city = TextEditingController(text: c.ownerCity);
    avatar = c.ownerAvatar;
    photoBase64 = c.ownerPhotoBase64;
  }

  @override
  void dispose() {
    ownerName.dispose();
    profession.dispose();
    business.dispose();
    cnpj.dispose();
    phone.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final selected = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => OpenAvatarGalleryPage(selected: avatar)),
    );
    if (selected != null && mounted) {
      setState(() {
        avatar = selected;
        photoBase64 = '';
      });
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image, allowMultiple: false, withData: true);
      if (result == null || result.files.isEmpty) return;
      final f = result.files.single;
      if (f.size > 5 * 1024 * 1024) {
        throw const FormatException('Escolha uma imagem com até 5 MB.');
      }
      final bytes = f.bytes ?? (f.path == null
          ? throw const FormatException('Não foi possível ler a imagem.')
          : await File(f.path!).readAsBytes());
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw const FormatException('Escolha uma foto JPEG ou PNG.');
      }
      final resized = decoded.width >= decoded.height
          ? img.copyResize(decoded, width: 240)
          : img.copyResize(decoded, height: 240);
      final value = base64Encode(img.encodeJpg(resized, quality: 75));
      if (value.length > 400000) {
        throw const FormatException('Foto grande demais.');
      }
      if (mounted) setState(() => photoBase64 = value);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _skip() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.controller.repository.setSetting('owner_onboarded', 'yes');
      await widget.controller.refresh();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => saving = false);
      }
    }
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.controller.saveOwnerBusiness(
        name: ownerName.text,
        avatar: avatar,
        profession: profession.text,
        business: business.text,
        cnpj: cnpj.text,
        phone: phone.text,
        city: city.text,
        photoBase64: photoBase64,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => saving = false);
      }
    }
  }

  Widget input(TextEditingController c, String label, IconData icon,
      {TextInputType? keyboard, String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: c,
      keyboardType: keyboard,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(labelText: label,
          hintText: hint, prefixIcon: Icon(icon)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.firstRun
          ? 'Bem-vindo ao Meu Ofício' : 'Meu perfil profissional')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(17, 8, 17, 14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: saving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(saving ? 'Salvando...' :
                (widget.firstRun ? 'Começar a trabalhar' : 'Salvar meu perfil')),
          )),
          if (widget.firstRun)
            TextButton(
              onPressed: saving ? null : _skip,
              child: const Text('Pular por enquanto'),
            ),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(widget.firstRun
              ? 'Vamos preparar seu espaço de trabalho'
              : 'Seu negócio, seu perfil',
            style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          const Text('Escolha o que faz e sua identificação profissional. '
              'CNPJ, contato e foto são opcionais. Não solicitamos CPF.'),
          const SizedBox(height: 20),
          Center(child: CustomerAvatar(
            name: ownerName.text,
            emoji: avatar, photoBase64: photoBase64, radius: 58,
          )),
          const SizedBox(height: 13),
          Wrap(alignment: WrapAlignment.center,
              spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: _choose,
              icon: const Icon(Icons.face_outlined),
              label: const Text('Galeria de avatares'),
            ),
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Minha foto'),
            ),
            if (photoBase64.isNotEmpty)
              TextButton.icon(
                onPressed: () => setState(() => photoBase64 = ''),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remover foto'),
              ),
          ]),
          const SizedBox(height: 22),
          input(ownerName, 'Seu nome profissional *', Icons.person_outline,
              hint: 'Ex.: João Silva'),
          input(profession, 'Qual é sua profissão?', Icons.handyman_outlined,
              hint: 'Ex.: Eletricista'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final item in jobs)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(label: Text(item),
                      onPressed: () => setState(() => profession.text = item)),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          input(business, 'Nome do negócio (opcional)',
              Icons.storefront_outlined),
          input(cnpj, 'CNPJ (opcional)', Icons.business_outlined,
              keyboard: TextInputType.text,
              hint: 'Numérico ou alfanumérico, 14 caracteres'),
          input(phone, 'Telefone comercial (opcional)', Icons.phone_outlined,
              keyboard: TextInputType.phone),
          input(city, 'Cidade / UF (opcional)', Icons.location_city_outlined),
          Text('Tudo fica salvo neste aparelho e acompanha seu backup '
              'criptografado. Você pode alterar depois em Meu perfil.',
            style: theme.textTheme.bodySmall),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
