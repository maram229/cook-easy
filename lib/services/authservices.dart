import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthServices {
  static const String USERS_KEY = 'users';
  static const String LOGGED_IN_KEY = 'logged_in_user';

  /// Inscrire un utilisateur
  static Future<bool> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    // Vérifier correspondance mot de passe
    if (password != confirmPassword) return false;

    final prefs = await SharedPreferences.getInstance();
    List<String> users = prefs.getStringList(USERS_KEY) ?? [];

    // Vérifier si le username ou email existe déjà
    for (var u in users) {
      final data = jsonDecode(u);
      if (data['username'] == username || data['email'] == email) {
        return false; // utilisateur ou email existe
      }
    }

    // Ajouter nouvel utilisateur
    users.add(jsonEncode({
      'username': username,
      'email': email,
      'password': password,
    }));
    await prefs.setStringList(USERS_KEY, users);

    // Connecter automatiquement
    await prefs.setString(LOGGED_IN_KEY, username);
    return true;
  }

  /// Connexion
  static Future<bool> login(String usernameOrEmail, String password) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> users = prefs.getStringList(USERS_KEY) ?? [];

    for (var u in users) {
      final data = jsonDecode(u);
      if ((data['username'] == usernameOrEmail || data['email'] == usernameOrEmail) &&
          data['password'] == password) {
        await prefs.setString(LOGGED_IN_KEY, data['username']);
        return true;
      }
    }
    return false;
  }

  /// Déconnexion
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(LOGGED_IN_KEY);
  }

  /// Récupérer utilisateur connecté
  static Future<String?> getLoggedInUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(LOGGED_IN_KEY);
  }
}
