class ClientRecord {
  const ClientRecord({
    required this.id,
    required this.name,
    required this.phone,
    required this.notes,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String phone;
  final String notes;
  final int createdAt;

  factory ClientRecord.fromRow(Map<String, Object?> row) => ClientRecord(
        id: row['id'] as int,
        name: row['name'] as String,
        phone: row['phone'] as String? ?? '',
        notes: row['notes'] as String? ?? '',
        createdAt: row['created_at'] as int,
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
