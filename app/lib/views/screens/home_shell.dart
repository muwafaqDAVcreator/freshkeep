import 'package:flutter/material.dart';

import '../widgets/sync_status_banner.dart';
import 'dashboard/dashboard_screen.dart';
import 'pantry/pantry_list_screen.dart';
import 'planner/meal_planner_screen.dart';
import 'recipes/recipe_list_screen.dart';
import 'shopping/shopping_list_screen.dart';

/// Main navigation: Material 3 bottom NavigationBar with five tabs.
/// IndexedStack keeps each tab's scroll position and search text.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                DashboardScreen(onNavigate: _go),
                const PantryListScreen(),
                const RecipeListScreen(),
                const MealPlannerScreen(),
                const ShoppingListScreen(),
              ],
            ),
          ),
          const SyncStatusBanner(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.kitchen_outlined), selectedIcon: Icon(Icons.kitchen), label: 'Pantry'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Recipes'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Planner'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Shopping'),
        ],
      ),
    );
  }
}
