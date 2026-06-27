import 'package:flutter/material.dart';

import 'package:komotia/features/auth/presentation/pages/dashboard_feature_pages.dart';

class DashboardHeader extends StatelessWidget {
  final String username;
  final String? photoUrl;
  final bool isUploading;
  final VoidCallback onPhotoTap;

  const DashboardHeader({
    super.key,
    required this.username,
    required this.photoUrl,
    required this.isUploading,
    required this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: isUploading ? null : onPhotoTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F0D3),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF4B5320), width: 2),
                ),
                child: ClipOval(
                  child: photoUrl != null && photoUrl!.trim().isNotEmpty
                      ? Image.network(
                          photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return const Icon(
                              Icons.person,
                              color: Color(0xFF4B5320),
                              size: 30,
                            );
                          },
                        )
                      : const Icon(
                          Icons.person,
                          color: Color(0xFF4B5320),
                          size: 30,
                        ),
                ),
              ),
              if (isUploading)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4B5320),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo,',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                username,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Ketuk foto untuk mengganti',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
        Material(
          color: const Color(0xFFF0F1EC),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              );
            },
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(
                Icons.notifications,
                color: Color(0xFF4B5320),
                size: 21,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
