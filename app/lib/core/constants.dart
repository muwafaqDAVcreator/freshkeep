import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// App-wide constants. Lists here must match the backend validators.
class AppConstants {
  AppConstants._();

  static const appName = 'FreshKeep';

  /// Default backend URL. Override at build time with
  /// `--dart-define=API_URL=https://your-server.com` or change it in Settings.
  static String get defaultApiUrl {
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kIsWeb) return 'http://localhost:3000';
    // The Android emulator reaches the host PC through 10.0.2.2.
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  static const requestTimeout = Duration(seconds: 10);
  static const autoSyncInterval = Duration(seconds: 45);

  /// Items expiring within this many days count as "use soon".
  static const expiringSoonDays = 3;

  static const pantryCategories = [
    'Dairy',
    'Meat & Fish',
    'Fruit & Veg',
    'Bakery',
    'Grains',
    'Canned',
    'Drinks',
    'Snacks',
    'Spices',
    'Other',
  ];
  static const pantryLocations = ['Fridge', 'Freezer', 'Pantry'];
  static const mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
  static const units = ['pcs', 'g', 'kg', 'ml', 'L', 'pack', 'can', 'bottle', 'cup', 'tbsp'];

  static const categoryIcons = <String, IconData>{
    'Dairy': Icons.egg_alt_outlined,
    'Meat & Fish': Icons.set_meal_outlined,
    'Fruit & Veg': Icons.eco_outlined,
    'Bakery': Icons.bakery_dining_outlined,
    'Grains': Icons.rice_bowl_outlined,
    'Canned': Icons.inventory_2_outlined,
    'Drinks': Icons.local_drink_outlined,
    'Snacks': Icons.cookie_outlined,
    'Spices': Icons.grass_outlined,
    'Other': Icons.category_outlined,
  };

  static const locationIcons = <String, IconData>{'Fridge': Icons.kitchen_outlined, 'Freezer': Icons.ac_unit, 'Pantry': Icons.shelves};

  static const mealIcons = <String, IconData>{
    'Breakfast': Icons.free_breakfast_outlined,
    'Lunch': Icons.lunch_dining_outlined,
    'Dinner': Icons.dinner_dining_outlined,
    'Snack': Icons.icecream_outlined,
  };
}
