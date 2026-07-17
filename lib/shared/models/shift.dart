import 'package:cloud_firestore/cloud_firestore.dart';

class Shift {
  final String id;
  final String cashierUid;
  final String? managerUid;
  final double startupCash;
  final String status; // 'open' | 'closed' | 'opened_unconfirmed'
  final DateTime openedAt;
  final DateTime? closedAt;

  const Shift({
    required this.id,
    required this.cashierUid,
    this.managerUid,
    required this.startupCash,
    required this.status,
    required this.openedAt,
    this.closedAt,
  });

  bool get isOpen => status == 'open' || status == 'opened_unconfirmed';
  bool get isUnconfirmed => status == 'opened_unconfirmed';

  factory Shift.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Shift(
      id: doc.id,
      cashierUid: d['cashierUid'] ?? '',
      managerUid: d['managerUid'],
      startupCash: (d['startupCash'] as num?)?.toDouble() ?? 0.0,
      status: d['status'] ?? 'open',
      openedAt: (d['openedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      closedAt: (d['closedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'cashierUid': cashierUid,
        if (managerUid != null) 'managerUid': managerUid,
        'startupCash': startupCash,
        'status': status,
        'openedAt': Timestamp.fromDate(openedAt),
        if (closedAt != null) 'closedAt': Timestamp.fromDate(closedAt!),
      };
}
