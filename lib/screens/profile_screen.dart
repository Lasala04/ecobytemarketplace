import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // ADD THIS IMPORT
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../widgets/rating_display.dart';
import '../main.dart';
import 'profile_edit_screen.dart';
import 'item_management_screen.dart';
import 'sales_history_screen.dart';
import 'purchase_history_screen.dart';
import 'seller_reviews_screen.dart';
import 'favorites_screen.dart';
import '../models/profile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final SupabaseClient _supabase = Supabase.instance.client; // ADD THIS
  Profile? _profile;
  bool _isLoading = true;
  late Stream<Profile> _profileStream;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _setupProfileStream();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final profile = await _profileService.getCurrentUserProfile();
    setState(() {
      _profile = profile;
      _isLoading = false;
    });
  }

  void _setupProfileStream() {
    // FIXED: Use Supabase directly since AuthService might not have getCurrentUser()
    final currentUser = _supabase.auth.currentUser;
    if (currentUser != null) {
      _profileStream = _profileService.getProfileStream(currentUser.id);
      _profileStream.listen((updatedProfile) {
        if (mounted) {
          setState(() {
            _profile = updatedProfile;
          });
        }
      });
    }
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const SplashScreenWrapper(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSeller = _profile?.role == 'seller';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Header Section (fixed at top)
          _buildProfileHeader(colorScheme, isSeller), // FIXED: Pass isSeller parameter

          // Content Section (scrollable)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),

                    // About Section
                    _buildSectionTitle('About', colorScheme),
                    const SizedBox(height: 12),
                    _buildAboutSection(colorScheme),
                    const SizedBox(height: 24),

                    // Stats Section
                    _buildSectionTitle('Stats', colorScheme),
                    const SizedBox(height: 12),
                    _buildStatsSection(colorScheme, isSeller),
                    const SizedBox(height: 24),

                    // Menu Items Section
                    _buildSectionTitle('Menu', colorScheme),
                    const SizedBox(height: 12),
                    _buildMenuItems(colorScheme, isSeller),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FIXED: Add isSeller parameter to _buildProfileHeader
  Widget _buildProfileHeader(ColorScheme colorScheme, bool isSeller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary.withOpacity(0.3),
            colorScheme.secondary.withOpacity(0.2),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Avatar
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.secondary,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _getInitials(_profile?.fullName, _profile?.email),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Name
            Text(
              _profile?.fullName ?? _profile?.email ?? 'User',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Email
            Text(
              _profile?.email ?? '',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),

            // Rating Display for Sellers
            if (isSeller && _profile != null && _profile!.averageRating > 0) // ADDED null check
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: RatingDisplay(
                  rating: _profile!.averageRating,
                  reviewCount: _getReviewCountFromRating(_profile!.averageRating),
                  iconSize: 18,
                  alignment: MainAxisAlignment.center,
                ),
              ),

            const SizedBox(height: 16),

            // Role Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.5),
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getRoleIcon(_profile?.role),
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    (_profile?.role ?? 'User').toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Text(
        (_profile?.bio?.isNotEmpty == true)
            ? _profile!.bio!
            : "No bio added. Tap 'Edit Profile' to add a bio.",
        style: TextStyle(
          fontSize: 15,
          color: colorScheme.onSurfaceVariant,
          height: 1.5,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildStatsSection(ColorScheme colorScheme, bool isSeller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 16) / 3;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatCard(
              context,
              icon: isSeller ? Icons.shopping_bag : Icons.shopping_cart,
              label: isSeller ? 'Items Sold' : 'Items Bought',
              value: _profile?.itemsSold.toString() ?? '0',
              width: cardWidth,
            ),
            _buildStatCard(
              context,
              icon: isSeller ? Icons.star : Icons.favorite,
              label: isSeller ? 'Rating' : 'Favorites',
              value: isSeller
                  ? (_profile?.averageRating.toStringAsFixed(1) ?? '0.0')
                  : (_profile?.itemsListed.toString() ?? '0'),
              width: cardWidth,
            ),
            _buildStatCard(
              context,
              icon: isSeller ? Icons.recycling : Icons.eco,
              label: isSeller ? 'Pounds Reduced' : 'Waste Reduced',
              value: isSeller
                  ? '${_profile?.poundsReduced.toStringAsFixed(1) ?? '0.0'} lbs'
                  : '${_profile?.poundsReduced.toStringAsFixed(1) ?? '0.0'} lbs',
              width: cardWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _buildMenuItems(ColorScheme colorScheme, bool isSeller) {
    return Column(
      children: [
        // EDIT PROFILE - For all users
        _buildMenuTile(
          icon: Icons.edit,
          title: 'Edit Profile',
          subtitle: 'Update your personal information',
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfileEditScreen(),
              ),
            );
            _loadProfile();
          },
        ),
        const SizedBox(height: 12),

        // MY FAVORITES - ONLY for buyers (HIDDEN for sellers)
        if (!isSeller) ...[
          _buildMenuTile(
            icon: Icons.favorite,
            title: 'My Favorites',
            subtitle: 'View your saved items',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FavoritesScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],

        // MANAGE ITEMS - ONLY for sellers (HIDDEN for buyers)
        if (isSeller) ...[
          _buildMenuTile(
            icon: Icons.inventory_2,
            title: 'Manage Items',
            subtitle: 'View and manage your listings',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ItemManagementScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],

        // REVIEWS - Different labels and behavior based on role
        _buildMenuTile(
          icon: Icons.reviews,
          title: isSeller ? 'Buyer Reviews' : 'My Reviews',
          subtitle: isSeller ? 'Reviews from your buyers' : 'Reviews you\'ve written',
          onTap: () {
            if (isSeller && _profile != null) { // ADDED null check
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SellerReviewsScreen(
                    sellerId: _profile!.id,
                    sellerName: _profile!.fullName ?? _profile!.email ?? 'Seller',
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Buyer reviews feature coming soon!')),
              );
            }
          },
        ),
        const SizedBox(height: 12),

        // SALES HISTORY - ONLY for sellers (HIDDEN for buyers)
        if (isSeller) ...[
          _buildMenuTile(
            icon: Icons.history,
            title: 'Sales History',
            subtitle: 'View your completed sales',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SalesHistoryScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],

        // PURCHASE HISTORY - ONLY for buyers (HIDDEN for sellers)
        if (!isSeller) ...[
          _buildMenuTile(
            icon: Icons.shopping_bag,
            title: 'Purchase History',
            subtitle: 'View your purchase history',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurchaseHistoryScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],

        // LOGOUT - Always at bottom with warning style
        _buildMenuTile(
          icon: Icons.logout,
          title: 'Logout',
          subtitle: 'Sign out of your account',
          onTap: _logout,
          isDestructive: true,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildSectionTitle(String text, ColorScheme colorScheme) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildStatCard(
      BuildContext context, {
        required IconData icon,
        required String label,
        required String value,
        required double width,
      }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: width,
      height: 120,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 28,
            color: colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurface.withOpacity(0.7),
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isDestructive ? Colors.red : colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceVariant,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withOpacity(0.1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: colorScheme.onSurface.withOpacity(0.5),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String? fullName, String? email) {
    if (fullName != null && fullName.isNotEmpty) {
      final parts = fullName.trim().split(' ');
      if (parts.length > 1) {
        return (parts[0][0] + parts[1][0]).toUpperCase();
      }
      return parts[0][0].toUpperCase();
    }
    if (email != null && email.isNotEmpty) {
      final parts = email.split('@');
      if (parts.isNotEmpty) return parts[0][0].toUpperCase();
    }
    return 'U';
  }

  IconData _getRoleIcon(String? role) {
    if (role == 'seller') return Icons.storefront;
    if (role == 'buyer') return Icons.shopping_cart;
    return Icons.person;
  }

  int _getReviewCountFromRating(double rating) {
    return (rating * 2).round();
  }
}