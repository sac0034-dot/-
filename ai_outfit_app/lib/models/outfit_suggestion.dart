import 'package:cloud_firestore/cloud_firestore.dart';

class OutfitSuggestion {
  final String id;
  final String userId;
  final String userPhotoUrl;
  final String clothingPhotoUrl;
  final String suggestionText;
  final String? compositeImageUrl;
  final DateTime createdAt;

  OutfitSuggestion({
    required this.id,
    required this.userId,
    required this.userPhotoUrl,
    required this.clothingPhotoUrl,
    required this.suggestionText,
    this.compositeImageUrl,
    required this.createdAt,
  });

  factory OutfitSuggestion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OutfitSuggestion(
      id: doc.id,
      userId: data['userId'] ?? '',
      userPhotoUrl: data['userPhotoUrl'] ?? '',
      clothingPhotoUrl: data['clothingPhotoUrl'] ?? '',
      suggestionText: data['suggestionText'] ?? '',
      compositeImageUrl: data['compositeImageUrl'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'userPhotoUrl': userPhotoUrl,
        'clothingPhotoUrl': clothingPhotoUrl,
        'suggestionText': suggestionText,
        'compositeImageUrl': compositeImageUrl,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
