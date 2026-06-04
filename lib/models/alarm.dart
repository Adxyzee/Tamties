import 'package:cloud_firestore/cloud_firestore.dart';

class PlantAlarm {
  final String id;
  final String plantId;
  final String plantName;
  final DateTime schedule;
  final String voiceMessage;
  final bool isActive;
  final List<String> completedDates;

  PlantAlarm({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.schedule,
    required this.voiceMessage,
    required this.isActive,
    required this.completedDates,
  });

  factory PlantAlarm.fromMap(Map<String, dynamic> data, String documentId) {
    return PlantAlarm(
      id: documentId,
      plantId: data['plantId'] ?? '',
      plantName: data['plantName'] ?? '',
      schedule: (data['schedule'] as Timestamp?)?.toDate() ?? DateTime.now(),
      voiceMessage: data['voiceMessage'] ?? '',
      isActive: data['isActive'] ?? true,
      completedDates: List<String>.from(data['completedDates'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'plantId': plantId,
      'plantName': plantName,
      'schedule': Timestamp.fromDate(schedule),
      'voiceMessage': voiceMessage,
      'isActive': isActive,
      'completedDates': completedDates,
    };
  }
}
