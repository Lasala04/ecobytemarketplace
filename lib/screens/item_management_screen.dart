import 'package:flutter/material.dart';
import '../services/item_management_service.dart';
import 'item_detail_screen.dart'; // Make sure to import this

class ItemManagementScreen extends StatefulWidget {
  const ItemManagementScreen({super.key});

  @override
  State<ItemManagementScreen> createState() => _ItemManagementScreenState();
}

class _ItemManagementScreenState extends State<ItemManagementScreen> {
  final ItemManagementService _itemService = ItemManagementService();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  String _currentFilter = 'all';
  final Map<String, bool> _selectedItems = {};
  bool _selectionMode = false;

  // Available filters
  final List<Map<String, dynamic>> _filters = [
    {'value': 'all', 'label': 'All Items'},
    {'value': 'active', 'label': 'Active'},
    {'value': 'sold', 'label': 'Sold'},
    {'value': 'inactive', 'label': 'Inactive'},
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);
    try {
      final items = await _itemService.getSellerItems(status: _currentFilter == 'all' ? null : _currentFilter);

      // FIX: Proper type casting
      final List<Map<String, dynamic>> itemsData = items as List<Map<String, dynamic>>;

      setState(() {
        _items = itemsData;
        _isLoading = false;
        _selectedItems.clear();
        _selectionMode = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load items: $e')),
        );
      }
    }
  }

  void _toggleSelection(String itemId) {
    setState(() {
      if (_selectedItems.containsKey(itemId)) {
        _selectedItems.remove(itemId);
      } else {
        _selectedItems[itemId] = true;
      }
      _selectionMode = _selectedItems.isNotEmpty;
    });
  }

  void _selectAll() {
    setState(() {
      for (final item in _items) {
        _selectedItems[item['id'] as String] = true;
      }
      _selectionMode = true;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedItems.clear();
      _selectionMode = false;
    });
  }

  Future<void> _bulkUpdateStatus(String status) async {
    if (_selectedItems.isEmpty) return;

    final itemIds = _selectedItems.keys.toList();
    try {
      await _itemService.bulkUpdateStatus(itemIds, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${itemIds.length} items marked as $status')),
        );
      }
      _clearSelection();
      _loadItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update items: $e')),
        );
      }
    }
  }

  Future<void> _bulkDelete() async {
    if (_selectedItems.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Items'),
        content: Text('Are you sure you want to delete ${_selectedItems.length} items? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final itemIds = _selectedItems.keys.toList();
      try {
        await _itemService.bulkDeleteItems(itemIds);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${itemIds.length} items deleted')),
          );
        }
        _clearSelection();
        _loadItems();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete items: $e')),
          );
        }
      }
    }
  }

  // Enhanced Item Actions Menu
  Future<void> _showItemActions(BuildContext context, Map<String, dynamic> item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(16),
        child: SafeArea(
          child: _buildActionMenu(context, item),
        ),
      ),
    );

    if (action != null) {
      switch (action) {
        case 'view':
          _viewItemDetails(item);
          break;
        case 'sold':
          await _itemService.markAsSold(item['id'] as String);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item marked as sold')));
          }
          _loadItems();
          break;
        case 'inactive':
          await _itemService.markAsInactive(item['id'] as String);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item marked as inactive')));
          }
          _loadItems();
          break;
        case 'relist':
          await _itemService.markAsActive(item['id'] as String);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item reactivated')));
          }
          _loadItems();
          break;
        case 'delete':
          _showDeleteConfirmation(item);
          break;
      }
    }
  }

  // Enhanced Action Menu for Items
  Widget _buildActionMenu(BuildContext context, Map<String, dynamic> item) {
    final status = item['status'] as String? ?? 'active';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.inventory_2,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Item Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            item['title'] as String? ?? 'Untitled Item',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 20),

          // View Item Button
          _buildActionButton(
            context,
            icon: Icons.remove_red_eye,
            title: 'View Item Details',
            subtitle: 'See how buyers view this item',
            onTap: () => Navigator.pop(context, 'view'),
            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            iconColor: Theme.of(context).colorScheme.primary,
          ),

          const SizedBox(height: 12),

          // Status Change Buttons based on current status
          if (status == 'active') ...[
            _buildActionButton(
              context,
              icon: Icons.check_circle,
              title: 'Mark as Sold',
              subtitle: 'Mark this item as sold',
              onTap: () => Navigator.pop(context, 'sold'),
              backgroundColor: Colors.blue.withOpacity(0.1),
              iconColor: Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildActionButton(
              context,
              icon: Icons.visibility_off,
              title: 'Mark as Inactive',
              subtitle: 'Hide this item from listings',
              onTap: () => Navigator.pop(context, 'inactive'),
              backgroundColor: Colors.orange.withOpacity(0.1),
              iconColor: Colors.orange,
            ),
            const SizedBox(height: 12),
          ] else if (status == 'sold' || status == 'inactive') ...[
            _buildActionButton(
              context,
              icon: Icons.refresh,
              title: status == 'sold' ? 'Relist Item' : 'Reactivate Item',
              subtitle: 'Make this item available again',
              onTap: () => Navigator.pop(context, 'relist'),
              backgroundColor: Colors.green.withOpacity(0.1),
              iconColor: Colors.green,
            ),
            const SizedBox(height: 12),
          ],

          // Delete Item Button
          _buildActionButton(
            context,
            icon: Icons.delete_outline,
            title: 'Delete Item',
            subtitle: 'Permanently remove this listing',
            onTap: () => Navigator.pop(context, 'delete'),
            backgroundColor: Colors.red.withOpacity(0.1),
            iconColor: Colors.red,
            isDestructive: true,
          ),

          const SizedBox(height: 8),

          // Cancel Button
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  // Reusable Action Button Widget
  Widget _buildActionButton(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
        required Color backgroundColor,
        required Color iconColor,
        bool isDestructive = false,
      }) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: backgroundColor,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: iconColor.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: iconColor,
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
                        color: isDestructive ? Colors.red : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Enhanced Delete Confirmation Dialog
  void _showDeleteConfirmation(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.warning_amber,
                color: Colors.orange,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Delete Item?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete "${item['title']}"?',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This action cannot be undone.',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteItem(item['id'] as String);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        );
      },
    );
  }

  // Delete Item Method
  Future<void> _deleteItem(String itemId) async {
    try {
      await _itemService.deleteItem(itemId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item deleted')));
      }
      _loadItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete item: $e')),
        );
      }
    }
  }

  // View Item Details Method
  void _viewItemDetails(Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailScreen(itemId: item['id']),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String text;

    switch (status) {
      case 'active':
        color = Colors.green;
        text = 'Active';
        break;
      case 'sold':
        color = Colors.blue;
        text = 'Sold';
        break;
      case 'inactive':
        color = Colors.orange;
        text = 'Inactive';
        break;
      default:
        color = Colors.grey;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _selectionMode ? '${_selectedItems.length} selected' : 'Manage Items',
          style: TextStyle(color: colorScheme.primary),
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
        actions: [
          if (_selectionMode) ...[
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearSelection,
              tooltip: 'Clear selection',
            ),
            PopupMenuButton<String>(
              onSelected: (action) {
                switch (action) {
                  case 'select_all':
                    _selectAll();
                    break;
                  case 'mark_sold':
                    _bulkUpdateStatus('sold');
                    break;
                  case 'mark_inactive':
                    _bulkUpdateStatus('inactive');
                    break;
                  case 'mark_active':
                    _bulkUpdateStatus('active');
                    break;
                  case 'delete':
                    _bulkDelete();
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'select_all',
                  child: Text('Select All'),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'mark_sold',
                  child: Text('Mark as Sold'),
                ),
                const PopupMenuItem(
                  value: 'mark_active',
                  child: Text('Mark as Active'),
                ),
                const PopupMenuItem(
                  value: 'mark_inactive',
                  child: Text('Mark as Inactive'),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete Selected', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadItems,
              tooltip: 'Refresh',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _currentFilter == filter['value'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(filter['label'] as String),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() => _currentFilter = filter['value'] as String);
                        _loadItems();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Selection Actions Bar
          if (_selectionMode)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: colorScheme.primary.withOpacity(0.1),
              child: Row(
                children: [
                  Text(
                    '${_selectedItems.length} items selected',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: () => _bulkUpdateStatus('sold'),
                        child: const Text('Mark Sold'),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _bulkUpdateStatus('inactive'),
                        child: const Text('Mark Inactive'),
                      ),
                      FilledButton.tonal(
                        onPressed: _bulkDelete,
                        style: FilledButton.styleFrom(backgroundColor: Colors.red.withOpacity(0.1)),
                        child: const Text('Delete', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Items List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                ? _buildEmptyState(colorScheme)
                : RefreshIndicator(
              onRefresh: _loadItems,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final isSelected = _selectedItems.containsKey(item['id'] as String);
                  return _buildItemCard(item, isSelected, colorScheme);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: Colors.white38,
          ),
          const SizedBox(height: 16),
          Text(
            'No items found',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            _currentFilter == 'all'
                ? 'You haven\'t listed any items yet'
                : 'No ${_currentFilter} items found',
            style: TextStyle(color: Colors.white38, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item, bool isSelected, ColorScheme colorScheme) {
    final favoritesCount = (item['favorites'] as List?)?.length ?? 0;
    final status = item['status'] as String? ?? 'active';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isSelected
          ? colorScheme.primary.withOpacity(0.1)
          : colorScheme.surface.withOpacity(0.8),
      shape: isSelected
          ? RoundedRectangleBorder(
        side: BorderSide(color: colorScheme.primary, width: 2),
        borderRadius: BorderRadius.circular(12),
      )
          : null,
      child: InkWell(
        onTap: () => _selectionMode
            ? _toggleSelection(item['id'] as String)
            : _showItemActions(context, item),
        onLongPress: () => _toggleSelection(item['id'] as String),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Selection Checkbox
              if (_selectionMode)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (value) => _toggleSelection(item['id'] as String),
                  ),
                ),

              // Item Image
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: (item['image_urls'] as List?)?.isNotEmpty == true
                      ? DecorationImage(
                    image: NetworkImage((item['image_urls'] as List).first),
                    fit: BoxFit.cover,
                  )
                      : null,
                  color: colorScheme.primary.withOpacity(0.1),
                ),
                child: (item['image_urls'] as List?)?.isEmpty ?? true
                    ? Icon(Icons.image, color: colorScheme.primary)
                    : null,
              ),

              const SizedBox(width: 12),

              // Item Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'] as String? ?? 'Unknown Item',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₱${(item['price'] ?? 0).toStringAsFixed(2)}',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildStatusChip(status),
                        const Spacer(),
                        if (favoritesCount > 0)
                          Row(
                            children: [
                              const Icon(Icons.favorite, size: 12, color: Colors.red),
                              const SizedBox(width: 4),
                              Text(
                                favoritesCount.toString(),
                                style: const TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Action Menu (only in non-selection mode)
              if (!_selectionMode)
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _showItemActions(context, item),
                ),
            ],
          ),
        ),
      ),
    );
  }
}