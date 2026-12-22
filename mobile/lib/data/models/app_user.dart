enum UserRole { customer, owner }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;

  /// Mobile number, so the venue can reach the customer. May be empty for
  /// older accounts.
  final String phone;

  /// Fields stored in Firestore at `users/{uid}` (the uid is the doc id).
  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.name,
      };

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) => AppUser(
        uid: uid,
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        role: data['role'] == UserRole.owner.name ? UserRole.owner : UserRole.customer,
      );
}
