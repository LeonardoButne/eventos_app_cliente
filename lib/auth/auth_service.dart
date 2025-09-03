import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
// import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Cadastro com email/senha
  Future<UserCredential?> signUpWithEmailAndPassword(
      String email, String password) async {
    try {
      UserCredential userCredential =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('A senha fornecida é muito fraca.');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('O e-mail já está em uso por outra conta.');
      }
      throw Exception(e.message ?? 'Erro ao cadastrar');
    } catch (e) {
      throw Exception('Erro ao tentar se cadastrar: $e');
    }
  }

  // Login com email/senha
  Future<UserCredential?> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('Nenhum usuário encontrado para este e-mail.');
      } else if (e.code == 'wrong-password') {
        throw Exception('Senha incorreta para este e-mail.');
      }
      throw Exception(e.message ?? 'Erro ao fazer login');
    } catch (e) {
      throw Exception('Erro ao tentar fazer login: $e');
    }
  }

  // Cadastro/Login com Google
  Future<UserCredential?> signUpWithGoogle() async {
    try {
      // Inicia o fluxo de autenticação
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Login cancelado');

      // Obtém os tokens
      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      // Cria a credencial do Firebase
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Realiza o cadastro/login
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      throw Exception('Erro ao cadastrar com Google: ${e.toString()}');
    }
  }

  // Cadastro/Login com Facebook
  // Future<UserCredential?> signUpWithFacebook() async {
  //   try {
  //     // Dispara o fluxo de login
  //     final LoginResult result = await FacebookAuth.instance.login(
  //       permissions: ['public_profile', 'email'],
  //     );
  //
  //     if (result.status != LoginStatus.success) {
  //       throw Exception('Login com Facebook cancelado');
  //     }
  //
  //     // Cria a credencial do Firebase
  //     final AuthCredential credential =
  //     FacebookAuthProvider.credential(result.accessToken!.token);
  //
  //     // Realiza o cadastro/login
  //     return await _auth.signInWithCredential(credential);
  //   } catch (e) {
  //     throw Exception('Erro ao cadastrar com Facebook: ${e.toString()}');
  //   }
  // }

  // Métodos auxiliares
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    // await FacebookAuth.instance.logOut();
    await _auth.signOut();
  }

  Stream<User?> get user => _auth.authStateChanges();
}