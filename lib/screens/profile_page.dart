import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/safe_image.dart';
import 'avatar_widgets.dart';
import 'common.dart';

class OwnerProfilePage extends StatefulWidget {
  const OwnerProfilePage({
    super.key,
    required this.controller,
    this.firstRun = false,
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
  bool pickingPhoto = false;

  static const jobs = <String>[
    'Açougueiro',
    'Advogado',
    'Agricultor',
    'Alfaiate',
    'Arquiteto',
    'Artesão',
    'Barbeiro',
    'Borracheiro',
    'Cabeleireiro',
    'Carpinteiro',
    'Chaveiro',
    'Confeiteiro',
    'Contador',
    'Costureira',
    'Cuidador',
    'Dedetizador',
    'Designer',
    'Diarista',
    'Eletricista',
    'Encanador',
    'Enfermeiro',
    'Entregador',
    'Esteticista',
    'Faxineiro',
    'Fisioterapeuta',
    'Fotógrafo',
    'Garçom',
    'Jardineiro',
    'Lavador de carros',
    'Marceneiro',
    'Maquiador',
    'Mecânico',
    'Montador de móveis',
    'Motorista',
    'Nutricionista',
    'Pedreiro',
    'Pintor',
    'Pizzaiolo',
    'Professor',
    'Programador',
    'Psicólogo',
    'Refrigerista',
    'Serralheiro',
    'Soldador',
    'Técnico de celulares',
    'Técnico de informática',
    'Técnico de refrigeração',
    'Técnico em eletrônica',
    'Vidraceiro',
    'Veterinário',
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

  Future<void> _pickPhoto() async {
    if (saving || pickingPhoto) return;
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

  Future<void> _skip() async {
    if (saving || pickingPhoto) return;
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
    if (saving || pickingPhoto) return;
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

  Widget input(
    TextEditingController c,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    String? hint,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: c,
      keyboardType: keyboard,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.firstRun
              ? 'Bem-vindo ao Meu Ofício'
              : 'Meu perfil profissional',
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(17, 8, 17, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: saving || pickingPhoto ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(
                  saving
                      ? 'Salvando...'
                      : (widget.firstRun
                            ? 'Começar a trabalhar'
                            : 'Salvar meu perfil'),
                ),
              ),
            ),
            if (widget.firstRun)
              TextButton(
                onPressed: saving || pickingPhoto ? null : _skip,
                child: const Text('Pular por enquanto'),
              ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            widget.firstRun
                ? 'Vamos preparar seu espaço de trabalho'
                : 'Seu negócio, seu perfil',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const SizedBox(height: 20),
          Center(
            child: CustomerAvatar(
              name: ownerName.text,
              emoji: avatar,
              photoBase64: photoBase64,
              radius: 58,
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: saving || pickingPhoto ? null : _pickPhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(pickingPhoto ? 'Preparando foto...' : 'Minha foto'),
              ),
              if (photoBase64.isNotEmpty)
                TextButton.icon(
                  onPressed: saving || pickingPhoto
                      ? null
                      : () => setState(() => photoBase64 = ''),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover foto'),
                ),
            ],
          ),
          const SizedBox(height: 22),
          input(
            ownerName,
            'Seu nome profissional *',
            Icons.person_outline,
            hint: 'Ex.: João Silva',
          ),
          input(
            profession,
            'Qual é sua profissão?',
            Icons.handyman_outlined,
            hint: 'Ex.: Eletricista',
          ),
          ExpansionTile(
            title: const Text('Profissões disponíveis'),
            children: [
              SizedBox(
                height: 210,
                child: ListView.builder(
                  itemCount: jobs.length,
                  itemBuilder: (context, index) => ListTile(
                    dense: true,
                    title: Text(jobs[index]),
                    onTap: () => setState(() => profession.text = jobs[index]),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          input(
            business,
            'Nome do negócio (opcional)',
            Icons.storefront_outlined,
          ),
          input(
            cnpj,
            'CNPJ (opcional)',
            Icons.business_outlined,
            keyboard: TextInputType.text,
            hint: 'Numérico ou alfanumérico, 14 caracteres',
          ),
          input(
            phone,
            'Telefone comercial (opcional)',
            Icons.phone_outlined,
            keyboard: TextInputType.phone,
          ),
          input(city, 'Cidade / UF (opcional)', Icons.location_city_outlined),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
