import 'package:cantho_go/features/itinerary/data/itinerary_proposal.dart';
import 'package:cantho_go/features/itinerary/domain/itinerary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('đọc đủ tham số trợ lý gửi về', () {
    final r = parseItineraryProposal({
      'length': 'half_day',
      'interests': ['river', 'food'],
      'start_time': '05:30',
      'transport': 'car',
    })!;
    expect(r.length, TripLength.halfDay);
    expect(r.interests, {Interest.river, Interest.food});
    expect(r.startMinute, 330);
    expect(r.transport, Transport.car);
  });

  test('thiếu hoặc sai tham số → mặc định an toàn', () {
    final r = parseItineraryProposal({
      'length': 'ba ngày',
      'interests': ['shopping', 42],
      'start_time': '25:00',
      'transport': 'máy bay',
    })!;
    expect(r.length, TripLength.fullDay);
    expect(r.interests, isEmpty);
    expect(r.startMinute, ItineraryRequest.suggestedStart(const {}));
    expect(r.transport, Transport.motorbike);
  });

  test('giờ bắt đầu theo sở thích khi không nói giờ', () {
    final r = parseItineraryProposal({
      'length': 'full_day',
      'interests': ['history'],
    })!;
    expect(r.startMinute, 8 * 60);
  });

  test('không phải object → không hiện thẻ', () {
    expect(parseItineraryProposal(null), isNull);
    expect(parseItineraryProposal('lịch trình'), isNull);
  });
}
