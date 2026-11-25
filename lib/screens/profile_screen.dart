import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';

class _MenuEntry {
  final IconData icon;
  final String title;
  final String sub;
  const _MenuEntry(this.icon, this.title, this.sub);
}

const _menu = [
  _MenuEntry(Icons.track_changes_outlined, 'Monthly budget', 'RM 1,200 per month'),
  _MenuEntry(Icons.notifications_outlined, 'Notifications', 'Budget alerts, reminders'),
  _MenuEntry(Icons.person_outline, 'Account settings', 'Name, email, university'),
  _MenuEntry(Icons.shield_outlined, 'Privacy & security', 'Password, data control'),
];

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Text('Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Text('AR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.white)),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Adib Rahman', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.white)),
                                const SizedBox(height: 2),
                                const Text('adib.rahman@siswa.um.edu.my', style: TextStyle(fontSize: 10.5, color: AppColors.green200)),
                                const SizedBox(height: 6),
                                Row(
                                  children: const [
                                    Icon(Icons.menu_book_outlined, size: 11, color: AppColors.white),
                                    SizedBox(width: 5),
                                    Text('Universiti Malaya \u00b7 Year 2', style: TextStyle(fontSize: 10, color: AppColors.green100, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        border: Border.all(color: AppColors.gray200),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < _menu.length; i++)
                            _MenuTile(
                              icon: _menu[i].icon,
                              title: _menu[i].title,
                              sub: _menu[i].sub,
                              showBorder: i != _menu.length - 1,
                            ),
                        ],
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        border: Border.all(color: AppColors.gray200),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _MenuTile(
                        icon: Icons.logout_outlined,
                        title: 'Log out',
                        sub: '',
                        danger: true,
                        showBorder: false,
                        showChevron: false,
                        onTap: () => Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final bool danger;
  final bool showBorder;
  final bool showChevron;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.sub,
    this.danger = false,
    this.showBorder = true,
    this.showChevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: showBorder ? const Border(bottom: BorderSide(color: AppColors.gray100)) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: danger ? AppColors.redBg : AppColors.green100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 15, color: danger ? AppColors.red : AppColors.green700),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: danger ? AppColors.red : AppColors.ink)),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(sub, style: const TextStyle(fontSize: 9.5, color: AppColors.gray500)),
                  ],
                ],
              ),
            ),
            if (showChevron) const Icon(Icons.chevron_right, size: 16, color: AppColors.gray300),
          ],
        ),
      ),
    );
  }
}
