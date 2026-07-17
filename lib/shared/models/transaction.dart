import 'package:cloud_firestore/cloud_firestore.dart';

// ignore: camel_case_types
class Transaction_ {
  final String id;
  final String employeeId;
  final String shiftId;
  final DateTime transDate;
  final double totalAmount;
  final String paymentMethod; // 'cash' | 'gcash' | 'maya'

  const Transaction_({
    required this.id,
    required this.employeeId,
    required this.shiftId,
    required this.transDate,
    required this.totalAmount,
    required this.paymentMethod,
  });

  factory Transaction_.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Transaction_(
      id: doc.id,
      employeeId: d['employee_id'] ?? '',
      shiftId: d['shift_id'] ?? '',
      transDate: (d['trans_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalAmount: (d['total_amount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: d['payment_method'] ?? 'cash',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'employee_id': employeeId,
        'shift_id': shiftId,
        'trans_date': Timestamp.fromDate(transDate),
        'trans_time': '${transDate.hour.toString().padLeft(2, '0')}:${transDate.minute.toString().padLeft(2, '0')}',
        'total_amount': totalAmount,
        'payment_method': paymentMethod,
      };
}
