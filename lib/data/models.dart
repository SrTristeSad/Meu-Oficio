class ClientRecord {
  const ClientRecord({
    required this.id,
    required this.name,
    required this.phone,
    required this.notes,
    required this.createdAt,
    this.email = '',
    this.address = '',
    this.clientType = 'person',
    this.businessName = '',
    this.document = '',
    this.avatarEmoji = '👤',
    this.photoBase64 = '',
    this.hasPhoto = false,
  });

  final int id;
  final String name;
  final String phone;
  final String notes;
  final int createdAt;
  final String email;
  final String address;
  final String clientType;
  final String businessName;
  final String document;
  final String avatarEmoji;
  final String photoBase64;
  final bool hasPhoto;

  factory ClientRecord.fromRow(Map<String, Object?> row) => ClientRecord(
        id: row['id'] as int,
        name: row['name'] as String,
        phone: row['phone'] as String? ?? '',
        notes: row['notes'] as String? ?? '',
        createdAt: row['created_at'] as int,
        email: row['email'] as String? ?? '',
        address: row['address'] as String? ?? '',
        clientType: row['client_type'] as String? ?? 'person',
        businessName: row['business_name'] as String? ?? '',
        document: row['document'] as String? ?? '',
        avatarEmoji: row['avatar_emoji'] as String? ?? '👤',
        photoBase64: row['photo_base64'] as String? ?? '',
        hasPhoto: row['has_photo'] == 1 || (row['photo_base64'] as String? ?? '').isNotEmpty,
      );
}

/// Reusable service definition; creating an order copies the current defaults.
class ServiceTemplate {
  const ServiceTemplate({
    required this.id, required this.title, required this.priceCents,
    required this.notes, required this.category, required this.iconEmoji,
    required this.materials, required this.createdAt, this.materialItems = const [],
  });
  final int id;
  final String title;
  final int priceCents;
  final String notes;
  final String category;
  final String iconEmoji;
  final String materials;
  final int createdAt;
  final List<JobMaterial> materialItems;
  factory ServiceTemplate.fromRow(Map<String, Object?> row,
      [List<JobMaterial> items = const []]) => ServiceTemplate(
    id: row['id'] as int, title: row['title'] as String,
    priceCents: row['price_cents'] as int,
    notes: row['notes'] as String? ?? '',
    category: row['category'] as String? ?? 'Geral',
    iconEmoji: row['icon_emoji'] as String? ?? '🔧',
    materials: row['materials'] as String? ?? '',
    createdAt: row['created_at'] as int,
    materialItems: items,
  );
}

class JobRecord {
  const JobRecord({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.title,
    required this.priceCents,
    required this.status,
    required this.createdAt,
    required this.notes,
    required this.paidCents,
    this.extraExpensesCents = 0,
    this.iconEmoji = '🔧',
    this.category = '',
    this.materials = '',
    this.location = '',
    this.scheduledAt,
    this.templateId,
    this.materialItems = const [],
  });

  final int id;
  final int? clientId;
  final String clientName;
  final String title;
  final int priceCents;
  final String status;
  final int createdAt;
  final String notes;
  final int paidCents;
  /// Already-paid other costs assigned to this order (excluding material outflow).
  final int extraExpensesCents;
  final String iconEmoji;
  final String category;
  final String materials;
  final String location;
  final int? scheduledAt;
  final int? templateId;
  final List<JobMaterial> materialItems;

  int get materialTotalCents =>
      materialItems.fold(0, (int sum, item) => sum + item.totalCents);
  int get clientMaterialsCents => materialItems
      .where((item) => item.payer == 'client')
      .fold(0, (int sum, item) => sum + item.totalCents);
  int get providerMaterialsCents => materialItems
      .where((item) => item.payer == 'provider')
      .fold(0, (int sum, item) => sum + item.totalCents);
  int get unrecordedProviderCostsCents => materialItems
      .where((item) => item.payer == 'provider' && !item.recorded)
      .fold(0, (int sum, item) => sum + item.totalCents);

  /// Contract value less direct provider-funded parts; projected,
  /// not a tax/accounting profit statement and not cash already received.
  int get estimatedNetCents =>
      priceCents - providerMaterialsCents - extraExpensesCents;

  int get outstandingCents =>
      status == 'cancelled' ? 0 : (priceCents - paidCents).clamp(0, priceCents).toInt();

  factory JobRecord.fromRow(Map<String, Object?> row,
      [List<JobMaterial> items = const []]) => JobRecord(
        id: row['id'] as int,
        clientId: row['client_id'] as int?,
        clientName: row['client_name'] as String? ?? 'Sem cliente',
        title: row['title'] as String,
        priceCents: row['price_cents'] as int,
        status: row['status'] as String,
        createdAt: row['created_at'] as int,
        notes: row['notes'] as String? ?? '',
        paidCents: (row['paid_cents'] as int?) ?? 0,
        extraExpensesCents: (row['extra_expenses_cents'] as int?) ?? 0,
        iconEmoji: row['icon_emoji'] as String? ?? '🔧',
        category: row['category'] as String? ?? '',
        materials: row['materials'] as String? ?? '',
        location: row['location'] as String? ?? '',
        scheduledAt: row['scheduled_at'] as int?,
        templateId: row['template_id'] as int?,
        materialItems: items,
      );
}

class FinanceEntry {
  const FinanceEntry({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.note,
    required this.jobId,
    required this.createdAt,
    required this.isVoid,
    required this.voidReason,
  });

  final int id;
  final String type;
  final int amountCents;
  final String note;
  final int? jobId;
  final int createdAt;
  final bool isVoid;
  final String voidReason;

  factory FinanceEntry.fromRow(Map<String, Object?> row) => FinanceEntry(
        id: row['id'] as int,
        type: row['type'] as String,
        amountCents: row['amount_cents'] as int,
        note: row['note'] as String? ?? '',
        jobId: row['job_id'] as int?,
        createdAt: row['created_at'] as int,
        isVoid: row['is_void'] == 1,
        voidReason: row['void_reason'] as String? ?? '',
      );
}


/// Itemized material price/quantity; ownership determines projected outflow.
/// Recording the actual expense is a separate explicit cash movement.
class JobMaterial {
  const JobMaterial({
    this.id,
    required this.name,
    required this.quantityMilli,
    required this.unitPriceCents,
    required this.payer,
    this.expenseEntryId,
  });
  final int? id;
  final String name;
  final int quantityMilli;
  final int unitPriceCents;
  final String payer; // 'client' or 'provider'
  final int? expenseEntryId;

  int get totalCents =>
      (quantityMilli * unitPriceCents + 500) ~/ 1000;
  bool get recorded => expenseEntryId != null;

  factory JobMaterial.fromRow(Map<String, Object?> row) => JobMaterial(
        id: row['id'] as int?,
        name: row['name'] as String,
        quantityMilli: row['quantity_milli'] as int,
        unitPriceCents: row['unit_price_cents'] as int,
        payer: row['payer'] as String,
        expenseEntryId: row['expense_entry_id'] as int?,
      );

  Map<String, Object?> toRow(int jobId) => {
    'job_id': jobId,
    'name': name.trim(),
    'quantity_milli': quantityMilli,
    'unit_price_cents': unitPriceCents,
    'payer': payer,
    'expense_entry_id': expenseEntryId,
    'created_at': DateTime.now().millisecondsSinceEpoch,
  };
}

class PaymentProof {
  const PaymentProof({
    required this.id,
    required this.jobId,
    required this.fileName,
    required this.mimeType,
    required this.contentBase64,
    required this.createdAt,
  });
  final int id;
  final int jobId;
  final String fileName;
  final String mimeType;
  final String contentBase64;
  final int createdAt;

  factory PaymentProof.fromRow(Map<String, Object?> row) => PaymentProof(
    id: row['id'] as int,
    jobId: row['job_id'] as int,
    fileName: row['file_name'] as String,
    mimeType: row['mime_type'] as String,
    contentBase64: row['content_base64'] as String? ?? '',
    createdAt: row['created_at'] as int,
  );
}
