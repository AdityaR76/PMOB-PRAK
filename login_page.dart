import 'package:flutter/material.dart';
import 'config/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _errorMessage;

  bool _isLoading = false;

  /// LOGIN FUNCTION
  Future<void> _handleLogin() async {

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    final error = await AuthService.login(
      email,
      password,
    );

    setState(() {
      _isLoading = false;
    });

    if (error != null) {
      setState(() {
        _errorMessage = error;
      });
      return;
    }

    /// Redirect berdasarkan role
    if (AuthService.isAdmin) {

      Navigator.pushReplacementNamed(
        context,
        '/admin',
      );

    } else {

      Navigator.pushReplacementNamed(
        context,
        '/home',
      );

    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      body: Container(

        decoration: const BoxDecoration(
          color: Color(0xFFB5D48A),
        ),

        child: Center(

          child: SingleChildScrollView(

            child: Column(

              children: [

                /// TITLE
                const Text(
                  "Farmora",
                  style: TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: 'serif',
                  ),
                ),

                const SizedBox(height: 40),

                /// LOGIN CARD
                Container(

                  width: 300,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),

                  decoration: BoxDecoration(
                    color: const Color(0xFF8FBF60),
                    borderRadius: BorderRadius.circular(28),
                  ),

                  child: Column(

                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                    children: [

                      /// EMAIL
                      const Text(
                        "Email",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Container(

                        height: 42,

                        decoration: BoxDecoration(
                          color: const Color(0xFFAEC98A),
                          borderRadius: BorderRadius.circular(30),
                        ),

                        child: TextField(

                          controller: _emailController,

                          style: const TextStyle(
                            fontSize: 14,
                          ),

                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding:
                            EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      /// PASSWORD
                      const Text(
                        "Password",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Container(

                        height: 42,

                        decoration: BoxDecoration(
                          color: const Color(0xFFAEC98A),
                          borderRadius: BorderRadius.circular(30),
                        ),

                        child: TextField(

                          controller: _passwordController,

                          obscureText: true,

                          style: const TextStyle(
                            fontSize: 14,
                          ),

                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding:
                            EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      /// ERROR MESSAGE
                      if (_errorMessage != null)

                        Container(

                          padding:
                          const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),

                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius:
                            BorderRadius.circular(10),
                          ),

                          child: Text(

                            _errorMessage!,

                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),

                            textAlign: TextAlign.center,
                          ),
                        ),

                      const SizedBox(height: 14),

                      /// LOGIN BUTTON
                      Center(

                        child: SizedBox(

                          width: 120,
                          height: 38,

                          child: ElevatedButton(

                            onPressed:
                            _isLoading
                                ? null
                                : _handleLogin,

                            style:
                            ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFFD4B8C7),
                              foregroundColor:
                              Colors.black87,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),

                            child:
                            _isLoading

                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child:
                              CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )

                                : const Text(
                              "Login",
                              style: TextStyle(
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// REGISTER
                      Row(

                        mainAxisAlignment:
                        MainAxisAlignment.center,

                        children: [

                          const Text(
                            "Don't have an account? ",
                            style: TextStyle(
                              fontSize: 13,
                            ),
                          ),

                          GestureDetector(

                            onTap: () {

                              Navigator.pushNamed(
                                context,
                                '/register',
                              );

                            },

                            child: const Text(

                              "Sign up",

                              style: TextStyle(
                                color: Color(0xFF1A73E8),
                                fontWeight:
                                FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}