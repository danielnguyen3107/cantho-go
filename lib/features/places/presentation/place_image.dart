import 'package:flutter/material.dart';

import '../domain/place.dart';

/// Ảnh bìa của một điểm. Chưa có ảnh hoặc tải lỗi → ô màu kèm biểu tượng
/// theo loại điểm, để giao diện không bao giờ bị "lủng".
class PlaceImage extends StatelessWidget {
  const PlaceImage(
      {super.key, required this.place, this.height, this.index = 0});

  final Place place;
  final double? height;

  /// Ảnh thứ mấy trong danh sách (0 = ảnh bìa).
  final int index;

  @override
  Widget build(BuildContext context) {
    final url = index < place.images.length ? place.images[index] : null;
    final placeholder = _Placeholder(type: place.type, height: height);
    if (url == null) return placeholder;

    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      semanticLabel: place.name,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder,
      errorBuilder: (context, error, stack) => placeholder,
    );
  }
}

/// Nhiều ảnh: vuốt ngang, có chấm chỉ vị trí. Một ảnh hoặc không ảnh → PlaceImage.
class PlaceGallery extends StatefulWidget {
  const PlaceGallery({super.key, required this.place, required this.height});

  final Place place;
  final double height;

  @override
  State<PlaceGallery> createState() => _PlaceGalleryState();
}

class _PlaceGalleryState extends State<PlaceGallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.place.images.length;
    if (count <= 1) {
      return PlaceImage(place: widget.place, height: widget.height);
    }
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: count,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => PlaceImage(
                place: widget.place, height: widget.height, index: i),
          ),
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          Colors.white.withValues(alpha: i == _page ? 1 : 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.type, this.height});

  final PlaceType type;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (type) {
      PlaceType.main => (Icons.location_city, scheme.primaryContainer),
      PlaceType.food => (Icons.restaurant, scheme.tertiaryContainer),
      PlaceType.checkin => (
          Icons.photo_camera_outlined,
          scheme.secondaryContainer
        ),
    };
    return Container(
      height: height,
      width: double.infinity,
      color: color,
      alignment: Alignment.center,
      child: Icon(icon, size: 36, color: scheme.onSurfaceVariant),
    );
  }
}
