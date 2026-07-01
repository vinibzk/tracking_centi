import 'package:tracking_centi/database/data.dart';
import 'package:tracking_centi/models/users.dart';

class AuthService {
  static Utilizador? utilizadorAtual;

  // Validação do email
  static bool _isValidEmail(String email) {
    return email.contains('@') && email.contains('.') && email.length > 5;
  }

  // Validação de senha
  static bool _isValidPassword(String senha) {
    return senha.length >= 4; // Mínimo 4 caracteres
  }

  static bool login(String email, String senha) {
    // Validação do email e senha
    if (email.isEmpty || senha.isEmpty) {
      return false;
    }

    final user = _findByEmail(email);

    if (user == null) return false;
    if (user.senha != senha) return false;

    utilizadorAtual = user;
    return true;
  }

  // Validação dos dados: nome, email, senha
  static bool register(String nome, String email, String senha) {
    if (nome.isEmpty || email.isEmpty || senha.isEmpty) {
      return false;
    }

    if (!_isValidEmail(email)) {
      return false; // Email inválido
    }

    if (!_isValidPassword(senha)) {
      return false; // Senha muito fraca
    }

    final exists = Database.utilizadores.any(
      (u) => u.email == email,
    );

    if (exists) return false;

    final novo = Utilizador(
      id: Database.utilizadores.length + 1,
      nome: nome,
      email: email,
      senha: senha,
    );

    Database.utilizadores.add(novo);
    utilizadorAtual = novo;

    return true;
  }

  static void logout() {
    utilizadorAtual = null;
  }

  static bool isLogged() => utilizadorAtual != null;

  static Utilizador? _findByEmail(String email) {
    try {
      return Database.utilizadores.firstWhere(
        (u) => u.email == email,
      );
    } catch (_) {
      return null;
    }
  }
}