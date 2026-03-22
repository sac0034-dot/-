import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../utils/theme.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final String suggestion = args['suggestion'] ?? '';
    final String? compositeImage = args['compositeImage'];
    final String userPhotoUrl = args['userPhotoUrl'] ?? '';
    final String clothingPhotoUrl = args['clothingPhotoUrl'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('コーディネート結果'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              // TODO: シェア機能
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 合成画像 or 元画像の並列表示
            compositeImage != null
                ? _buildCompositeImageSection(compositeImage)
                : _buildOriginalImagesSection(userPhotoUrl, clothingPhotoUrl),

            const SizedBox(height: 16),

            // AIの提案テキスト
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome,
                          color: AppTheme.primaryColor, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'AIスタイリストの提案',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSuggestionText(suggestion),
                  const SizedBox(height: 32),

                  // アクションボタン
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text('別のコーディネートを試す'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/profile'),
                    icon: const Icon(Icons.history),
                    label: const Text('提案履歴を見る'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompositeImageSection(String compositeImage) {
    final isBase64 = compositeImage.startsWith('data:');
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppTheme.primaryColor,
              child: const Row(
                children: [
                  Icon(Icons.auto_fix_high, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'AI 仮想試着イメージ',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            if (isBase64)
              Image.memory(
                base64Decode(compositeImage.split(',').last),
                width: double.infinity,
                fit: BoxFit.cover,
              )
            else
              CachedNetworkImage(
                imageUrl: compositeImage,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOriginalImagesSection(
      String userPhotoUrl, String clothingPhotoUrl) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: _buildPhotoCard('全身写真', userPhotoUrl, Icons.person),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildPhotoCard('服の写真', clothingPhotoUrl, Icons.checkroom),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard(String label, String url, IconData fallbackIcon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: url,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              height: 180,
              color: Colors.grey.shade200,
              child: Center(child: Icon(fallbackIcon, color: Colors.grey)),
            ),
            errorWidget: (context, url, error) => Container(
              height: 180,
              color: Colors.grey.shade200,
              child: Center(child: Icon(fallbackIcon, color: Colors.grey)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestionText(String text) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          height: 1.8,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}
