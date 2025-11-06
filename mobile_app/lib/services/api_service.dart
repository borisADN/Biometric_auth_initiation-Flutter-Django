import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ApiService {
  final auth = AuthService();

  Future<http.Response> getProtectedData() async {
    String? token = await auth.getAccessToken();
    final url = Uri.parse("${AuthService.baseUrl}profile/");

    final response = await http.get(
      url,
      headers: {"Authorization": "Bearer $token"},
    );

    if (response.statusCode == 401) {
      // access token expiré → essayer refresh
      bool refreshed = await auth.refreshToken();
      if (refreshed) {
        token = await auth.getAccessToken();
        return await http.get(
          url,
          headers: {"Authorization": "Bearer $token"},
        );
      } else {
        throw Exception("Session expirée, veuillez vous reconnecter.");
      }
    }

    return response;
  }
}
