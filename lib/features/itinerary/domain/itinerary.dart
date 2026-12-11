import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../places/domain/place.dart';
import '../../places/domain/time_ranges.dart';

// =============================================================================
// F9 — Xếp lịch trình bằng LUẬT (tầng Domain: Dart thuần, không AI, có test).
//
// Thuật toán tham lam theo thời gian ("mô phỏng một ngày"):
//   Ở mỗi bước, xét mọi ứng viên còn lại (điểm tham quan + bữa ăn đến hạn),
//   tính giờ sớm nhất có thể bắt đầu (= giờ hiện tại + di chuyển, rồi đẩy vào
//   khung giờ mở cửa / khung đẹp nhất), loại ứng viên không kịp, chọn ứng viên
//   có ĐIỂM thấp nhất (sớm nhất, có thưởng cho: khung giờ hẹp, cùng cụm, check-in
//   đi liền điểm chính) → đặt vào lịch → lặp lại.
// Luật:
//   - Điểm có "thời điểm nên đi" HẸP (≤ 4 giờ, vd chợ nổi 5:30–7:30) là NEO:
//     bắt buộc đến trong khung đó nếu chuyến đi phủ khung đó.
//   - Điểm check-in chỉ xếp SAU điểm chính cùng cụm (Cầu đi bộ sau Bến Ninh Kiều).
//   - Bữa sáng / trưa / tối: chọn quán đang mở trong khung bữa, ưu tiên cùng cụm.
//   - Thiếu giờ mở cửa trong dữ liệu → giả định 6:00–22:00 (có ghi chú).
//   - Di chuyển: khoảng cách đường chim bay × 1,3 / tốc độ phương tiện.
// =============================================================================

enum TripLength { halfDay, fullDay }

enum Interest { river, history, food, checkin }

enum Transport { motorbike, car, walk }

enum StopKind { visit, meal, free }

extension TransportX on Transport {
  double get kmPerHour => switch (this) {
        Transport.motorbike => 25,
        Transport.car => 30,
        Transport.walk => 4.5,
      };
  String get label => switch (this) {
        Transport.motorbike => 'Xe máy',
        Transport.car => 'Ô tô',
        Transport.walk => 'Đi bộ',
      };
}

extension InterestX on Interest {
  String get label => switch (this) {
        Interest.river => 'Sông nước',
        Interest.history => 'Lịch sử, văn hóa',
        Interest.food => 'Ẩm thực',
        Interest.checkin => 'Check-in',
      };
}

class ItineraryRequest {
  const ItineraryRequest({
    required this.length,
    this.interests = const {},
    required this.startMinute,
    this.transport = Transport.motorbike,
    this.excluded = const {},
  });

  final TripLength length;
  final Set<Interest> interests;

  /// Giờ bắt đầu, tính bằng phút trong ngày (5:00 = 300).
  final int startMinute;
  final Transport transport;

  /// Slug các điểm người dùng đã bỏ ra → xếp lại không có các điểm này.
  final Set<String> excluded;

  /// Gợi ý giờ bắt đầu: thích sông nước → 5:00 để kịp chợ nổi, còn lại 8:00.
  static int suggestedStart(Set<Interest> interests) =>
      interests.isEmpty || interests.contains(Interest.river) ? 5 * 60 : 8 * 60;

  ItineraryRequest copyWith({Set<String>? excluded}) => ItineraryRequest(
        length: length,
        interests: interests,
        startMinute: startMinute,
        transport: transport,
        excluded: excluded ?? this.excluded,
      );

  /// Giờ kết thúc: nửa ngày = 5 tiếng; 1 ngày = tới khoảng 21:00–22:00.
  int get endMinute => length == TripLength.halfDay
      ? math.min(startMinute + 5 * 60, 22 * 60)
      : math.min(math.max(startMinute + 13 * 60, 21 * 60), 22 * 60);
}

class Stop {
  const Stop({
    required this.kind,
    required this.start,
    required this.end,
    required this.reason,
    this.place,
    this.travelMinutes = 0,
    this.distanceKm = 0,
  });

  final StopKind kind;
  final Place? place; // null khi kind == free
  final int start;
  final int end;

  /// Lý do do CODE sinh ra (không cần AI), vd "Đến lúc 5:30 vì chợ đông nhất…".
  final String reason;

  /// Di chuyển từ chặng trước tới chặng này.
  final int travelMinutes;
  final double distanceKm;
}

class Itinerary {
  const Itinerary(
      {required this.request, required this.stops, required this.warnings});
  final ItineraryRequest request;
  final List<Stop> stops;
  final List<String> warnings;

  List<Stop> get placeStops => [
        for (final s in stops)
          if (s.place != null) s
      ];
}

/// Thời gian tham quan mặc định khi dữ liệu chưa có.
int visitMinutesOf(Place p) =>
    p.visitMinutes ??
    switch (p.type) {
      PlaceType.main => 90,
      PlaceType.food => 45,
      PlaceType.checkin => 30,
    };

const _assumedOpen = [(6 * 60, 22 * 60)];
const _meals = [
  ('sáng', (6 * 60 + 30, 9 * 60)),
  ('trưa', (11 * 60, 13 * 60 + 30)),
  ('tối', (17 * 60 + 30, 20 * 60 + 30)),
];
const _distance = Distance();

String _cluster(Place p) => p.parentId ?? p.id;

bool _matchesInterests(Place main, Set<Interest> interests) {
  final picked =
      interests.difference({Interest.food}); // ẩm thực không lọc điểm chính
  if (picked.isEmpty) return true;
  final c = (main.category ?? '').toLowerCase();
  return (picked.contains(Interest.river) && c.contains('sông')) ||
      (picked.contains(Interest.history) && c.contains('lịch sử')) ||
      (picked.contains(Interest.checkin) &&
          (c.contains('biểu tượng') || c.contains('check')));
}

/// Giờ sớm nhất ≥ [arrive] mà ở trọn [duration] phút trong một khung của [windows]
/// và kết thúc trước [dayEnd]. Null nếu không kịp.
int? _earliestFit(
    List<(int, int)> windows, int arrive, int duration, int dayEnd) {
  int? best;
  for (final (a, b) in windows) {
    final s = math.max(arrive, a);
    final limit = math.min(b, dayEnd);
    if (s + duration <= limit && (best == null || s < best)) best = s;
  }
  return best;
}

typedef _Candidate = ({
  int score,
  int start,
  Place place,
  String? meal,
  double km,
  int travel,
  String reason,
});

Itinerary buildItinerary(ItineraryRequest req, List<Place> all) {
  final places = all.where((p) => !req.excluded.contains(p.id)).toList();
  final start = req.startMinute;
  final end = req.endMinute;

  final mains = places
      .where((p) => p.isMain && _matchesInterests(p, req.interests))
      .toList();
  final mainIds = {for (final m in mains) m.id};
  final visits = [
    ...mains,
    ...places.where(
        (p) => p.type == PlaceType.checkin && mainIds.contains(p.parentId)),
  ];
  final foods = places.where((p) => p.type == PlaceType.food).toList();
  final meals = _meals.where((m) => m.$2.$1 < end && m.$2.$2 > start).toList();
  final likesFood = req.interests.contains(Interest.food);

  final used = <String>{};
  final stops = <Stop>[];
  var now = start;
  Place? prev;

  (double, int) travelTo(Place p) {
    if (prev == null) return (0, 0);
    final km =
        _distance.as(LengthUnit.Meter, prev.location, p.location) / 1000 * 1.3;
    final minutes = (km / req.transport.kmPerHour * 60).ceil();
    return (km, minutes < 3 ? 3 : minutes);
  }

  bool sameCluster(Place p) => prev != null && _cluster(prev) == _cluster(p);

  while (true) {
    final candidates = <_Candidate>[];

    for (final v in visits) {
      if (used.contains(v.id)) continue;
      if (v.type == PlaceType.checkin && !used.contains(v.parentId)) continue;
      final (km, travel) = travelTo(v);
      final duration = visitMinutesOf(v);
      final open = parseTimeRanges(v.openHours) ?? _assumedOpen;
      final best = parseTimeRanges(v.bestTime);
      final anchor = best != null &&
          best.first.$2 - best.first.$1 <= 240 &&
          best.first.$1 < end &&
          best.first.$2 > start;
      // Neo: phải BẮT ĐẦU trong khung đẹp nhất (được ở lại quá khung một chút).
      final windows = anchor
          ? [
              for (final (a, b) in open)
                (
                  math.max(a, best.first.$1),
                  math.min(b, best.first.$2 + duration),
                ),
            ]
          : open;
      final s = _earliestFit(windows, now + travel, duration, end);
      if (s == null) continue;
      final score = s -
          (anchor ? 30 : 0) -
          (sameCluster(v) ? 15 : 0) -
          (v.type == PlaceType.checkin ? 60 : 0);
      final reason = anchor
          ? 'Đến lúc ${formatMinutes(s)} vì ${v.bestTime} là lúc đẹp nhất'
          : v.type == PlaceType.checkin
              ? 'Ngay cạnh điểm vừa ghé, tiện ghé chụp ảnh'
              : v.openHours != null
                  ? 'Đang mở cửa (${v.openHours})'
                  : 'Chưa có giờ mở cửa chính xác, nên kiểm tra trước';
      candidates.add((
        score: score,
        start: s,
        place: v,
        meal: null,
        km: km,
        travel: travel,
        reason: reason
      ));
    }

    for (final (name, (mealFrom, mealTo)) in meals) {
      if (used.contains('meal:$name')) continue;
      for (final f in foods) {
        if (used.contains(f.id)) continue;
        final (km, travel) = travelTo(f);
        final duration = visitMinutesOf(f);
        final open = parseTimeRanges(f.openHours) ?? _assumedOpen;
        final windows = [
          for (final (a, b) in open)
            (math.max(a, mealFrom), math.min(b, mealTo + duration)),
        ];
        final s = _earliestFit(windows, now + travel, duration, end);
        if (s == null || s > mealTo) continue;
        final near = sameCluster(f);
        final score = s - (near ? 20 : 0) - (likesFood ? 10 : 0);
        final reason = 'Bữa $name${near ? ' ngay gần điểm vừa ghé' : ''}'
            '${f.signatureDish != null ? ': ${f.signatureDish}' : ''}';
        candidates.add((
          score: score,
          start: s,
          place: f,
          meal: name,
          km: km,
          travel: travel,
          reason: reason
        ));
      }
    }

    if (candidates.isEmpty) break;
    candidates.sort((a, b) {
      final byScore = a.score.compareTo(b.score);
      return byScore != 0 ? byScore : a.km.compareTo(b.km);
    });
    final c = candidates.first;

    // Khoảng trống ≥ 60 phút trước chặng này → ghi rõ để người dùng chủ động.
    final arrive = now + c.travel;
    if (stops.isNotEmpty && c.start - arrive >= 60) {
      stops.add(Stop(
        kind: StopKind.free,
        start: now,
        end: c.start - c.travel,
        reason: 'Thời gian tự do (nghỉ ngơi, cà phê, về khách sạn)',
      ));
    }

    final duration = visitMinutesOf(c.place);
    stops.add(Stop(
      kind: c.meal != null ? StopKind.meal : StopKind.visit,
      place: c.place,
      start: c.start,
      end: c.start + duration,
      reason: c.reason,
      travelMinutes: c.travel,
      distanceKm: double.parse(c.km.toStringAsFixed(1)),
    ));
    used.add(c.place.id);
    if (c.meal != null) used.add('meal:${c.meal}');
    now = c.start + duration;
    prev = c.place;
  }

  final warnings = <String>[
    for (final m in mains)
      if (!used.contains(m.id))
        'Không xếp được ${m.name}'
            '${m.bestTime != null ? ' (đẹp nhất ${m.bestTime})' : ''}'
            ' — thử đổi giờ bắt đầu hoặc chọn 1 ngày',
  ];
  return Itinerary(request: req, stops: stops, warnings: warnings);
}
