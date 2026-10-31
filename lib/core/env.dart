/// Cấu hình đọc lúc build, truyền vào bằng:
///   flutter run --dart-define-from-file=env.json
/// (env.json KHÔNG commit lên Git; xem env.example.json)
///
/// Không truyền gì → app tự dùng dữ liệu Mock, vẫn chạy bình thường.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Key nền bản đồ CARTO (miễn phí): https://carto.com/basemaps/apikey
  static const cartoKey = String.fromEnvironment('CARTO_KEY');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get hasCartoKey => cartoKey.isNotEmpty;
}
