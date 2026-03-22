import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import '../models/outfit_suggestion.dart';
import '../utils/constants.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Logger _logger = Logger();

  String get _userId => _auth.currentUser!.uid;

  // 提案を保存
  Future<String> saveSuggestion(OutfitSuggestion suggestion) async {
    try {
      final docRef = await _db
          .collection(AppConstants.usersCollection)
          .doc(_userId)
          .collection(AppConstants.suggestionsCollection)
          .add(suggestion.toFirestore());
      _logger.i('提案保存完了: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      _logger.e('提案保存エラー: $e');
      rethrow;
    }
  }

  // 提案履歴を取得
  Stream<List<OutfitSuggestion>> getSuggestions() {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(_userId)
        .collection(AppConstants.suggestionsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OutfitSuggestion.fromFirestore(doc))
            .toList());
  }

  // 提案を削除
  Future<void> deleteSuggestion(String suggestionId) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(_userId)
        .collection(AppConstants.suggestionsCollection)
        .doc(suggestionId)
        .delete();
  }

  // ユーザープロフィールを保存/更新
  Future<void> saveUserProfile(Map<String, dynamic> profileData) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(_userId)
        .set(profileData, SetOptions(merge: true));
  }
}
