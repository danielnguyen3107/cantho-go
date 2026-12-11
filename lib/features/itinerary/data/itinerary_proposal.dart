import '../domain/itinerary.dart';

/// Đọc tham số lịch trình mà chatbot đề xuất (công cụ `propose_itinerary`)
/// thành [ItineraryRequest]. Dữ liệu lạ hoặc thiếu → dùng mặc định an toàn;
/// không phải object → null (không hiện thẻ).
///
/// Ví dụ: {"length":"half_day","interests":["river"],"start_time":"05:00",
///         "transport":"motorbike"}
ItineraryRequest? parseItineraryProposal(Object? json) {
  if (json is! Map) return null;

  final length =
      json['length'] == 'half_day' ? TripLength.halfDay : TripLength.fullDay;

  final interests = <Interest>{
    for (final i
        in (json['interests'] is List ? json['interests'] as List : []))
      ...switch (i) {
        'river' => [Interest.river],
        'history' => [Interest.history],
        'food' => [Interest.food],
        'checkin' => [Interest.checkin],
        _ => <Interest>[],
      },
  };

  final transport = switch (json['transport']) {
    'car' => Transport.car,
    'walk' => Transport.walk,
    _ => Transport.motorbike,
  };

  return ItineraryRequest(
    length: length,
    interests: interests,
    startMinute: _parseTime(json['start_time']) ??
        ItineraryRequest.suggestedStart(interests),
    transport: transport,
  );
}

int? _parseTime(Object? v) {
  if (v is! String) return null;
  final m = RegExp(r'^(\d{1,2})[:h](\d{2})?$').firstMatch(v.trim());
  if (m == null) return null;
  final h = int.parse(m[1]!);
  final min = int.parse(m[2] ?? '0');
  if (h > 23 || min > 59) return null;
  return h * 60 + min;
}
