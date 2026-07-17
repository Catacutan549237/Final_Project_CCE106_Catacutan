import 'package:cloud_firestore/cloud_firestore.dart';

class Employee {
  final String uid;
  final String name;
  final String email;
  final String role; // 'manager' | 'cashier'
  final bool active;
  final String? fcmToken;

  const Employee({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    this.fcmToken,
  });

  bool get isManager => role == 'manager';

  factory Employee.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Employee(
      uid: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      role: d['role'] ?? 'cashier',
      active: d['active'] ?? true,
      fcmToken: d['fcmToken'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'role': role,
        'active': active,
        if (fcmToken != null) 'fcmToken': fcmToken,
      };

  Employee copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    bool? active,
    String? fcmToken,
  }) =>
      Employee(
        uid: uid ?? this.uid,
        name: name ?? this.name,
        email: email ?? this.email,
        role: role ?? this.role,
        active: active ?? this.active,
        fcmToken: fcmToken ?? this.fcmToken,
      );
}
