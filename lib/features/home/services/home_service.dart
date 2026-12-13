import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/home_summary.dart';

class HomeService {
  const HomeService(this._apiClient);

  final ApiClient _apiClient;

  Future<HomeSummary> fetchHomeSummary() async {
    final Map<String, dynamic> response = await _apiClient.get('/home-summary');
    final Object? data = response['data'];
    if (data is Map<String, dynamic>) {
      return HomeSummary.fromJson(data);
    }

    throw const ApiException(
      message: 'Format ringkasan beranda tidak sesuai dari server.',
    );
  }
}
