import 'package:tracking_centi/models/users.dart';

class Database {

  static List<Utilizador> utilizadores = [];

  static Utilizador? utilizadorPorId(int id) {
    try {
      return utilizadores.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }
}