import 'package:flutter/material.dart';
import 'config/auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() =>
      _RegisterPageState();
}

class _RegisterPageState
    extends State<RegisterPage> {

  final _namaController =
  TextEditingController();

  final _emailController =
  TextEditingController();

  final _passwordController =
  TextEditingController();

  String? _errorMessage;

  bool _isLoading = false;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// REGISTER FUNCTION
  Future<void> _handleRegister() async {

    setState(() {

      _isLoading = true;
      _errorMessage = null;

    });

    final nama =
    _namaController.text.trim();

    final email =
    _emailController.text.trim();

    final password =
    _passwordController.text.trim();

    if (nama.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = "Semua field harus diisi";
        _isLoading = false;
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        _errorMessage = "Password minimal 6 karakter";
        _isLoading = false;
      });
      return;
    }

    final error = await AuthService.register(nama, email, password);

    if (!context.mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Register berhasil")),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      body: Container(

        color: const Color(0xFFB5D48A),

        child: Center(

          child: SingleChildScrollView(

            child: Container(

              width: 320,

              padding:
              const EdgeInsets.all(24),

              decoration: BoxDecoration(

                color:
                const Color(0xFF8FBF60),

                borderRadius:
                BorderRadius.circular(28),

              ),

              child: Column(

                crossAxisAlignment:
                CrossAxisAlignment.stretch,

                children: [

                  /// TITLE
                  const Text(

                    "Register",

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),

                  ),

                  const SizedBox(height: 24),

                  /// NAMA
                  const Text("Nama"),

                  const SizedBox(height: 6),

                  Container(

                    height: 42,

                    decoration: BoxDecoration(

                      color:
                      const Color(0xFFAEC98A),

                      borderRadius:
                      BorderRadius.circular(30),

                    ),

                    child: TextField(

                      controller:
                      _namaController,

                      decoration:
                      const InputDecoration(

                        border: InputBorder.none,

                        contentPadding:
                        EdgeInsets.symmetric(
                          horizontal: 16,
                        ),

                      ),

                    ),

                  ),

                  const SizedBox(height: 14),

                  /// EMAIL
                  const Text("Email"),

                  const SizedBox(height: 6),

                  Container(

                    height: 42,

                    decoration: BoxDecoration(

                      color:
                      const Color(0xFFAEC98A),

                      borderRadius:
                      BorderRadius.circular(30),

                    ),

                    child: TextField(

                      controller:
                      _emailController,

                      decoration:
                      const InputDecoration(

                        border: InputBorder.none,

                        contentPadding:
                        EdgeInsets.symmetric(
                          horizontal: 16,
                        ),

                      ),

                    ),

                  ),

                  const SizedBox(height: 14),

                  /// PASSWORD
                  const Text("Password"),

                  const SizedBox(height: 6),

                  Container(

                    height: 42,

                    decoration: BoxDecoration(

                      color:
                      const Color(0xFFAEC98A),

                      borderRadius:
                      BorderRadius.circular(30),

                    ),

                    child: TextField(

                      controller:
                      _passwordController,

                      obscureText: true,

                      decoration:
                      const InputDecoration(

                        border: InputBorder.none,

                        contentPadding:
                        EdgeInsets.symmetric(
                          horizontal: 16,
                        ),

                      ),

                    ),

                  ),

                  const SizedBox(height: 14),

                  /// ERROR MESSAGE
                  if(_errorMessage != null)

                    Container(

                      padding:
                      const EdgeInsets.all(10),

                      decoration: BoxDecoration(

                        color:
                        Colors.red.shade100,

                        borderRadius:
                        BorderRadius.circular(10),

                      ),

                      child: Text(

                        _errorMessage!,

                        textAlign:
                        TextAlign.center,

                        style:
                        const TextStyle(
                          color: Colors.red,
                        ),

                      ),

                    ),

                  const SizedBox(height: 20),

                  /// BUTTON REGISTER
                  SizedBox(

                    height: 42,

                    child: ElevatedButton(

                      onPressed:
                      _isLoading
                          ? null
                          : _handleRegister,

                      style:
                      ElevatedButton.styleFrom(

                        backgroundColor:
                        const Color(0xFFD4B8C7),

                        shape:
                        const StadiumBorder(),

                      ),

                      child:

                      _isLoading

                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )

                          : const Text(

                        "Register",

                        style: TextStyle(
                          color: Colors.black,
                        ),

                      ),

                    ),

                  ),

                  const SizedBox(height: 16),

                  /// LOGIN
                  Row(

                    mainAxisAlignment:
                    MainAxisAlignment.center,

                    children: [

                      const Text(
                        "Sudah punya akun? ",
                      ),

                      GestureDetector(

                        onTap: () {

                          Navigator.pop(context);

                        },

                        child: const Text(

                          "Login",

                          style: TextStyle(

                            color: Colors.blue,
                            fontWeight:
                            FontWeight.bold,

                          ),

                        ),

                      ),

                    ],

                  ),

                ],

              ),

            ),

          ),

        ),

      ),

    );

  }
}
