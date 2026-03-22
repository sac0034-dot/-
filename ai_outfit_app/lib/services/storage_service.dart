import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';
import '../utils/constants.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Logger _logger = Logger();
  final Uuid _uuid = const Uuid();

  String get _userId => _auth.currentUser?.uid ?? 'anonymous';

  // 全身写真をアップロード
  Future<String> uploadUserPhoto(File imageFile) async {
    return _uploadImage(
      imageFile,
      '${AppConstants.userPhotosPath}/$_userId/${_uuid.v4()}.jpg',
    );
  }

  // 服の写真をアップロード
  Future<String> uploadClothingPhoto(File imageFile) async {
    return _uploadImage(
      imageFile,
      '${AppConstants.clothingPhotosPath}/$_userId/${_uuid.v4()}.jpg',
    );
  }

  // 合成結果画像をアップロード
  Future<String> uploadResultPhoto(File imageFile) async {
    return _uploadImage(
      imageFile,
      '${AppConstants.resultPhotosPath}/$_userId/${_uuid.v4()}.jpg',
    );
  }

  Future<String> _uploadImage(File imageFile, String storagePath) async {
    try {
      _logger.i('画像アップロード開始: $storagePath');
      final ref = _storage.ref().child(storagePath);

      final uploadTask = ref.putFile(
        imageFile,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      // アップロード進捗の監視
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress =
            snapshot.bytesTransferred / snapshot.totalBytes * 100;
        _logger.d('アップロード進捗: ${progress.toStringAsFixed(1)}%');
      });

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      _logger.i('アップロード完了: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      _logger.e('画像アップロードエラー: $e');
      rethrow;
    }
  }

  // 画像を削除
  Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      _logger.e('画像削除エラー: $e');
    }
  }
}
