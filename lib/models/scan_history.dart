import 'package:cloud_firestore/cloud_firestore.dart';

class ScanHistory {
  final String id;
  final String plantId;
  final DateTime timestamp;
  final double confidence;
  final GeoPoint? location;

  ScanHistory({
    required this.id,
    required this.plantId,
    required this.timestamp,
    required this.confidence,
    this.location,
  });

  factory ScanHistory.fromMap(Map<String, dynamic> data, String documentId) {
    return ScanHistory(
      id: documentId,
      plantId: data['plantId'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.0,
      location: data['location'] as GeoPoint?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'plantId': plantId,
      'timestamp': Timestamp.fromDate(timestamp),
      'confidence': confidence,
      if (location != null) 'location': location,
    };
  }
}
