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
    this.iconEmoji = '🔧',
    this.category = '',
    this.materials = '',
    this.location = '',
    this.scheduledAt,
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
  final String iconEmoji;
  final String category;
  final String materials;
  final String location;
  final int? scheduledAt;

  int get outstandingCents =>
      status == 'cancelled' ? 0 : (priceCents - paidCents).clamp(0, priceCents).toInt();

  factory JobRecord.fromRow(Map<String, Object?> row) => JobRecord(
        id: row['id'] as int,
        clientId: row['client_id'] as int?,
        clientName: row['client_name'] as String? ?? 'Sem cliente',
        title: row['title'] as String,
        priceCents: row['price_cents'] as int,
        status: row['status'] as String,
        createdAt: row['created_at'] as int,
        notes: row['notes'] as String? ?? '',
        paidCents: (row['paid_cents'] as int?) ?? 0,
        iconEmoji: row['icon_emoji'] as String? ?? '🔧',
        category: row['category'] as String? ?? '',
        materials: row['materials'] as String? ?? '',
        location: row['location'] as String? ?? '',
        scheduledAt: row['scheduled_at'] as int?,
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
