import 'package:flutter/material.dart';
import 'package:sigsure/common/custom_form_button.dart';
import 'package:sigsure/common/custom_input_field.dart';
import 'package:sigsure/common/page_header.dart';
import 'package:sigsure/common/page_heading.dart';
import 'package:sigsure/login_page.dart';
import 'package:sigsure/services/auth_service.dart';
import 'package:sigsure/upload_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _signupFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xffEEF1F3),
        body: Column(
          children: [
            const PageHeader(),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: _signupFormKey,
                    child: Column(
                      children: [
                        const PageHeading(
                          title: 'Sign Up',
                        ),
                        CustomInputField(
                          labelText: 'Name',
                          hintText: 'Your name',
                          controller: _nameController,
                          validator: (textValue) {
                            if (textValue == null || textValue.isEmpty) {
                              return 'Name is required!';
                            }
                            return null;
                          }
                        ),
                        const SizedBox(height: 16),
                        CustomInputField(
                          labelText: 'Email',
                          hintText: 'Your email address',
                          controller: _emailController,
                          validator: (textValue) {
                            if (textValue == null || textValue.isEmpty) {
                              return 'Email is required!';
                            }
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(textValue)) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          }
                        ),
                        const SizedBox(height: 16),
                        CustomInputField(
                          labelText: 'Password',
                          hintText: 'Your password',
                          controller: _passwordController,
                          obscureText: true,
                          suffixIcon: true,
                          validator: (textValue) {
                            if (textValue == null || textValue.isEmpty) {
                              return 'Password is required!';
                            }
                            if (textValue.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          }
                        ),
                        const SizedBox(height: 16),
                        CustomInputField(
                          labelText: 'Confirm Password',
                          hintText: 'Confirm your password',
                          controller: _confirmPasswordController,
                          obscureText: true,
                          suffixIcon: true,
                          validator: (textValue) {
                            if (textValue == null || textValue.isEmpty) {
                              return 'Confirm password is required!';
                            }
                            if (textValue != _passwordController.text) {
                              return 'Passwords do not match!';
                            }
                            return null;
                          }
                        ),
                        const SizedBox(height: 22),
                        CustomFormButton(
                          innerText: _isLoading ? 'Please wait...' : 'Sign up',
                          onPressed: _isLoading ? null : _handleSignup,
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: size.width * 0.8,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Already have an account? ',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xff939393),
                                    fontWeight: FontWeight.bold),
                              ),
                              GestureDetector(
                                onTap: () => {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => const LoginPage()))
                                },
                                child: const Text(
                                  'Log-in',
                                  style: TextStyle(
                                      fontSize: 15,
                                      color: Color(0xff748288),
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSignup() async {
    if (_signupFormKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      bool success = await _authService.signup(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.push(
          context, 
          MaterialPageRoute(builder: (context) => const UploadPage())
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signup failed. Please try again.')),
        );
      }
    }
  }
}
