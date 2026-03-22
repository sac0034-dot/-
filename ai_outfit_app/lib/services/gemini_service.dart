import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../utils/constants.dart';

class GeminiService {
  final Logger _logger = Logger();

  // 画像をBase64にエンコード
  Future<String> _encodeImageToBase64(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    return base64Encode(bytes);
  }

  // コーディネート提案テキストを生成
  Future<String> generateOutfitSuggestion({
    required File userPhoto,
    required File clothingPhoto,
  }) async {
    try {
      _logger.i('Gemini API: コーディネート提案リクエスト開始');

      final userPhotoBase64 = await _encodeImageToBase64(userPhoto);
      final clothingPhotoBase64 = await _encodeImageToBase64(clothingPhoto);

      final url = Uri.parse(
        '${AppConstants.geminiBaseUrl}/models/${AppConstants.geminiModel}'
        ':generateContent?key=${AppConstants.geminiApiKey}',
      );

      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': '''
あなたはプロのファッションスタイリストです。
以下の2枚の画像を分析して、コーディネートの提案をしてください。

【画像1】ユーザーの全身写真
【画像2】コーディネートしたい服の写真

以下の形式で日本語で回答してください：

## コーディネート評価
（この服がユーザーに似合うかどうかの評価）

## スタイリングアドバイス
（具体的なコーディネート方法・合わせるアイテムの提案）

## カラーバランス
（色の組み合わせについてのアドバイス）

## おすすめシーン
（このコーディネートに適した場面・シーン）

## 総合評価
（5段階評価とコメント）
''',
              },
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': userPhotoBase64,
                },
              },
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': clothingPhotoBase64,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.7,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 1024,
        },
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text =
            data['candidates'][0]['content']['parts'][0]['text'] as String;
        _logger.i('Gemini API: テキスト生成成功');
        return text;
      } else {
        _logger.e('Gemini API エラー: ${response.statusCode} ${response.body}');
        throw Exception('Gemini API エラー: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('コーディネート提案エラー: $e');
      rethrow;
    }
  }

  // 仮想試着風の合成画像を生成（Imagen 3 利用）
  Future<String?> generateCompositeImage({
    required File userPhoto,
    required File clothingPhoto,
    required String suggestionText,
  }) async {
    try {
      _logger.i('Gemini API: 合成画像生成リクエスト開始');

      final userPhotoBase64 = await _encodeImageToBase64(userPhoto);
      final clothingPhotoBase64 = await _encodeImageToBase64(clothingPhoto);

      // Gemini 1.5 Pro で合成イメージの説明を生成し、
      // その後 Imagen で画像生成するプロンプトを作成
      final descriptionUrl = Uri.parse(
        '${AppConstants.geminiBaseUrl}/models/${AppConstants.geminiModel}'
        ':generateContent?key=${AppConstants.geminiApiKey}',
      );

      final descriptionBody = {
        'contents': [
          {
            'parts': [
              {
                'text': '''
以下の2枚の画像（全身写真と服の写真）を元に、
この人がその服を着ている状態の画像生成用プロンプトを英語で作成してください。
プロンプトのみを出力してください。
形式: "A person wearing [clothing description], [body description], full body, fashion photo, high quality"
''',
              },
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': userPhotoBase64,
                },
              },
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': clothingPhotoBase64,
                },
              },
            ],
          },
        ],
      };

      final descResponse = await http.post(
        descriptionUrl,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(descriptionBody),
      );

      if (descResponse.statusCode != 200) {
        _logger.w('プロンプト生成失敗。合成画像生成をスキップします。');
        return null;
      }

      final descData = jsonDecode(descResponse.body);
      final imagePrompt =
          descData['candidates'][0]['content']['parts'][0]['text'] as String;
      _logger.i('生成プロンプト: $imagePrompt');

      // Imagen 3 で画像生成
      final imagenUrl = Uri.parse(
        '${AppConstants.geminiBaseUrl}/models/imagen-3.0-generate-002'
        ':predict?key=${AppConstants.geminiApiKey}',
      );

      final imagenBody = {
        'instances': [
          {'prompt': imagePrompt.trim()},
        ],
        'parameters': {
          'sampleCount': 1,
          'aspectRatio': '3:4',
          'safetyFilterLevel': 'block_some',
          'personGeneration': 'allow_adult',
        },
      };

      final imagenResponse = await http.post(
        imagenUrl,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(imagenBody),
      );

      if (imagenResponse.statusCode == 200) {
        final imagenData = jsonDecode(imagenResponse.body);
        final base64Image =
            imagenData['predictions'][0]['bytesBase64Encoded'] as String;
        _logger.i('Imagen 3: 画像生成成功');
        // Base64データをdata URIとして返す（FirebaseStorageへのアップロードは呼び出し元で行う）
        return 'data:image/png;base64,$base64Image';
      } else {
        _logger.w('Imagen 3 エラー: ${imagenResponse.statusCode}');
        return null;
      }
    } catch (e) {
      _logger.e('合成画像生成エラー: $e');
      return null;
    }
  }
}
