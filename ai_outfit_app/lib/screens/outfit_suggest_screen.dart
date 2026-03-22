import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';
import '../services/gemini_service.dart';
import '../services/firestore_service.dart';
import '../models/outfit_suggestion.dart';
import '../widgets/image_upload_card.dart';
import '../widgets/loading_overlay.dart';
import '../utils/theme.dart';

class OutfitSuggestScreen extends StatefulWidget {
  const OutfitSuggestScreen({super.key});

  @override
  State<OutfitSuggestScreen> createState() => _OutfitSuggestScreenState();
}

class _OutfitSuggestScreenState extends State<OutfitSuggestScreen> {
  final ImagePicker _picker = ImagePicker();
  final StorageService _storageService = StorageService();
  final GeminiService _geminiService = GeminiService();
  final FirestoreService _firestoreService = FirestoreService();

  File? _userPhoto;      // 全身写真
  File? _clothingPhoto;  // 服の写真
  bool _isLoading = false;
  String _loadingMessage = 'AIが分析中...';

  // 画像選択モーダル
  Future<void> _showImageSourceDialog(bool isUserPhoto) async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUserPhoto ? '全身写真を選択' : '服の写真を選択',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.primaryColor,
                child: Icon(Icons.photo_camera, color: Colors.white),
              ),
              title: const Text('カメラで撮影'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera, isUserPhoto);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF43B97F),
                child: Icon(Icons.photo_library, color: Colors.white),
              ),
              title: const Text('フォトライブラリから選択'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery, isUserPhoto);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // 画像選択
  Future<void> _pickImage(ImageSource source, bool isUserPhoto) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() {
        if (isUserPhoto) {
          _userPhoto = File(picked.path);
        } else {
          _clothingPhoto = File(picked.path);
        }
      });
    } catch (e) {
      _showError('画像の選択に失敗しました');
    }
  }

  // コーディネート提案を実行
  Future<void> _generateSuggestion() async {
    if (_userPhoto == null || _clothingPhoto == null) {
      _showError('全身写真と服の写真を両方選択してください');
      return;
    }

    setState(() {
      _isLoading = true;
      _loadingMessage = '画像をアップロード中...';
    });

    try {
      // Step 1: Firebase Storage にアップロード
      final userPhotoUrl =
          await _storageService.uploadUserPhoto(_userPhoto!);
      final clothingPhotoUrl =
          await _storageService.uploadClothingPhoto(_clothingPhoto!);

      setState(() => _loadingMessage = 'AIがコーディネートを分析中...');

      // Step 2: Gemini API でテキスト提案を生成
      final suggestionText =
          await _geminiService.generateOutfitSuggestion(
        userPhoto: _userPhoto!,
        clothingPhoto: _clothingPhoto!,
      );

      setState(() => _loadingMessage = '仮想試着画像を生成中...');

      // Step 3: 合成画像を生成
      final compositeBase64 =
          await _geminiService.generateCompositeImage(
        userPhoto: _userPhoto!,
        clothingPhoto: _clothingPhoto!,
        suggestionText: suggestionText,
      );

      // Step 4: Firestore に保存
      final suggestion = OutfitSuggestion(
        id: '',
        userId: '',
        userPhotoUrl: userPhotoUrl,
        clothingPhotoUrl: clothingPhotoUrl,
        suggestionText: suggestionText,
        compositeImageUrl: compositeBase64,
        createdAt: DateTime.now(),
      );
      await _firestoreService.saveSuggestion(suggestion);

      // Step 5: 結果画面へ遷移
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pushNamed(
          context,
          '/result',
          arguments: {
            'suggestion': suggestionText,
            'compositeImage': compositeBase64,
            'userPhotoUrl': userPhotoUrl,
            'clothingPhotoUrl': clothingPhotoUrl,
          },
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('エラーが発生しました: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text('コーディネート提案'),
            actions: [
              if (_userPhoto != null || _clothingPhoto != null)
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'リセット',
                  onPressed: () => setState(() {
                    _userPhoto = null;
                    _clothingPhoto = null;
                  }),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ヘッダー説明
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.auto_awesome,
                          color: AppTheme.primaryColor, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '全身写真と服の写真をアップロードすると、AIがコーディネートを提案します',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 全身写真アップロードカード
                const Text(
                  '① あなたの全身写真',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ImageUploadCard(
                  title: '全身写真',
                  subtitle: '正面から撮影した\n全身写真を選択',
                  icon: Icons.person,
                  imageFile: _userPhoto,
                  onTap: () => _showImageSourceDialog(true),
                  onRemove: () => setState(() => _userPhoto = null),
                ),
                const SizedBox(height: 24),

                // 服の写真アップロードカード
                const Text(
                  '② 試したい服の写真',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ImageUploadCard(
                  title: '服の写真',
                  subtitle: '着てみたい服の\n写真を選択',
                  icon: Icons.checkroom,
                  imageFile: _clothingPhoto,
                  onTap: () => _showImageSourceDialog(false),
                  onRemove: () => setState(() => _clothingPhoto = null),
                ),
                const SizedBox(height: 32),

                // 提案ボタン
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  child: ElevatedButton.icon(
                    onPressed: (_userPhoto != null && _clothingPhoto != null)
                        ? _generateSuggestion
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      disabledBackgroundColor: Colors.grey.shade300,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: (_userPhoto != null && _clothingPhoto != null)
                          ? 4
                          : 0,
                    ),
                    icon: const Icon(Icons.auto_awesome, color: Colors.white),
                    label: const Text(
                      'AIにコーディネートを提案してもらう',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // 選択状況インジケーター
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _StatusDot(
                        label: '全身写真', isReady: _userPhoto != null),
                    const SizedBox(width: 24),
                    _StatusDot(
                        label: '服の写真', isReady: _clothingPhoto != null),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),

        // ローディングオーバーレイ
        if (_isLoading) LoadingOverlay(message: _loadingMessage),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  final String label;
  final bool isReady;

  const _StatusDot({required this.label, required this.isReady});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isReady ? const Color(0xFF43B97F) : Colors.grey.shade300,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isReady ? AppTheme.textPrimary : AppTheme.textSecondary,
            fontWeight:
                isReady ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
