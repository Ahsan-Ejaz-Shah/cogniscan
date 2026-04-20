import 'package:cloud_firestore/cloud_firestore.dart';

enum AppointmentStatus { pending, confirmed, completed, cancelled }

class AppointmentModel {
  final String id;
  final String parentId;
  final String childId;
  final String psychiatristId;
  final DateTime scheduledAt;
  final int durationMinutes;
  final AppointmentStatus status;
  final String? notes;
  final String? psychiatristNotes;
  final String? meetingLink;
  final double? fee;
  final bool isPaid;
  final DateTime createdAt;
  final DateTime? updatedAt;
  /// Denormalized for parent / doctor UIs (optional).
  final String? psychiatristDisplayName;
  final String? psychiatristSpecialty;
  final String? parentDisplayName;

  AppointmentModel({
    required this.id,
    required this.parentId,
    required this.childId,
    required this.psychiatristId,
    required this.scheduledAt,
    this.durationMinutes = 30,
    required this.status,
    this.notes,
    this.psychiatristNotes,
    this.meetingLink,
    this.fee,
    this.isPaid = false,
    required this.createdAt,
    this.updatedAt,
    this.psychiatristDisplayName,
    this.psychiatristSpecialty,
    this.parentDisplayName,
  });

  factory AppointmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppointmentModel(
      id: doc.id,
      parentId: data['parentId'] ?? '',
      childId: data['childId'] ?? '',
      psychiatristId: data['psychiatristId'] ?? '',
      scheduledAt: (data['scheduledAt'] as Timestamp?)?.toDate() ??
          (data['date'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      durationMinutes: data['durationMinutes'] ?? 30,
      status: AppointmentStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => AppointmentStatus.pending,
      ),
      notes: data['notes'],
      psychiatristNotes: data['psychiatristNotes'],
      meetingLink: data['meetingLink'],
      fee: (data['fee'] as num?)?.toDouble(),
      isPaid: data['isPaid'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      psychiatristDisplayName: data['psychiatristDisplayName']?.toString(),
      psychiatristSpecialty: data['psychiatristSpecialty']?.toString(),
      parentDisplayName: data['parentDisplayName']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'parentId': parentId,
      'childId': childId,
      'psychiatristId': psychiatristId,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'durationMinutes': durationMinutes,
      'status': status.name,
      'notes': notes,
      'psychiatristNotes': psychiatristNotes,
      'meetingLink': meetingLink,
      'fee': fee,
      'isPaid': isPaid,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      if (psychiatristDisplayName != null)
        'psychiatristDisplayName': psychiatristDisplayName,
      if (psychiatristSpecialty != null)
        'psychiatristSpecialty': psychiatristSpecialty,
      if (parentDisplayName != null) 'parentDisplayName': parentDisplayName,
    };
  }

  AppointmentModel copyWith({
    String? id,
    String? parentId,
    String? childId,
    String? psychiatristId,
    DateTime? scheduledAt,
    int? durationMinutes,
    AppointmentStatus? status,
    String? notes,
    String? psychiatristNotes,
    String? meetingLink,
    double? fee,
    bool? isPaid,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? psychiatristDisplayName,
    String? psychiatristSpecialty,
    String? parentDisplayName,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      childId: childId ?? this.childId,
      psychiatristId: psychiatristId ?? this.psychiatristId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      psychiatristNotes: psychiatristNotes ?? this.psychiatristNotes,
      meetingLink: meetingLink ?? this.meetingLink,
      fee: fee ?? this.fee,
      isPaid: isPaid ?? this.isPaid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      psychiatristDisplayName:
          psychiatristDisplayName ?? this.psychiatristDisplayName,
      psychiatristSpecialty:
          psychiatristSpecialty ?? this.psychiatristSpecialty,
      parentDisplayName: parentDisplayName ?? this.parentDisplayName,
    );
  }

  String get statusDisplayName {
    switch (status) {
      case AppointmentStatus.pending:
        return 'Pending';
      case AppointmentStatus.confirmed:
        return 'Confirmed';
      case AppointmentStatus.completed:
        return 'Completed';
      case AppointmentStatus.cancelled:
        return 'Cancelled';
    }
  }

  bool get isUpcoming => scheduledAt.isAfter(DateTime.now());
  bool get isPast => scheduledAt.isBefore(DateTime.now());
  
  DateTime get endTime => scheduledAt.add(Duration(minutes: durationMinutes));
}


