import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'seller_home_screen.dart';
import 'buyer_home_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'create_item_screen.dart'; // Import for creating items

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  String? userRole;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final profile = await AuthService().fetchProfile();
    if (!mounted) return;
    setState(() {
      userRole = profile?['role'];
    });
  }

  List<Widget> get _pages {
    if (userRole == 'seller') {
      return [
        const SellerHomeScreen(),
        const MessagesScreen(),
        const ProfileScreen(),
      ];
    } else {
      // Buyers see the new BuyerHomeScreen (which includes marketplace functionality)
      return [
        const BuyerHomeScreen(),
        const MessagesScreen(),
        const ProfileScreen(),
      ];
    }
  }

  void _onFabPressed() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateItemScreen()),
    );

    // Optional: If sellerHomeScreen supports refresh via external trigger, trigger it here
    // You might need a global state or callback to refresh seller home on new item creation
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (userRole == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colorScheme.primary.withValues(alpha: 0.15),
                colorScheme.surface,
              ],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    // Simplified navigation - both roles have 3 tabs
    final navItems = userRole == 'seller'
        ? [
      _navBarIcon(Icons.dashboard, 'Dashboard', 0, colorScheme),
      _navBarIcon(Icons.chat, 'Messages', 1, colorScheme),
      _navBarIcon(Icons.person, 'Profile', 2, colorScheme),
    ]
        : [
      _navBarIcon(Icons.storefront, 'Marketplace', 0, colorScheme),
      _navBarIcon(Icons.chat, 'Messages', 1, colorScheme),
      _navBarIcon(Icons.person, 'Profile', 2, colorScheme),
    ];

    return Scaffold(
      extendBody: true,
      body: _pages[_currentIndex],
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.82),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, -2),
                ),
              ],
              border: Border.all(color: colorScheme.surface, width: 0.6),
            ),
            child: BottomNavigationBar(
              backgroundColor: Colors.transparent,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              selectedItemColor: colorScheme.primary,
              unselectedItemColor: Colors.white70,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400),
              showUnselectedLabels: true,
              iconSize: 29,
              items: navItems,
              currentIndex: _currentIndex,
              onTap: (i) => setState(() => _currentIndex = i),
            ),
          ),
        ),
      ),

      // Added Floating Action Button for seller dashboard tab only
      floatingActionButton: (userRole == 'seller' && _currentIndex == 0)
          ? FloatingActionButton.extended(
        onPressed: _onFabPressed,
        icon: const Icon(Icons.add),
        label: const Text('List Item'),
      )
          : null,

      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  BottomNavigationBarItem _navBarIcon(
      IconData icon,
      String label,
      int idx,
      ColorScheme scheme,
      ) {
    final isActive = _currentIndex == idx;
    return BottomNavigationBarItem(
      icon: Stack(
        alignment: Alignment.center,
        children: [
          if (isActive)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.33),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          Icon(icon, size: 28),
        ],
      ),
      label: label,
    );
  }
}