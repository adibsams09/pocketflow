import 'package:flutter/material.dart';

/// The database stores an icon name for each category; this turns it into
/// a Flutter icon.
const Map<String, IconData> _icons = {
  'account_balance': Icons.account_balance_outlined,
  'school': Icons.school_outlined,
  'family_restroom': Icons.family_restroom_outlined,
  'work_outline': Icons.work_outline,
  'badge': Icons.badge_outlined,
  'volunteer_activism': Icons.volunteer_activism_outlined,
  'savings': Icons.savings_outlined,
  'restaurant': Icons.restaurant_outlined,
  'apartment': Icons.apartment_outlined,
  'home': Icons.home_outlined,
  'menu_book': Icons.menu_book_outlined,
  'print': Icons.print_outlined,
  'laptop': Icons.laptop_outlined,
  'directions_bus': Icons.directions_bus_outlined,
  'luggage': Icons.luggage_outlined,
  'wifi': Icons.wifi,
  'shopping_cart': Icons.shopping_cart_outlined,
  'movie': Icons.movie_outlined,
  'spa': Icons.spa_outlined,
  'local_hospital': Icons.local_hospital_outlined,
  'emergency': Icons.emergency_outlined,
  'bolt': Icons.bolt,
  'more_horiz': Icons.more_horiz,
};

IconData categoryIcon(String name) => _icons[name] ?? Icons.more_horiz;
