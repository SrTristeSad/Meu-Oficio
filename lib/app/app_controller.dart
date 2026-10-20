import 'package:flutter/foundation.dart';

import '../data/management_repository.dart';
import '../data/models.dart';
import '../core/utils/cnpj.dart';
import '../core/extensions/plugin_manager.dart';

enum ChartPeriod { week, month, year }

class ChartPoint {
  const ChartPoint(this.label, this.income, this.expense);
  final String label;
  final int income;
  final int expense;
}

class AppController extends ChangeNotifier {
  AppController(this.repository);

  final ManagementRepository repository;
  late final PluginManager plugins = PluginManager(repository);

  List<ClientRecord> clients = const [];
  List<ServiceTemplate> templates = const [];
  List<JobRecord> jobs = const [];
  List<FinanceEntry> entries = const [];
  String ownerName = '';
  String ownerAvatar = 'dice:peeps:0';
  String ownerProfession = '';
  String ownerBusiness = '';
  String ownerCnpj = '';
  String ownerPhone = '';
  String ownerCity = '';
  String ownerPhotoBase64 = '';
  String documentBrand = '';
  String documentFooter = '';
  String documentColor = '186A60';
  String documentLayout = 'classic';
  String documentLogoBase64 = '';
  bool ownerOnboarded = false;
  List<String> customCategories = const [];

  @override
  void dispose() {
    plugins.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    clients = await repository.clients();
    templates = await repository.serviceTemplates();
    jobs = await repository.jobs();
    entries = await repository.entries();
    final settings = await repository.settingsSnapshot();
    String value(String key) => settings[key] ?? '';
    ownerName = value('owner_name');
    final savedAvatar = value('owner_avatar');
    ownerAvatar = savedAvatar.isEmpty ? 'dice:peeps:0' : savedAvatar;
    ownerProfession = value('owner_profession');
    ownerBusiness = value('owner_business');
    ownerCnpj = value('owner_cnpj');
    ownerPhone = value('owner_phone');
    ownerCity = value('owner_city');
    ownerPhotoBase64 = value('owner_photo_base64');
    documentBrand = value('document_brand');
    documentFooter = value('document_footer');
    final savedColor = value('document_color');
    documentColor = RegExp(r'^[0-9a-fA-F]{6}    ownerOnboarded = value('owner_onboarded') == 'yes';
    final categories = value('custom_categories');
    customCategories = categories.isEmpty ? const [] :
        categories.split('|').where((c) => c.isNotEmpty).toList();
    notifyListeners();
  }

  Future<void> addClient(String name, String phone, String notes) async {
    await repository.addClient(name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> addJob(String title, int priceCents, int? clientId,
      String notes) async {
    await repository.addJob(
      title: title,
      priceCents: priceCents,
      clientId: clientId,
      notes: notes,
    );
    await refresh();
  }

  Future<void> updateClient(int id, String name, String phone, String notes) async {
    await repository.updateClient(id: id, name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> updateJob(int id, String title, int priceCents,
      int? clientId, String notes) async {
    await repository.updateJob(id: id, title: title, priceCents: priceCents,
        clientId: clientId, notes: notes);
    await refresh();
  }


  Future<void> saveClientProfile({
    int? id,
    required String name,
    required String phone,
    required String notes,
    required String email,
    required String address,
    required String clientType,
    required String businessName,
    required String document,
    required String avatarEmoji,
    required String photoBase64,
  }) async {
    if (id == null) {
      await repository.addClient(
        name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    } else {
      await repository.updateClient(
        id: id, name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    }
    await refresh();
  }

  Future<void> saveServiceProfile({
    int? id,
    required String title,
    required int priceCents,
    required int? clientId,
    int? templateId,
    required String notes,
    required String iconEmoji,
    required String category,
    required String materials,
    required String location,
    required int? scheduledAt,
    List<JobMaterial> materialItems = const [],
  }) async {
    if (id == null) {
      await repository.addJob(
        title: title, priceCents: priceCents, clientId: clientId,
        templateId: templateId, notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    } else {
      await repository.updateJob(
        id: id, title: title, priceCents: priceCents, clientId: clientId,
        notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    }
    await refresh();
  }



  Future<void> saveTemplate({
    int? id, required String title, required int priceCents,
    required String notes, required String iconEmoji,
    required String category, required String materials,
    required List<JobMaterial> materialItems,
  }) async {
    await repository.saveServiceTemplate(
      id: id, title: title, priceCents: priceCents,
      notes: notes, iconEmoji: iconEmoji, category: category,
      materials: materials, materialItems: materialItems,
    );
    await refresh();
  }

  Future<void> saveOwnerBusiness({
    required String name, required String avatar,
    required String profession, required String business,
    required String cnpj, required String phone, required String city,
    required String photoBase64,
    String? documentBrand,
    String? documentFooter,
    String? documentColor,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Informe seu nome profissional.');
    final clean = Cnpj.normalize(cnpj);
    if (clean.isNotEmpty && !Cnpj.isValid(clean)) {
      throw ArgumentError('Informe um CNPJ válido, numérico ou alfanumérico.');
    }
    if (name.trim().length > 120 || profession.trim().length > 120 ||
        business.trim().length > 120 || phone.trim().length > 70 ||
        city.trim().length > 120) {
      throw ArgumentError('Uma das informações está longa demais.');
    }
    if (photoBase64.length > 400000) throw ArgumentError('Foto muito grande.');
    if (documentBrand != null && documentBrand.trim().length > 100) {
      throw ArgumentError('Nome do cabeçalho muito longo.');
    }
    if (documentFooter != null && documentFooter.trim().length > 180) {
      throw ArgumentError('Rodapé muito longo.');
    }
    if (documentColor != null &&
        !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(documentColor)) {
      throw ArgumentError('Cor do documento inválida.');
    }
    await repository.setSettings(<String, String>{
      'owner_name': name, 'owner_avatar': avatar,
      'owner_profession': profession, 'owner_business': business,
      'owner_cnpj': clean, 'owner_phone': phone,
      'owner_city': city, 'owner_photo_base64': photoBase64,
      'owner_onboarded': 'yes',
      if (documentBrand != null) 'document_brand': documentBrand,
      if (documentFooter != null) 'document_footer': documentFooter,
      if (documentColor != null) 'document_color': documentColor,
    });
    await refresh();
  }

  /// Saves one consistent visual design for budgets, receipts and reports.
  /// Kept separate from the professional profile and its onboarding flow.
  Future<void> saveDocumentAppearance({
    required String brand,
    required String footer,
    required String color,
    required String layout,
    required String logoBase64,
  }) async {
    if (brand.trim().length > 100 || footer.trim().length > 180) {
      throw ArgumentError('Texto de personalização muito longo.');
    }
    if (!RegExp(r'^[0-9a-fA-F]{6}
    final clean = category.trim();
    if (clean.isEmpty || clean.length > 45 || clean.contains('|')) {
      throw ArgumentError('Informe uma categoria válida.');
    }
    if (customCategories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    await repository.setSetting('custom_categories',
        [...customCategories, clean].join('|'));
    await refresh();
  }

  Future<void> updateOwnerProfile(String name, String avatar) async {
    if (name.trim().length > 70) throw ArgumentError('Nome muito longo.');
    await repository.setSetting('owner_name', name);
    await repository.setSetting('owner_avatar', avatar);
    await refresh();
  }

  Future<int> recordMaterialOutflow(int jobId) async {
    final total = await repository.recordProviderMaterialOutflow(jobId);
    await refresh();
    return total;
  }

  Future<void> addProof({
    required int jobId,
    required String fileName,
    required String mimeType,
    required String base64Content,
  }) async {
    await repository.addProof(
        jobId: jobId, filename: fileName, mimeType: mimeType,
        base64Content: base64Content);
    notifyListeners();
  }

  Future<void> removeProof(int proofId) async {
    await repository.deleteProof(proofId);
    notifyListeners();
  }

  Future<void> voidEntry(int id, String reason) async {
    await repository.voidEntry(id, reason);
    await refresh();
  }

  Future<void> updateJobStatus(int id, String status) async {
    await repository.updateJobStatus(id, status);
    await refresh();
  }

  Future<void> addEntry(String type, int cents, String note,
      {int? jobId}) async {
    await repository.addEntry(
        type: type, amountCents: cents, note: note, jobId: jobId);
    await refresh();
  }

  Future<void> registerPayment(int jobId, int cents) async {
    await repository.registerJobPayment(jobId: jobId, amountCents: cents);
    await refresh();
  }

  bool _thisMonth(int epoch) {
    final date = DateTime.fromMillisecondsSinceEpoch(epoch);
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  int get monthIncome => entries
      .where((e) => !e.isVoid && e.type == 'income' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthExpense => entries
      .where((e) => !e.isVoid && e.type == 'expense' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthResult => monthIncome - monthExpense;

  int amountFor(ChartPeriod period, String type) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    return entries.where((e) => !e.isVoid && e.type == type &&
        e.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, e) => sum + e.amountCents);
  }

  int materialExpenseFor(ChartPeriod period) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    final ids = jobs.expand((job) => job.materialItems)
        .where((item) => item.expenseEntryId != null)
        .map((item) => item.expenseEntryId).toSet();
    return entries.where((entry) => ids.contains(entry.id) &&
        !entry.isVoid && entry.type == 'expense' &&
        entry.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, entry) => sum + entry.amountCents);
  }

  int get receivables =>
      jobs.fold(0, (sum, job) => sum + job.outstandingCents);

  int get activeJobs => jobs.where((j) => j.status == 'open').length;

  List<ChartPoint> chart(ChartPeriod period) {
    final now = DateTime.now();
    final labels = <String>[];
    final starts = <DateTime>[];
    final ends = <DateTime>[];
    if (period == ChartPeriod.week) {
      final monday =
          DateTime(now.year, now.month, now.day - (now.weekday - 1));
      const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
      for (var i = 0; i < 7; i++) {
        final start = monday.add(Duration(days: i));
        starts.add(start);
        ends.add(start.add(const Duration(days: 1)));
        labels.add(weekdays[i]);
      }
    } else if (period == ChartPeriod.month) {
      const months = [
        'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
        'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
      ];
      for (var i = 5; i >= 0; i--) {
        final start = DateTime(now.year, now.month - i);
        starts.add(start);
        ends.add(DateTime(start.year, start.month + 1));
        labels.add(months[start.month - 1]);
      }
    } else {
      for (var i = 3; i >= 0; i--) {
        final year = now.year - i;
        starts.add(DateTime(year));
        ends.add(DateTime(year + 1));
        labels.add('$year');
      }
    }

    return List.generate(starts.length, (index) {
      final beginning = starts[index].millisecondsSinceEpoch;
      final ending = ends[index].millisecondsSinceEpoch;
      var income = 0;
      var expense = 0;
      for (final entry in entries) {
        if (entry.isVoid || entry.createdAt < beginning || entry.createdAt >= ending) continue;
        if (entry.type == 'income') {
          income += entry.amountCents;
        } else {
          expense += entry.amountCents;
        }
      }
      return ChartPoint(labels[index], income, expense);
    });
  }
}
).hasMatch(savedColor)
        ? savedColor : '186A60';
    final savedLayout = value('document_layout');
    documentLayout = {'classic', 'modern', 'minimal'}.contains(savedLayout)
        ? savedLayout : 'classic';
    documentLogoBase64 = value('document_logo_base64');
    ownerOnboarded = value('owner_onboarded') == 'yes';
    final categories = value('custom_categories');
    customCategories = categories.isEmpty ? const [] :
        categories.split('|').where((c) => c.isNotEmpty).toList();
    notifyListeners();
  }

  Future<void> addClient(String name, String phone, String notes) async {
    await repository.addClient(name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> addJob(String title, int priceCents, int? clientId,
      String notes) async {
    await repository.addJob(
      title: title,
      priceCents: priceCents,
      clientId: clientId,
      notes: notes,
    );
    await refresh();
  }

  Future<void> updateClient(int id, String name, String phone, String notes) async {
    await repository.updateClient(id: id, name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> updateJob(int id, String title, int priceCents,
      int? clientId, String notes) async {
    await repository.updateJob(id: id, title: title, priceCents: priceCents,
        clientId: clientId, notes: notes);
    await refresh();
  }


  Future<void> saveClientProfile({
    int? id,
    required String name,
    required String phone,
    required String notes,
    required String email,
    required String address,
    required String clientType,
    required String businessName,
    required String document,
    required String avatarEmoji,
    required String photoBase64,
  }) async {
    if (id == null) {
      await repository.addClient(
        name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    } else {
      await repository.updateClient(
        id: id, name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    }
    await refresh();
  }

  Future<void> saveServiceProfile({
    int? id,
    required String title,
    required int priceCents,
    required int? clientId,
    int? templateId,
    required String notes,
    required String iconEmoji,
    required String category,
    required String materials,
    required String location,
    required int? scheduledAt,
    List<JobMaterial> materialItems = const [],
  }) async {
    if (id == null) {
      await repository.addJob(
        title: title, priceCents: priceCents, clientId: clientId,
        templateId: templateId, notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    } else {
      await repository.updateJob(
        id: id, title: title, priceCents: priceCents, clientId: clientId,
        notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    }
    await refresh();
  }



  Future<void> saveTemplate({
    int? id, required String title, required int priceCents,
    required String notes, required String iconEmoji,
    required String category, required String materials,
    required List<JobMaterial> materialItems,
  }) async {
    await repository.saveServiceTemplate(
      id: id, title: title, priceCents: priceCents,
      notes: notes, iconEmoji: iconEmoji, category: category,
      materials: materials, materialItems: materialItems,
    );
    await refresh();
  }

  Future<void> saveOwnerBusiness({
    required String name, required String avatar,
    required String profession, required String business,
    required String cnpj, required String phone, required String city,
    required String photoBase64,
    String? documentBrand,
    String? documentFooter,
    String? documentColor,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Informe seu nome profissional.');
    final clean = Cnpj.normalize(cnpj);
    if (clean.isNotEmpty && !Cnpj.isValid(clean)) {
      throw ArgumentError('Informe um CNPJ válido, numérico ou alfanumérico.');
    }
    if (name.trim().length > 120 || profession.trim().length > 120 ||
        business.trim().length > 120 || phone.trim().length > 70 ||
        city.trim().length > 120) {
      throw ArgumentError('Uma das informações está longa demais.');
    }
    if (photoBase64.length > 400000) throw ArgumentError('Foto muito grande.');
    if (documentBrand != null && documentBrand.trim().length > 100) {
      throw ArgumentError('Nome do cabeçalho muito longo.');
    }
    if (documentFooter != null && documentFooter.trim().length > 180) {
      throw ArgumentError('Rodapé muito longo.');
    }
    if (documentColor != null &&
        !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(documentColor)) {
      throw ArgumentError('Cor do documento inválida.');
    }
    await repository.setSettings(<String, String>{
      'owner_name': name, 'owner_avatar': avatar,
      'owner_profession': profession, 'owner_business': business,
      'owner_cnpj': clean, 'owner_phone': phone,
      'owner_city': city, 'owner_photo_base64': photoBase64,
      'owner_onboarded': 'yes',
      if (documentBrand != null) 'document_brand': documentBrand,
      if (documentFooter != null) 'document_footer': documentFooter,
      if (documentColor != null) 'document_color': documentColor,
    });
    await refresh();
  }

  Future<void> addCategory(String category) async {
    final clean = category.trim();
    if (clean.isEmpty || clean.length > 45 || clean.contains('|')) {
      throw ArgumentError('Informe uma categoria válida.');
    }
    if (customCategories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    await repository.setSetting('custom_categories',
        [...customCategories, clean].join('|'));
    await refresh();
  }

  Future<void> updateOwnerProfile(String name, String avatar) async {
    if (name.trim().length > 70) throw ArgumentError('Nome muito longo.');
    await repository.setSetting('owner_name', name);
    await repository.setSetting('owner_avatar', avatar);
    await refresh();
  }

  Future<int> recordMaterialOutflow(int jobId) async {
    final total = await repository.recordProviderMaterialOutflow(jobId);
    await refresh();
    return total;
  }

  Future<void> addProof({
    required int jobId,
    required String fileName,
    required String mimeType,
    required String base64Content,
  }) async {
    await repository.addProof(
        jobId: jobId, filename: fileName, mimeType: mimeType,
        base64Content: base64Content);
    notifyListeners();
  }

  Future<void> removeProof(int proofId) async {
    await repository.deleteProof(proofId);
    notifyListeners();
  }

  Future<void> voidEntry(int id, String reason) async {
    await repository.voidEntry(id, reason);
    await refresh();
  }

  Future<void> updateJobStatus(int id, String status) async {
    await repository.updateJobStatus(id, status);
    await refresh();
  }

  Future<void> addEntry(String type, int cents, String note,
      {int? jobId}) async {
    await repository.addEntry(
        type: type, amountCents: cents, note: note, jobId: jobId);
    await refresh();
  }

  Future<void> registerPayment(int jobId, int cents) async {
    await repository.registerJobPayment(jobId: jobId, amountCents: cents);
    await refresh();
  }

  bool _thisMonth(int epoch) {
    final date = DateTime.fromMillisecondsSinceEpoch(epoch);
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  int get monthIncome => entries
      .where((e) => !e.isVoid && e.type == 'income' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthExpense => entries
      .where((e) => !e.isVoid && e.type == 'expense' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthResult => monthIncome - monthExpense;

  int amountFor(ChartPeriod period, String type) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    return entries.where((e) => !e.isVoid && e.type == type &&
        e.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, e) => sum + e.amountCents);
  }

  int materialExpenseFor(ChartPeriod period) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    final ids = jobs.expand((job) => job.materialItems)
        .where((item) => item.expenseEntryId != null)
        .map((item) => item.expenseEntryId).toSet();
    return entries.where((entry) => ids.contains(entry.id) &&
        !entry.isVoid && entry.type == 'expense' &&
        entry.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, entry) => sum + entry.amountCents);
  }

  int get receivables =>
      jobs.fold(0, (sum, job) => sum + job.outstandingCents);

  int get activeJobs => jobs.where((j) => j.status == 'open').length;

  List<ChartPoint> chart(ChartPeriod period) {
    final now = DateTime.now();
    final labels = <String>[];
    final starts = <DateTime>[];
    final ends = <DateTime>[];
    if (period == ChartPeriod.week) {
      final monday =
          DateTime(now.year, now.month, now.day - (now.weekday - 1));
      const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
      for (var i = 0; i < 7; i++) {
        final start = monday.add(Duration(days: i));
        starts.add(start);
        ends.add(start.add(const Duration(days: 1)));
        labels.add(weekdays[i]);
      }
    } else if (period == ChartPeriod.month) {
      const months = [
        'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
        'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
      ];
      for (var i = 5; i >= 0; i--) {
        final start = DateTime(now.year, now.month - i);
        starts.add(start);
        ends.add(DateTime(start.year, start.month + 1));
        labels.add(months[start.month - 1]);
      }
    } else {
      for (var i = 3; i >= 0; i--) {
        final year = now.year - i;
        starts.add(DateTime(year));
        ends.add(DateTime(year + 1));
        labels.add('$year');
      }
    }

    return List.generate(starts.length, (index) {
      final beginning = starts[index].millisecondsSinceEpoch;
      final ending = ends[index].millisecondsSinceEpoch;
      var income = 0;
      var expense = 0;
      for (final entry in entries) {
        if (entry.isVoid || entry.createdAt < beginning || entry.createdAt >= ending) continue;
        if (entry.type == 'income') {
          income += entry.amountCents;
        } else {
          expense += entry.amountCents;
        }
      }
      return ChartPoint(labels[index], income, expense);
    });
  }
}
).hasMatch(color)) {
      throw ArgumentError('Escolha uma cor válida.');
    }
    if (!{'classic', 'modern', 'minimal'}.contains(layout)) {
      throw ArgumentError('Modelo de documento inválido.');
    }
    if (logoBase64.length > 160000) {
      throw ArgumentError('Logotipo muito grande.');
    }
    await repository.setSettings({
      'document_brand': brand.trim(),
      'document_footer': footer.trim(),
      'document_color': color.toUpperCase(),
      'document_layout': layout,
      'document_logo_base64': logoBase64,
    });
    await refresh();
  }

  Future<void> addCategory(String category) async {
    final clean = category.trim();
    if (clean.isEmpty || clean.length > 45 || clean.contains('|')) {
      throw ArgumentError('Informe uma categoria válida.');
    }
    if (customCategories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    await repository.setSetting('custom_categories',
        [...customCategories, clean].join('|'));
    await refresh();
  }

  Future<void> updateOwnerProfile(String name, String avatar) async {
    if (name.trim().length > 70) throw ArgumentError('Nome muito longo.');
    await repository.setSetting('owner_name', name);
    await repository.setSetting('owner_avatar', avatar);
    await refresh();
  }

  Future<int> recordMaterialOutflow(int jobId) async {
    final total = await repository.recordProviderMaterialOutflow(jobId);
    await refresh();
    return total;
  }

  Future<void> addProof({
    required int jobId,
    required String fileName,
    required String mimeType,
    required String base64Content,
  }) async {
    await repository.addProof(
        jobId: jobId, filename: fileName, mimeType: mimeType,
        base64Content: base64Content);
    notifyListeners();
  }

  Future<void> removeProof(int proofId) async {
    await repository.deleteProof(proofId);
    notifyListeners();
  }

  Future<void> voidEntry(int id, String reason) async {
    await repository.voidEntry(id, reason);
    await refresh();
  }

  Future<void> updateJobStatus(int id, String status) async {
    await repository.updateJobStatus(id, status);
    await refresh();
  }

  Future<void> addEntry(String type, int cents, String note,
      {int? jobId}) async {
    await repository.addEntry(
        type: type, amountCents: cents, note: note, jobId: jobId);
    await refresh();
  }

  Future<void> registerPayment(int jobId, int cents) async {
    await repository.registerJobPayment(jobId: jobId, amountCents: cents);
    await refresh();
  }

  bool _thisMonth(int epoch) {
    final date = DateTime.fromMillisecondsSinceEpoch(epoch);
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  int get monthIncome => entries
      .where((e) => !e.isVoid && e.type == 'income' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthExpense => entries
      .where((e) => !e.isVoid && e.type == 'expense' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthResult => monthIncome - monthExpense;

  int amountFor(ChartPeriod period, String type) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    return entries.where((e) => !e.isVoid && e.type == type &&
        e.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, e) => sum + e.amountCents);
  }

  int materialExpenseFor(ChartPeriod period) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    final ids = jobs.expand((job) => job.materialItems)
        .where((item) => item.expenseEntryId != null)
        .map((item) => item.expenseEntryId).toSet();
    return entries.where((entry) => ids.contains(entry.id) &&
        !entry.isVoid && entry.type == 'expense' &&
        entry.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, entry) => sum + entry.amountCents);
  }

  int get receivables =>
      jobs.fold(0, (sum, job) => sum + job.outstandingCents);

  int get activeJobs => jobs.where((j) => j.status == 'open').length;

  List<ChartPoint> chart(ChartPeriod period) {
    final now = DateTime.now();
    final labels = <String>[];
    final starts = <DateTime>[];
    final ends = <DateTime>[];
    if (period == ChartPeriod.week) {
      final monday =
          DateTime(now.year, now.month, now.day - (now.weekday - 1));
      const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
      for (var i = 0; i < 7; i++) {
        final start = monday.add(Duration(days: i));
        starts.add(start);
        ends.add(start.add(const Duration(days: 1)));
        labels.add(weekdays[i]);
      }
    } else if (period == ChartPeriod.month) {
      const months = [
        'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
        'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
      ];
      for (var i = 5; i >= 0; i--) {
        final start = DateTime(now.year, now.month - i);
        starts.add(start);
        ends.add(DateTime(start.year, start.month + 1));
        labels.add(months[start.month - 1]);
      }
    } else {
      for (var i = 3; i >= 0; i--) {
        final year = now.year - i;
        starts.add(DateTime(year));
        ends.add(DateTime(year + 1));
        labels.add('$year');
      }
    }

    return List.generate(starts.length, (index) {
      final beginning = starts[index].millisecondsSinceEpoch;
      final ending = ends[index].millisecondsSinceEpoch;
      var income = 0;
      var expense = 0;
      for (final entry in entries) {
        if (entry.isVoid || entry.createdAt < beginning || entry.createdAt >= ending) continue;
        if (entry.type == 'income') {
          income += entry.amountCents;
        } else {
          expense += entry.amountCents;
        }
      }
      return ChartPoint(labels[index], income, expense);
    });
  }
}
).hasMatch(savedColor)
        ? savedColor : '186A60';
    final savedLayout = value('document_layout');
    documentLayout = {'classic', 'modern', 'minimal'}.contains(savedLayout)
        ? savedLayout : 'classic';
    documentLogoBase64 = value('document_logo_base64');
    ownerOnboarded = value('owner_onboarded') == 'yes';
    final categories = value('custom_categories');
    customCategories = categories.isEmpty ? const [] :
        categories.split('|').where((c) => c.isNotEmpty).toList();
    notifyListeners();
  }

  Future<void> addClient(String name, String phone, String notes) async {
    await repository.addClient(name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> addJob(String title, int priceCents, int? clientId,
      String notes) async {
    await repository.addJob(
      title: title,
      priceCents: priceCents,
      clientId: clientId,
      notes: notes,
    );
    await refresh();
  }

  Future<void> updateClient(int id, String name, String phone, String notes) async {
    await repository.updateClient(id: id, name: name, phone: phone, notes: notes);
    await refresh();
  }

  Future<void> updateJob(int id, String title, int priceCents,
      int? clientId, String notes) async {
    await repository.updateJob(id: id, title: title, priceCents: priceCents,
        clientId: clientId, notes: notes);
    await refresh();
  }


  Future<void> saveClientProfile({
    int? id,
    required String name,
    required String phone,
    required String notes,
    required String email,
    required String address,
    required String clientType,
    required String businessName,
    required String document,
    required String avatarEmoji,
    required String photoBase64,
  }) async {
    if (id == null) {
      await repository.addClient(
        name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    } else {
      await repository.updateClient(
        id: id, name: name, phone: phone, notes: notes,
        email: email, address: address, clientType: clientType,
        businessName: businessName, document: document,
        avatarEmoji: avatarEmoji, photoBase64: photoBase64,
      );
    }
    await refresh();
  }

  Future<void> saveServiceProfile({
    int? id,
    required String title,
    required int priceCents,
    required int? clientId,
    int? templateId,
    required String notes,
    required String iconEmoji,
    required String category,
    required String materials,
    required String location,
    required int? scheduledAt,
    List<JobMaterial> materialItems = const [],
  }) async {
    if (id == null) {
      await repository.addJob(
        title: title, priceCents: priceCents, clientId: clientId,
        templateId: templateId, notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    } else {
      await repository.updateJob(
        id: id, title: title, priceCents: priceCents, clientId: clientId,
        notes: notes, iconEmoji: iconEmoji, category: category,
        materials: materials, location: location, scheduledAt: scheduledAt,
        materialItems: materialItems,
      );
    }
    await refresh();
  }



  Future<void> saveTemplate({
    int? id, required String title, required int priceCents,
    required String notes, required String iconEmoji,
    required String category, required String materials,
    required List<JobMaterial> materialItems,
  }) async {
    await repository.saveServiceTemplate(
      id: id, title: title, priceCents: priceCents,
      notes: notes, iconEmoji: iconEmoji, category: category,
      materials: materials, materialItems: materialItems,
    );
    await refresh();
  }

  Future<void> saveOwnerBusiness({
    required String name, required String avatar,
    required String profession, required String business,
    required String cnpj, required String phone, required String city,
    required String photoBase64,
    String? documentBrand,
    String? documentFooter,
    String? documentColor,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Informe seu nome profissional.');
    final clean = Cnpj.normalize(cnpj);
    if (clean.isNotEmpty && !Cnpj.isValid(clean)) {
      throw ArgumentError('Informe um CNPJ válido, numérico ou alfanumérico.');
    }
    if (name.trim().length > 120 || profession.trim().length > 120 ||
        business.trim().length > 120 || phone.trim().length > 70 ||
        city.trim().length > 120) {
      throw ArgumentError('Uma das informações está longa demais.');
    }
    if (photoBase64.length > 400000) throw ArgumentError('Foto muito grande.');
    if (documentBrand != null && documentBrand.trim().length > 100) {
      throw ArgumentError('Nome do cabeçalho muito longo.');
    }
    if (documentFooter != null && documentFooter.trim().length > 180) {
      throw ArgumentError('Rodapé muito longo.');
    }
    if (documentColor != null &&
        !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(documentColor)) {
      throw ArgumentError('Cor do documento inválida.');
    }
    await repository.setSettings(<String, String>{
      'owner_name': name, 'owner_avatar': avatar,
      'owner_profession': profession, 'owner_business': business,
      'owner_cnpj': clean, 'owner_phone': phone,
      'owner_city': city, 'owner_photo_base64': photoBase64,
      'owner_onboarded': 'yes',
      if (documentBrand != null) 'document_brand': documentBrand,
      if (documentFooter != null) 'document_footer': documentFooter,
      if (documentColor != null) 'document_color': documentColor,
    });
    await refresh();
  }

  Future<void> addCategory(String category) async {
    final clean = category.trim();
    if (clean.isEmpty || clean.length > 45 || clean.contains('|')) {
      throw ArgumentError('Informe uma categoria válida.');
    }
    if (customCategories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    await repository.setSetting('custom_categories',
        [...customCategories, clean].join('|'));
    await refresh();
  }

  Future<void> updateOwnerProfile(String name, String avatar) async {
    if (name.trim().length > 70) throw ArgumentError('Nome muito longo.');
    await repository.setSetting('owner_name', name);
    await repository.setSetting('owner_avatar', avatar);
    await refresh();
  }

  Future<int> recordMaterialOutflow(int jobId) async {
    final total = await repository.recordProviderMaterialOutflow(jobId);
    await refresh();
    return total;
  }

  Future<void> addProof({
    required int jobId,
    required String fileName,
    required String mimeType,
    required String base64Content,
  }) async {
    await repository.addProof(
        jobId: jobId, filename: fileName, mimeType: mimeType,
        base64Content: base64Content);
    notifyListeners();
  }

  Future<void> removeProof(int proofId) async {
    await repository.deleteProof(proofId);
    notifyListeners();
  }

  Future<void> voidEntry(int id, String reason) async {
    await repository.voidEntry(id, reason);
    await refresh();
  }

  Future<void> updateJobStatus(int id, String status) async {
    await repository.updateJobStatus(id, status);
    await refresh();
  }

  Future<void> addEntry(String type, int cents, String note,
      {int? jobId}) async {
    await repository.addEntry(
        type: type, amountCents: cents, note: note, jobId: jobId);
    await refresh();
  }

  Future<void> registerPayment(int jobId, int cents) async {
    await repository.registerJobPayment(jobId: jobId, amountCents: cents);
    await refresh();
  }

  bool _thisMonth(int epoch) {
    final date = DateTime.fromMillisecondsSinceEpoch(epoch);
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  int get monthIncome => entries
      .where((e) => !e.isVoid && e.type == 'income' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthExpense => entries
      .where((e) => !e.isVoid && e.type == 'expense' && _thisMonth(e.createdAt))
      .fold(0, (sum, e) => sum + e.amountCents);

  int get monthResult => monthIncome - monthExpense;

  int amountFor(ChartPeriod period, String type) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    return entries.where((e) => !e.isVoid && e.type == type &&
        e.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, e) => sum + e.amountCents);
  }

  int materialExpenseFor(ChartPeriod period) {
    final now = DateTime.now();
    final start = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month),
      ChartPeriod.year => DateTime(now.year),
    };
    final ids = jobs.expand((job) => job.materialItems)
        .where((item) => item.expenseEntryId != null)
        .map((item) => item.expenseEntryId).toSet();
    return entries.where((entry) => ids.contains(entry.id) &&
        !entry.isVoid && entry.type == 'expense' &&
        entry.createdAt >= start.millisecondsSinceEpoch)
        .fold(0, (int sum, entry) => sum + entry.amountCents);
  }

  int get receivables =>
      jobs.fold(0, (sum, job) => sum + job.outstandingCents);

  int get activeJobs => jobs.where((j) => j.status == 'open').length;

  List<ChartPoint> chart(ChartPeriod period) {
    final now = DateTime.now();
    final labels = <String>[];
    final starts = <DateTime>[];
    final ends = <DateTime>[];
    if (period == ChartPeriod.week) {
      final monday =
          DateTime(now.year, now.month, now.day - (now.weekday - 1));
      const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
      for (var i = 0; i < 7; i++) {
        final start = monday.add(Duration(days: i));
        starts.add(start);
        ends.add(start.add(const Duration(days: 1)));
        labels.add(weekdays[i]);
      }
    } else if (period == ChartPeriod.month) {
      const months = [
        'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
        'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
      ];
      for (var i = 5; i >= 0; i--) {
        final start = DateTime(now.year, now.month - i);
        starts.add(start);
        ends.add(DateTime(start.year, start.month + 1));
        labels.add(months[start.month - 1]);
      }
    } else {
      for (var i = 3; i >= 0; i--) {
        final year = now.year - i;
        starts.add(DateTime(year));
        ends.add(DateTime(year + 1));
        labels.add('$year');
      }
    }

    return List.generate(starts.length, (index) {
      final beginning = starts[index].millisecondsSinceEpoch;
      final ending = ends[index].millisecondsSinceEpoch;
      var income = 0;
      var expense = 0;
      for (final entry in entries) {
        if (entry.isVoid || entry.createdAt < beginning || entry.createdAt >= ending) continue;
        if (entry.type == 'income') {
          income += entry.amountCents;
        } else {
          expense += entry.amountCents;
        }
      }
      return ChartPoint(labels[index], income, expense);
    });
  }
}
