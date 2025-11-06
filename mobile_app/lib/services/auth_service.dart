import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const baseUrl = "http://10.0.2.2:8000/api/auth/";
  // static const baseUrl = "http://192.168.103.18/api/auth/";
  final storage = const FlutterSecureStorage();

  // 🔹 Connexion
  Future<bool> login(String email, String password) async {
    final url = Uri.parse("${baseUrl}login/");

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await storage.write(key: "access", value: data["access"]);
        await storage.write(key: "refresh", value: data["refresh"]);
        return true;
      } else {
        print("Erreur login: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Erreur technique: $e");
      return false;
    }
  }

  // 🔹 Récupérer le token access
  Future<String?> getAccessToken() async => await storage.read(key: "access");

  // 🔹 Rafraîchir le token
  Future<bool> refreshToken() async {
    try {
      final refresh = await storage.read(key: "refresh");
      if (refresh == null) return false;

      final url = Uri.parse("${baseUrl}refresh/");
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"refresh": refresh}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await storage.write(key: "access", value: data["access"]);

        // 🔁 Nouveau refresh token ?
        if (data.containsKey("refresh")) {
          await storage.write(key: "refresh", value: data["refresh"]);
        }

        return true;
      } else {
        await logout();
        return false;
      }
    } catch (e) {
      print("Erreur lors du refresh: $e");
      return false;
    }
  }

  // 🔹 Déconnexion
  Future<void> logout() async {
    await storage.deleteAll();
  }
}
