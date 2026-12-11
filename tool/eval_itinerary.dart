// Đánh giá BỘ LUẬT xếp lịch trình (F9) — chạy hoàn toàn trên máy, không gọi AI.
//
// Chạy (ở thư mục cantho_go):
//   dart run tool/eval_itinerary.dart
//
// Làm 3 việc:
//   1. Chạy bộ luật trên LƯỚI KỊCH BẢN (thời lượng × sở thích × giờ bắt đầu ×
//      phương tiện) và kiểm tra 4 điều kiện bắt buộc trên mọi lịch.
//   2. So với LỜI GIẢI TỐI ƯU: với cùng tập điểm mà thuật toán tham lam đã chọn,
//      duyệt mọi thứ tự hợp lệ (nhánh cận) để tìm tổng quãng đường ngắn nhất,
//      rồi tính tham lam dài hơn tối ưu bao nhiêu %.
//   3. Đo tốc độ: thời gian trung bình một lần xếp lịch.
// Kết quả in ra màn hình và ghi vào docs/results/itinerary_eval.md.
import 'dart:io';
import 'dart:math' as math;

import 'package:cantho_go/features/itinerary/domain/itinerary.dart';
import 'package:cantho_go/features/places/data/mock_places.dart';
import 'package:cantho_go/features/places/domain/place.dart';
import 'package:cantho_go/features/places/domain/time_ranges.dart';
import 'package:latlong2/latlong.dart';

const _distance = Distance();
const _assumedOpen = [(6 * 60, 22 * 60)];
const _meals = {
  'sáng': (6 * 60 + 30, 9 * 60),
  'trưa': (11 * 60, 13 * 60 + 30),
  'tối': (17 * 60 + 30, 20 * 60 + 30),
};

// ----------------------------------------------------------------- kịch bản
final _interestSets = <String, Set<Interest>>{
  'không chọn': {},
  'sông nước': {Interest.river},
  'lịch sử': {Interest.history},
  'ẩm thực': {Interest.food},
  'check-in': {Interest.checkin},
  'sông nước + ẩm thực': {Interest.river, Interest.food},
};
const _starts = [5 * 60, 6 * 60, 8 * 60, 10 * 60, 13 * 60];

// --------------------------------------------------------- 4 điều kiện bắt buộc
List<String> violations(Itinerary it) {
  final out = <String>[];
  final req = it.request;
  var prevEnd = req.startMinute;
  final seen = <String>{};
  for (final s in it.stops) {
    if (s.start < prevEnd) out.add('chồng giờ');
    if (s.end > req.endMinute) out.add('vượt khung chuyến đi');
    prevEnd = s.end;
    final p = s.place;
    if (p == null) continue;
    if (!seen.add(p.id)) out.add('lặp ${p.id}');
    final open = parseTimeRanges(p.openHours);
    if (open != null && !open.any((r) => s.start >= r.$1 && s.end <= r.$2)) {
      out.add('${p.id} ngoài giờ mở cửa');
    }
  }
  return out;
}

// --------------------------------------------- mô phỏng một thứ tự cho trước
// Dùng CÙNG luật thời gian với bộ xếp lịch: di chuyển = chim bay × 1,3 / tốc độ
// (tối thiểu 3 phút), neo khung giờ đẹp, bữa ăn trong khung bữa, giờ mở cửa.
class _Item {
  _Item(this.place, this.windows, this.duration, {this.mealLatest});
  final Place place;
  final List<(int, int)> windows;
  final int duration;
  final int? mealLatest; // bữa ăn: phải bắt đầu trước giờ này
}

double _km(Place a, Place b) =>
    _distance.as(LengthUnit.Meter, a.location, b.location) / 1000 * 1.3;

int _travelMin(double km, Transport t) {
  final m = (km / t.kmPerHour * 60).ceil();
  return m < 3 ? 3 : m;
}

int? _fit(List<(int, int)> windows, int arrive, int duration, int dayEnd) {
  int? best;
  for (final (a, b) in windows) {
    final s = math.max(arrive, a);
    if (s + duration <= math.min(b, dayEnd) && (best == null || s < best)) {
      best = s;
    }
  }
  return best;
}

List<_Item> _itemsOf(Itinerary it) {
  final req = it.request;
  return [
    for (final s in it.stops)
      if (s.place != null) _itemFor(s, req),
  ];
}

_Item _itemFor(Stop s, ItineraryRequest req) {
  final p = s.place!;
  final duration = visitMinutesOf(p);
  final open = parseTimeRanges(p.openHours) ?? _assumedOpen;
  if (s.kind == StopKind.meal) {
    // Bữa nào: theo khung bữa chứa giờ bắt đầu thực tế.
    final meal = _meals.values
        .firstWhere((m) => s.start >= m.$1 && s.start <= m.$2);
    return _Item(
      p,
      [for (final (a, b) in open) (math.max(a, meal.$1), math.min(b, meal.$2 + duration))],
      duration,
      mealLatest: meal.$2,
    );
  }
  final best = parseTimeRanges(p.bestTime);
  final anchor = best != null &&
      best.first.$2 - best.first.$1 <= 240 &&
      best.first.$1 < req.endMinute &&
      best.first.$2 > req.startMinute;
  return _Item(
    p,
    anchor
        ? [
            for (final (a, b) in open)
              (math.max(a, best.first.$1), math.min(b, best.first.$2 + duration)),
          ]
        : open,
    duration,
  );
}

/// Tổng km của đúng thứ tự trong lịch tham lam.
/// Tính lại từ tọa độ (không dùng distanceKm đã làm tròn 1 chữ số trong lịch,
/// để phép so với tối ưu không bị lệch giả do làm tròn).
double _greedyKm(Itinerary it) {
  final ps = it.placeStops.map((s) => s.place!).toList();
  var km = 0.0;
  for (var i = 1; i < ps.length; i++) {
    km += _km(ps[i - 1], ps[i]);
  }
  return km;
}

/// Tìm thứ tự hợp lệ có tổng km nhỏ nhất cho cùng tập điểm (nhánh cận).
/// Trả về (km tối ưu, số thứ tự đã xét).
(double, int) _optimalKm(Itinerary it) {
  final req = it.request;
  final items = _itemsOf(it);
  final n = items.length;
  var best = double.infinity;
  var explored = 0;
  final used = List.filled(n, false);
  final ids = {for (final i in items) i.place.id};

  void dfs(int count, int now, Place? prev, double km) {
    if (km >= best) return; // cận: đã dài hơn lời giải tốt nhất
    if (count == n) {
      best = km;
      explored++;
      return;
    }
    for (var i = 0; i < n; i++) {
      if (used[i]) continue;
      final item = items[i];
      final p = item.place;
      // Check-in phải đi sau điểm chính của nó (nếu điểm chính có trong lịch).
      if (p.type == PlaceType.checkin &&
          ids.contains(p.parentId) &&
          !items.any((x) => x.place.id == p.parentId && used[items.indexOf(x)])) {
        continue;
      }
      final d = prev == null ? 0.0 : _km(prev, p);
      final travel = prev == null ? 0 : _travelMin(d, req.transport);
      final s = _fit(item.windows, now + travel, item.duration, req.endMinute);
      if (s == null) continue;
      if (item.mealLatest != null && s > item.mealLatest!) continue;
      used[i] = true;
      dfs(count + 1, s + item.duration, p, km + d);
      used[i] = false;
    }
  }

  dfs(0, req.startMinute, null, 0);
  return (best, explored);
}

// ---------------------------------------------------------------- chạy
void main() {
  final rows = <String>[];
  var total = 0, valid = 0, withWarning = 0, optimalHits = 0;
  final gaps = <double>[];
  final out = StringBuffer();

  for (final length in TripLength.values) {
    for (final entry in _interestSets.entries) {
      for (final start in _starts) {
        for (final t in Transport.values) {
          final req = ItineraryRequest(
            length: length,
            interests: entry.value,
            startMinute: start,
            transport: t,
          );
          final it = buildItinerary(req, mockPlaces);
          total++;
          final v = violations(it);
          if (v.isEmpty) valid++;
          if (it.warnings.isNotEmpty) withWarning++;

          final greedy = _greedyKm(it);
          final (opt, _) = _optimalKm(it);
          final gap = opt.isFinite && opt > 0 ? (greedy - opt) / opt * 100 : 0.0;
          gaps.add(gap);
          if (gap < 0.5) optimalHits++;

          final meals = it.stops.where((s) => s.kind == StopKind.meal).length;
          final visits = it.stops.where((s) => s.kind == StopKind.visit).length;
          rows.add('| ${length == TripLength.halfDay ? 'Nửa ngày' : '1 ngày'} '
              '| ${entry.key} | ${formatMinutes(start)} | ${t.label} '
              '| $visits | $meals | ${it.warnings.length} '
              '| ${greedy.toStringAsFixed(1)} | ${opt.isFinite ? opt.toStringAsFixed(1) : '-'} '
              '| ${gap.toStringAsFixed(1)}% | ${v.isEmpty ? 'Đạt' : v.join('; ')} |');
        }
      }
    }
  }

  // Tốc độ: lặp nhiều lần kịch bản nặng nhất (1 ngày, không lọc, 5:00).
  const reps = 2000;
  final heavy = ItineraryRequest(length: TripLength.fullDay, startMinute: 300);
  final sw = Stopwatch()..start();
  for (var i = 0; i < reps; i++) {
    buildItinerary(heavy, mockPlaces);
  }
  sw.stop();
  final perRunUs = sw.elapsedMicroseconds / reps;

  gaps.sort();
  final avgGap = gaps.reduce((a, b) => a + b) / gaps.length;
  final maxGap = gaps.last;

  out
    ..writeln('# Đánh giá bộ luật xếp lịch trình (F9)')
    ..writeln()
    ..writeln('Chạy: `dart run tool/eval_itinerary.dart` — ${DateTime.now()}')
    ..writeln('Dữ liệu: ${mockPlaces.length} điểm (mock_places.dart).')
    ..writeln()
    ..writeln('## Tóm tắt')
    ..writeln()
    ..writeln('| Chỉ số | Kết quả |')
    ..writeln('|---|---|')
    ..writeln('| Số kịch bản | $total (2 thời lượng × ${_interestSets.length} nhóm sở thích × ${_starts.length} giờ bắt đầu × 3 phương tiện) |')
    ..writeln('| Lịch thỏa đủ 4 điều kiện bắt buộc | $valid/$total (${(valid / total * 100).toStringAsFixed(1)}%) |')
    ..writeln('| Lịch có cảnh báo (không xếp được điểm chính) | $withWarning/$total |')
    ..writeln('| Lịch tham lam trùng tối ưu về quãng đường (lệch < 0,5%) | $optimalHits/$total (${(optimalHits / total * 100).toStringAsFixed(1)}%) |')
    ..writeln('| Quãng đường dài hơn tối ưu: trung bình / lớn nhất | ${avgGap.toStringAsFixed(1)}% / ${maxGap.toStringAsFixed(1)}% |')
    ..writeln('| Thời gian một lần xếp lịch (1 ngày, đủ điểm) | ${perRunUs.toStringAsFixed(0)} µs (trung bình $reps lần) |')
    ..writeln()
    ..writeln('Ghi chú: "tối ưu" = thứ tự có tổng km nhỏ nhất cho CÙNG tập điểm mà '
        'thuật toán tham lam đã chọn, vẫn thỏa mọi luật thời gian (duyệt toàn bộ '
        'bằng nhánh cận). Không so số điểm ghé được.')
    ..writeln()
    ..writeln('## Chi tiết từng kịch bản')
    ..writeln()
    ..writeln('| Thời lượng | Sở thích | Bắt đầu | Phương tiện | Điểm | Bữa | Cảnh báo | Km tham lam | Km tối ưu | Lệch | 4 điều kiện |')
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|')
    ..writeAll(rows, '\n')
    ..writeln();

  Directory('docs/results').createSync(recursive: true);
  File('docs/results/itinerary_eval.md').writeAsStringSync(out.toString());

  final summary = out.toString().split('## Chi tiết').first;
  stdout
    ..writeln(summary)
    ..writeln('Đã ghi đầy đủ ${rows.length} kịch bản vào docs/results/itinerary_eval.md');
}
