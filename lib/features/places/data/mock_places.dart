import 'package:latlong2/latlong.dart';

import '../domain/place.dart';

// Dữ liệu thật thu thập 31/10/2026 từ các bài du lịch (VnExpress, Mytour, Mia.vn).
//
// TODO trước khi demo — TỌA ĐỘ ĐANG LÀ ƯỚC LƯỢNG:
//   Mở Google Maps, tìm từng địa chỉ, nhấn giữ (hoặc chuột phải) vào đúng vị trí
//   → bấm vào dòng số "10.0xxx, 105.7xxx" để copy → dán vào LatLng(...) bên dưới.
// Giờ mở cửa, giá có thể đã thay đổi: gọi điện hoặc xem Google Maps để xác nhận.

const mockPlaces = <Place>[
  // ===================== Cụm 1: Bến Ninh Kiều =====================
  Place(
    id: 'ben-ninh-kieu',
    type: PlaceType.main,
    name: 'Bến Ninh Kiều',
    category: 'Biểu tượng thành phố',
    address: 'Đường Hai Bà Trưng, phường Tân An, Ninh Kiều',
    description:
        'Biểu tượng của Cần Thơ bên sông Hậu, có tượng Bác Hồ, công viên ven sông '
        'và cầu đi bộ lên đèn về đêm. Đây cũng là nơi xuất phát các ghe đi chợ nổi Cái Răng.',
    location: LatLng(10.0340, 105.7879), // TODO: kiểm tra
    openHours: 'Cả ngày',
    ticketPrice: 'Miễn phí',
    bestTime: '17:00–21:00',
    tips: 'Dạo cầu đi bộ lúc lên đèn, ghé chợ đêm ăn vặt; '
        'đặt ghe đi chợ nổi cho sáng hôm sau ngay tại bến.',
  ),
  Place(
    id: 'cau-di-bo-ninh-kieu',
    type: PlaceType.checkin,
    parentId: 'ben-ninh-kieu',
    name: 'Cầu đi bộ Ninh Kiều',
    address: 'Ven bến Ninh Kiều, Ninh Kiều',
    description: 'Cầu đi bộ khánh thành năm 2016, còn gọi là "cầu tình yêu", '
        'đẹp nhất khi lên đèn đổi màu buổi tối.',
    location: LatLng(10.0368, 105.7889), // TODO: kiểm tra
    ticketPrice: 'Miễn phí',
    bestTime: 'Sau 18:00',
  ),
  Place(
    id: 'cho-dem-tay-do',
    type: PlaceType.food,
    parentId: 'ben-ninh-kieu',
    name: 'Chợ đêm Tây Đô (chợ đêm Ninh Kiều)',
    address:
        'Khu vực đường Hai Bà Trưng – Nguyễn Thái Học – Trần Phú, Ninh Kiều',
    description:
        'Chợ đêm sát bến Ninh Kiều với nhiều hàng ăn vặt, đồ nướng, trái cây.',
    location: LatLng(10.0318, 105.7866), // TODO: kiểm tra
    signatureDish: 'Đồ nướng, ăn vặt',
    priceRange: 'Bình dân',
    openHours: 'Từ khoảng 16:00 đến khuya',
  ),
  Place(
    id: 'nem-nuong-thanh-van',
    type: PlaceType.food,
    parentId: 'ben-ninh-kieu',
    name: 'Nem nướng Thanh Vân',
    address: '17 Đại lộ Hòa Bình, Ninh Kiều',
    description:
        'Quán nem nướng lâu năm ở trung tâm, cách bến Ninh Kiều vài trăm mét.',
    location: LatLng(10.0334, 105.7836), // TODO: kiểm tra
    signatureDish: 'Nem nướng',
    priceRange: 'Bình dân', // TODO: cập nhật giá cụ thể
  ),

  // ===================== Cụm 2: Chợ nổi Cái Răng =====================
  Place(
    id: 'cho-noi-cai-rang',
    type: PlaceType.main,
    name: 'Chợ nổi Cái Răng',
    category: 'Sông nước',
    address: 'Sông Cái Răng, quận Cái Răng (khu vực gần cầu Cái Răng)',
    description: 'Chợ nổi trên sông, ghe xuồng buôn bán nông sản và trái cây. '
        'Mỗi ghe treo hàng trên "cây bẹo" để báo mình bán gì. '
        'Trên chợ có ghe bán hủ tiếu, bún riêu, cà phê, trái cây cắt sẵn.',
    location: LatLng(10.0034, 105.7451), // TODO: kiểm tra
    openHours: 'Khoảng 5:00–9:00',
    ticketPrice: 'Thăm chợ miễn phí; ghe khoảng 80.000–100.000 đ/người',
    bestTime: '5:30–7:30',
    tips: 'Đi càng sớm chợ càng đông; chuyến đi 2–4 tiếng; '
        'thử ăn sáng ngay trên ghe.',
  ),
  Place(
    id: 'hu-tieu-sau-hoai',
    type: PlaceType.food,
    parentId: 'cho-noi-cai-rang',
    name: 'Hủ tiếu Sáu Hoài (lò hủ tiếu)',
    address: '476/14 Lộ Vòng Cung, An Bình, Ninh Kiều',
    description:
        'Lò hủ tiếu truyền thống, xem làm hủ tiếu thủ công và ăn tại chỗ; '
        'thường được ghép trong tour chợ nổi.',
    location: LatLng(10.0128, 105.7400), // TODO: kiểm tra
    signatureDish: 'Hủ tiếu, pizza hủ tiếu',
    priceRange: 'Bình dân', // TODO: cập nhật giá cụ thể
  ),
  Place(
    id: 'lau-mam-da-ly',
    type: PlaceType.food,
    parentId: 'cho-noi-cai-rang',
    name: 'Lẩu mắm Dạ Lý',
    address: '89 đường 3 Tháng 2, Hưng Lợi, Ninh Kiều',
    description: 'Quán lẩu mắm nổi tiếng, hợp đi nhóm sau chuyến chợ nổi.',
    location: LatLng(10.0185, 105.7650), // TODO: kiểm tra
    signatureDish: 'Lẩu mắm',
    priceRange: '500.000–600.000 đ/nồi',
  ),

  // ===================== Cụm 3: Đình Bình Thủy =====================
  Place(
    id: 'dinh-binh-thuy',
    type: PlaceType.main,
    name: 'Đình Bình Thủy',
    category: 'Lịch sử, văn hóa',
    address: '46/11A Lê Hồng Phong, phường Bình Thủy, Bình Thủy',
    description:
        'Ngôi đình xây lần đầu năm 1844, mang diện mạo hiện nay sau đợt trùng tu 1909–1910, '
        'kiến trúc gỗ chạm khắc tinh xảo, nằm ngay dưới chân cầu Bình Thủy. '
        'Nơi diễn ra lễ hội Kỳ yên Thượng điền (12–14/4 âm lịch).',
    location: LatLng(10.0806, 105.7406), // TODO: kiểm tra
    openHours: '7:30–10:30, 13:30–17:30',
    ticketPrice: 'Chưa xác nhận', // TODO
    bestTime: '8:00–10:00',
    tips:
        'Ăn mặc lịch sự; kết hợp ghé Nhà cổ Bình Thủy gần đó (nghỉ trưa 12:00–14:00).',
  ),
  Place(
    id: 'nha-co-binh-thuy',
    type: PlaceType.checkin,
    parentId: 'dinh-binh-thuy',
    name: 'Nhà cổ Bình Thủy',
    address: 'Đường Bùi Hữu Nghĩa, Bình Thủy',
    description:
        'Nhà cổ của gia tộc họ Dương xây năm 1870, kiến trúc Pháp kết hợp Việt; '
        'từng là bối cảnh nhiều bộ phim nổi tiếng.',
    location: LatLng(10.0725, 105.7480), // TODO: kiểm tra
    openHours: '8:00–12:00, 14:00–18:00',
    ticketPrice: '15.000 đ',
    bestTime: 'Buổi sáng',
  ),
  Place(
    id: 'bo-tung-xeo-nu-nhi-hong',
    type: PlaceType.food,
    parentId: 'dinh-binh-thuy',
    name: 'Bò tùng xẻo Nữ Nhi Hồng',
    address: '202 Võ Văn Kiệt, An Thới, Bình Thủy',
    description: 'Bò nướng trên bếp than tại bàn, ăn kèm rượu Nữ Nhi Hồng.',
    location: LatLng(10.0525, 105.7600), // TODO: kiểm tra
    signatureDish: 'Bò tùng xẻo',
    priceRange: 'Tầm trung', // TODO: cập nhật giá cụ thể
  ),
];
