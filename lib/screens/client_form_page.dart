import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../app/app_controller.dart';
import '../data/models.dart';
import 'avatar_widgets.dart';
import 'open_source_avatar.dart';
import 'common.dart';

/// A full-screen form keeps the controllers alive until its route is disposed.
/// The former modal forms disposed them during the closing animation.
class ClientFormPage extends StatefulWidget {
  const ClientFormPage({super.key, required this.controller, this.existing});

  final AppController controller;
  final ClientRecord? existing;

  @override
  State<ClientFormPage> createState() => _ClientFormPageState();
}

class _ClientFormPageState extends State<ClientFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController phone;
  late final TextEditingController email;
  late final TextEditingController address;
  late final TextEditingController businessName;
  late final TextEditingController document;
  late final TextEditingController notes;
  late String avatarEmoji;
  late String photoBase64;
  late String clientType;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final value = widget.existing;
    name = TextEditingController(text: value?.name ?? '');
    phone = TextEditingController(text: value?.phone ?? '');
    email = TextEditingController(text: value?.email ?? '');
    address = TextEditingController(text: value?.address ?? '');
    businessName = TextEditingController(text: value?.businessName ?? '');
    document = TextEditingController(text: value?.document ?? '');
    notes = TextEditingController(text: value?.notes ?? '');
    avatarEmoji = value?.avatarEmoji ?? 'dice:peeps:0';
    photoBase64 = value?.photoBase64 ?? '';
    clientType = value?.clientType ?? 'person';
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    businessName.dispose();
    document.dispose();
    notes.dispose();
    super.dispose();
  }


  Future<void> chooseAvatar() async {
    final chosen = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) =>
        OpenAvatarGalleryPage(selected: avatarEmoji)),
    );
    if (chosen != null && mounted) {
      setState(() {
        avatarEmoji = chosen;
        photoBase64 = '';
      });
    }
  }

  Future<void> pickPhoto() async {
    if (busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final imageFile = result.files.single;
      if (imageFile.size > 5 * 1024 * 1024) {
        throw const FormatException('Escolha uma foto com até 5 MB.');
      }
      final raw = imageFile.bytes ??
          (imageFile.path == null
              ? throw const FormatException('Não foi possível ler a foto.')
              : await File(imageFile.path!).readAsBytes());
      final decoded = img.decodeImage(raw);
      if (decoded == null) {
        throw const FormatException('Use uma imagem JPEG ou PNG válida.');
      }
      final resized = decoded.width >= decoded.height
          ? img.copyResize(decoded, width: 240)
          : img.copyResize(decoded, height: 240);
      final compressed = img.encodeJpg(resized, quality: 75);
      final base64 = base64Encode(compressed);
      if (base64.length > 400000) {
        throw const FormatException('A imagem continua grande demais.');
      }
      if (!mounted) return;
      setState(() => photoBase64 = base64);
    } catch (error) {
      if (mounted) {
        showMessage(context, error is FormatException
            ? error.message : 'Não foi possível carregar a foto.');
      }
    }
  }

  Future<void> save() async {
    if (busy || !formKey.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.controller.saveClientProfile(
        id: widget.existing?.id,
        name: name.text,
        phone: phone.text,
        email: email.text,
        address: address.text,
        clientType: clientType,
        businessName: businessName.text,
        document: clientType == 'business' ? document.text : '',
        notes: notes.text,
        avatarEmoji: avatarEmoji,
        photoBase64: photoBase64,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => busy = false);
      }
    }
  }

  Widget field({
    Key? fieldKey,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? hint,
    int lines = 1,
    String? Function(String?)? validator,
  }) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: TextFormField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: keyboardType == TextInputType.emailAddress
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          maxLines: lines,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(icon),
          ),
          validator: validator,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Editar cliente' : 'Novo cliente')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          key: const ValueKey('client_submit'),
          onPressed: busy ? null : save,
          icon: busy
              ? const SizedBox(height: 18, width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.check_circle_outline),
          label: Text(busy ? 'Salvando...' :
              (editing ? 'Salvar alterações' : 'Cadastrar cliente')),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          key: const ValueKey('client_form_list'),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  CustomerAvatar(
                    name: name.text.trim().isEmpty ? 'Cliente' : name.text,
                    emoji: avatarEmoji,
                    photoBase64: photoBase64,
                    radius: 44,
                  ),
                  const SizedBox(height: 10),
                  Text('Identificação visual',
                    style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600)),
                  const SizedBox(height: 5),
                  Text('Escolha um personagem ilustrado ou a foto do cliente',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 13),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 9,
                    runSpacing: 7,
                    children: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : chooseAvatar,
                      icon: const Icon(Icons.face_retouching_natural_outlined),
                      label: const Text('Ver galeria'),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : pickPhoto,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Escolher foto'),
                    ),
                    if (photoBase64.isNotEmpty)
                      TextButton.icon(
                        onPressed: busy ? null : () =>
                            setState(() => photoBase64 = ''),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remover foto'),
                      ),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Text('Tipo de cliente',
              style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'person',
                  label: Text('Pessoa'),
                  icon: Icon(Icons.person_outline)),
                ButtonSegment(
                  value: 'business',
                  label: Text('Empresa'),
                  icon: Icon(Icons.storefront_outlined)),
              ],
              selected: {clientType},
              onSelectionChanged: (selection) =>
                  setState(() => clientType = selection.first),
            ),
            const SizedBox(height: 18),
            field(
              fieldKey: const ValueKey('client_name_input'),
              controller: name, label: 'Nome do cliente *',
              icon: Icons.person_outline,
              validator: (value) =>
                  value == null || value.trim().isEmpty
                  ? 'Informe o nome do cliente' : null,
            ),
            if (clientType == 'business')
              field(
                controller: businessName, label: 'Nome da empresa',
                icon: Icons.business_outlined),
            field(
              controller: phone, label: 'Telefone / WhatsApp',
              icon: Icons.phone_outlined, keyboardType: TextInputType.phone,
              hint: '(00) 90000-0000'),
            Card(
              child: ExpansionTile(
                initiallyExpanded: editing,
                title: const Text('Mais informações (opcional)'),
                subtitle: const Text('E-mail, endereço, CNPJ e anotações'),
                leading: const Icon(Icons.tune_outlined),
                childrenPadding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                children: [
                  field(
                    controller: email, label: 'E-mail',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final valueTrimmed = value.trim();
                      return valueTrimmed.contains('@') &&
                              valueTrimmed.split('@').last.contains('.')
                          ? null : 'Informe um e-mail válido';
                    }),
                  field(
                    controller: address, label: 'Endereço do cliente',
                    icon: Icons.location_on_outlined,
                    hint: 'Rua, número, bairro e cidade',
                    lines: 2),
                  if (clientType == 'business')
                    field(
                      controller: document, label: 'CNPJ (opcional)',
                      icon: Icons.business_outlined,
                      keyboardType: TextInputType.text,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final cleaned = value.toUpperCase().replaceAll(
                            RegExp(r'[.\-/\s]'), '');
                        return RegExp(r'^[A-Z0-9]{12}[0-9]{2}
                  field(
                    controller: notes, label: 'Anotações sobre o cliente',
                    icon: Icons.notes_outlined,
                    hint: 'Preferências, orientações, informações úteis',
                    lines: 3),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
)
                            .hasMatch(cleaned)
                            ? null : 'CNPJ deve ter 14 caracteres';
                      }),
                  field(
                    controller: notes, label: 'Anotações sobre o cliente',
                    icon: Icons.notes_outlined,
                    hint: 'Preferências, orientações, informações úteis',
                    lines: 3),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
