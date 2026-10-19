import 'package:flutter/foundation.dart';

import '../data/management_repository.dart';
import '../data/models.dart';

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

  List<ClientRecord> clients = const [];
  List<JobRecord> jobs = const [];
  List<FinanceEntry> entries = const [];
  String ownerName = '';
  String ownerAvatar = 'portrait:0';

  Future<void> refresh() async {
    clients = await repository.clients();
    jobs = await repository.jobs();
    entries = await repository.entries();
    ownerName = await repository.getSetting('owner_name');
    final savedAvatar = await repository.getSetting('owner_avatar');
    ownerAvatar = savedAvatar.isEmpty ? 'portrait:0' : savedAvatar;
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
        notes: notes, iconEmoji: iconEmoji, category: category,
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

  Future<void> addEntry(String type, int cents, String note) async {
    await repository.addEntry(type: type, amountCents: cents, note: note);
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
