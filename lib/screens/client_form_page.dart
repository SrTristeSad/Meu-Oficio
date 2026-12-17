import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/safe_image.dart';
import '../data/models.dart';
import '../core/utils/cnpj.dart';
import 'avatar_widgets.dart';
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
  bool pickingPhoto = false;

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

  Future<void> pickPhoto() async {
    if (busy || pickingPhoto) return;
    setState(() => pickingPhoto = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: false,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final file = result.files.single;
      final value = await SafeImage.prepare(
        reportedSize: file.size,
        bytes: file.bytes,
        path: file.path,
        logo: false,
      );
      if (mounted) setState(() => photoBase64 = value);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => pickingPhoto = false);
    }
  }

  Future<void> save() async {
    if (busy || pickingPhoto || !formKey.currentState!.validate()) return;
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
          onPressed: busy || pickingPhoto ? null : save,
          icon: busy
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_circle_outline),
          label: Text(
            busy
                ? 'Salvando...'
                : (editing ? 'Salvar alterações' : 'Cadastrar cliente'),
          ),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          key: const ValueKey('client_form_list'),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
          children: [
            field(
              fieldKey: const ValueKey('client_name_input'),
              controller: name,
              label: 'Nome do cliente *',
              icon: Icons.person_outline,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Informe o nome do cliente'
                  : null,
            ),
            field(
              controller: phone,
              label: 'Telefone / WhatsApp',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              hint: '(00) 90000-0000',
            ),
            Text(
              'Tipo de cliente',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'person',
                    label: Text('Pessoa'),
                    icon: Icon(Icons.person_outline),
                  ),
                  ButtonSegment(
                    value: 'business',
                    label: Text('Empresa'),
                    icon: Icon(Icons.storefront_outlined),
                  ),
                ],
                selected: {clientType},
                onSelectionChanged: (selection) =>
                    setState(() => clientType = selection.first),
              ),
            ),
            const SizedBox(height: 18),
            if (clientType == 'business')
              field(
                controller: businessName,
                label: 'Nome da empresa',
                icon: Icons.business_outlined,
              ),
            Card(
              child: ExpansionTile(
                initiallyExpanded: editing,
                title: const Text('Mais informações (opcional)'),
                subtitle: Text(
                  clientType == 'business'
                      ? 'CNPJ, e-mail, endereço, foto e anotações'
                      : 'E-mail, endereço, foto e anotações',
                ),
                leading: const Icon(Icons.tune_outlined),
                childrenPadding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                children: [
                  field(
                    controller: email,
                    label: 'E-mail',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final valueTrimmed = value.trim();
                      return valueTrimmed.contains('@') &&
                              valueTrimmed.split('@').last.contains('.')
                          ? null
                          : 'Informe um e-mail válido';
                    },
                  ),
                  field(
                    controller: address,
                    label: 'Endereço do cliente',
                    icon: Icons.location_on_outlined,
                    hint: 'Rua, número, bairro e cidade',
                    lines: 2,
                  ),
                  if (clientType == 'business')
                    field(
                      controller: document,
                      label: 'CNPJ (opcional)',
                      icon: Icons.business_outlined,
                      keyboardType: TextInputType.text,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        return Cnpj.isValid(value)
                            ? null
                            : 'Informe um CNPJ válido';
                      },
                    ),
                  field(
                    controller: notes,
                    label: 'Anotações sobre o cliente',
                    icon: Icons.notes_outlined,
                    hint: 'Preferências, orientações, informações úteis',
                    lines: 3,
                  ),
                  const Divider(),
                  CustomerAvatar(
                    name: name.text.trim().isEmpty ? 'Cliente' : name.text,
                    emoji: avatarEmoji,
                    photoBase64: photoBase64,
                    radius: 28,
                  ),
                  OutlinedButton.icon(
                    onPressed: busy || pickingPhoto ? null : pickPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      pickingPhoto ? 'Preparando foto...' : 'Foto do cliente',
                    ),
                  ),
                  if (photoBase64.isNotEmpty)
                    TextButton.icon(
                      onPressed: busy || pickingPhoto
                          ? null
                          : () => setState(() => photoBase64 = ''),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover foto'),
                    ),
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
