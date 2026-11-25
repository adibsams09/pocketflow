import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'main_tabs.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _hidePassword = true;

  void _goToApp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainTabs()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.logoGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.eco_outlined, size: 32, color: AppColors.white),
              ),
              const SizedBox(height: 14),
              const Text(
                'MyBudget',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.green900, letterSpacing: -0.3),
              ),
              const SizedBox(height: 26),
              const Text(
                'Manage Your Money,\nManage Your Future',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3, color: AppColors.ink),
              ),
              const SizedBox(height: 10),
              const Text(
                'Track spending, set budgets, and stay on top of student life finances.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.gray500, height: 1.4),
              ),
              const SizedBox(height: 30),
              _FieldLabel('Email'),
              _InputField(hint: 'name@student.edu.my', icon: Icons.mail_outline),
              const SizedBox(height: 16),
              _FieldLabel('Password'),
              _InputField(
                hint: '\u2022\u2022\u2022\u2022\u2022\u2022\u2022\u2022',
                icon: Icons.lock_outline,
                obscure: _hidePassword,
                trailing: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(Icons.visibility_outlined, size: 18, color: AppColors.gray500),
                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                  child: const Text('Forgot password?', style: TextStyle(fontSize: 12.5, color: AppColors.green700, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _goToApp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green700,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 0,
                  ),
                  child: const Text('Log in', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? ", style: TextStyle(fontSize: 13, color: AppColors.gray600)),
                  GestureDetector(
                    onTap: _goToApp,
                    child: const Text('Sign up', style: TextStyle(fontSize: 13, color: AppColors.green700, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.gray700)),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? trailing;

  const _InputField({required this.hint, required this.icon, this.obscure = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gray300, width: 1.4),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.gray500),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              obscureText: obscure,
              style: const TextStyle(fontSize: 14.5, color: AppColors.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: AppColors.gray500),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
