import 'package:latlong2/latlong.dart';

/// Loại điểm, khớp cột `type` trong bảng `places` (Supabase).
enum PlaceType { main, food, checkin }

/// Model địa điểm (tầng Domain): không phụ thuộc Flutter hay database.
/// Khi nối Supabase có thể chuyển sang freezed + json_serializable.
class Place {
  const Place({
    required this.id,
    required this.type,
    required this.name,
    required this.description,
    required this.location,
    this.parentId,
    this.address,
    this.category,
    this.openHours,
    this.ticketPrice,
    this.bestTime,
    this.tips,
    this.signatureDish,
    this.priceRange,
    this.images = const [],
    this.visitMinutes,
  });

  final String id; // slug, vd: ben-ninh-kieu
  final PlaceType type;
  final String? parentId; // chỉ có ở điểm phụ
  final String name;
  final String description;
  final LatLng location;
  final String? address;
  final String? category;
  final String? openHours;
  final String? ticketPrice;
  final String? bestTime;
  final String? tips;
  final String? signatureDish; // chỉ ở quán ăn
  final String? priceRange; // chỉ ở quán ăn

  /// URL ảnh đầy đủ, ảnh đầu tiên là ảnh bìa. Rỗng = chưa có ảnh.
  final List<String> images;

  /// Thời gian tham quan / ăn uống dự kiến (phút) — dùng để xếp lịch trình.
  /// Null = dùng mặc định theo loại điểm.
  final int? visitMinutes;

  bool get isMain => type == PlaceType.main;

  /// [resolveImage]: đổi đường dẫn lưu trong DB (vd `ben-ninh-kieu/1.jpg`)
  /// thành URL đầy đủ. Tầng Data truyền vào, để Domain không phụ thuộc Supabase.
  factory Place.fromJson(
    Map<String, dynamic> j, {
    String Function(String path)? resolveImage,
  }) =>
      Place(
        id: j['slug'] as String,
        type: PlaceType.values.byName(j['type'] as String),
        parentId: j['parent_slug'] as String?,
        name: j['name'] as String,
        description: j['description'] as String,
        location: LatLng(
          (j['lat'] as num).toDouble(),
          (j['lng'] as num).toDouble(),
        ),
        address: j['address'] as String?,
        category: j['category'] as String?,
        openHours: j['open_hours'] as String?,
        ticketPrice: j['ticket_price'] as String?,
        bestTime: j['best_time'] as String?,
        tips: j['tips'] as String?,
        signatureDish: j['signature_dish'] as String?,
        priceRange: j['price_range'] as String?,
        visitMinutes: (j['visit_minutes'] as num?)?.toInt(),
        images: [
          for (final path in (j['images'] as List?) ?? const [])
            if (path is String && path.isNotEmpty)
              resolveImage == null || path.startsWith('http')
                  ? path
                  : resolveImage(path),
        ],
      );
}
