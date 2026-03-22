class AppConstants {
  // Gemini API
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY'; // 後で設定
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
  static const String geminiModel = 'gemini-1.5-pro';

  // Firebase Storage パス
  static const String userPhotosPath = 'user_photos';
  static const String clothingPhotosPath = 'clothing_photos';
  static const String resultPhotosPath = 'result_photos';

  // Firestore コレクション
  static const String usersCollection = 'users';
  static const String suggestionsCollection = 'suggestions';
  static const String clothingCollection = 'clothing_items';
}
