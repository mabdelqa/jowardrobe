import 'package:flutter/material.dart';
import '../core/constants/app_assets.dart';

class StoreCard extends StatelessWidget {
  final String storeName;
  final String? imageUrl;
  final String? location;
  final double? rating;
  final int? totalProducts;
  final VoidCallback? onTap;

  const StoreCard({
    super.key,
    required this.storeName,
    this.imageUrl,
    this.location,
    this.rating,
    this.totalProducts,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          backgroundImage: imageUrl != null && imageUrl!.startsWith('http')
              ? NetworkImage(imageUrl!)
              : const AssetImage(AppAssets.placeholderStore) as ImageProvider,
          onBackgroundImageError: (_, __) {},
          child: imageUrl == null ? const Icon(Icons.store) : null,
        ),
        title: Text(
          storeName,
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (location != null && location!.isNotEmpty)
              Text(
                location!,
                style: const TextStyle(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 14, color: Colors.amber),
                const SizedBox(width: 4),
                Text(rating?.toStringAsFixed(1) ?? '0.0', style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 12),
                const Icon(Icons.inventory_2_outlined, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${totalProducts ?? 0} Products',
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          ],
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}
