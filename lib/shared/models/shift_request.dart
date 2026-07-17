import 'package:cloud_firestore/cloud_firestore.dart';

class ShiftRequest {
  final String id;
  final String cashierUid;
  final String managerUid;
  final String status; // 'pending' | 'approved' | 'denied'
  final DateTime requestedAt;
  final DateTime? respondedAt;

  const ShiftRequest({
    required this.id,
    required this.cashierUid,
    required this.managerUid,
    required this.status,
    required this.requestedAt,
    this.respondedAt,
  });

  factory ShiftRequest.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ShiftRequest(
      id: doc.id,
      cashierUid: d['cashierUid'] ?? '',
      managerUid: d['managerUid'] ?? '',
      status: d['status'] ?? 'pending',
      requestedAt: (d['requestedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      respondedAt: (d['respondedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'cashierUid': cashierUid,
        'managerUid': managerUid,
        'status': status,
        'requestedAt': Timestamp.fromDate(requestedAt),
        if (respondedAt != null) 'respondedAt': Timestamp.fromDate(respondedAt!),
      };
}
