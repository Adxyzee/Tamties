class Plant {
  final String id;
  final String name;
  final String scientificName;
  final String description;
  final String careInstructions;
  final List<String> benefits;
  final String waterFrequency;
  final String sunlightRequirement;
  final String voicePrompt;
  final String imageUrl;

  Plant({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.description,
    required this.careInstructions,
    required this.benefits,
    required this.waterFrequency,
    required this.sunlightRequirement,
    required this.voicePrompt,
    required this.imageUrl,
  });

  factory Plant.fromMap(Map<String, dynamic> data, String documentId) {
    return Plant(
      id: documentId,
      name: data['name'] ?? '',
      scientificName: data['scientificName'] ?? '',
      description: data['description'] ?? '',
      careInstructions: data['careInstructions'] ?? '',
      benefits: List<String>.from(data['benefits'] ?? []),
      waterFrequency: data['waterFrequency'] ?? '',
      sunlightRequirement: data['sunlightRequirement'] ?? '',
      voicePrompt: data['voicePrompt'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'scientificName': scientificName,
      'description': description,
      'careInstructions': careInstructions,
      'benefits': benefits,
      'waterFrequency': waterFrequency,
      'sunlightRequirement': sunlightRequirement,
      'voicePrompt': voicePrompt,
      'imageUrl': imageUrl,
    };
  }
}
