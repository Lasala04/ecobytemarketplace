// screens/purchase_confirmation_screen.dart
import 'package:flutter/material.dart';
import '../models/item.dart';
import '../services/sale_service.dart';
import 'meetup_location_screen.dart'; // Add this import

class PurchaseConfirmationScreen extends StatefulWidget {
  final Item item;
  final String sellerId;
  final String chatId;

  const PurchaseConfirmationScreen({
    super.key,
    required this.item,
    required this.sellerId,
    required this.chatId,
  });

  @override
  State<PurchaseConfirmationScreen> createState() => _PurchaseConfirmationScreenState();
}

class _PurchaseConfirmationScreenState extends State<PurchaseConfirmationScreen> {
  final SaleService _saleService = SaleService();
  bool _isProcessing = false;
  bool _purchaseConfirmed = false;

  Future<void> _confirmPurchase() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      // Create sale record
      await _saleService.createSale(
        itemId: widget.item.id,
        sellerId: widget.sellerId,
        weightLbs: 1.0,
      );

      // Get the sale ID (you might need to modify createSale to return the sale ID)
      final sales = await _saleService.getSalesByItemId(widget.item.id);
      final sale = sales.firstWhere((s) => s['status'] == 'pending');
      final saleId = sale['id'] as String;

      setState(() => _purchaseConfirmed = true);

      // Navigate to Meetup Location Screen instead of going back
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MeetupLocationScreen(
              item: widget.item,
              sellerId: widget.sellerId,
              chatId: widget.chatId,
              saleId: saleId,
            ),
          ),
        );
      }

    } catch (e) {
      setState(() => _isProcessing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Purchase failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Confirm Purchase'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.primary),
      ),
      body: _purchaseConfirmed
          ? _buildSuccessState(colorScheme)
          : _buildConfirmationForm(colorScheme),
    );
  }

  Widget _buildConfirmationForm(ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Preview
          _buildItemPreview(colorScheme),
          const SizedBox(height: 32),

          // Purchase Details
          _buildPurchaseDetails(colorScheme),
          const SizedBox(height: 32),

          // Terms and Conditions
          _buildTermsSection(colorScheme),
          const SizedBox(height: 40),

          // Action Buttons
          _buildActionButtons(colorScheme),
        ],
      ),
    );
  }

  Widget _buildItemPreview(ColorScheme colorScheme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Item Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: widget.item.imageUrls.isNotEmpty
                    ? DecorationImage(
                  image: NetworkImage(widget.item.imageUrls.first),
                  fit: BoxFit.cover,
                )
                    : null,
                color: Color.alphaBlend(
                  colorScheme.primary.withValues(
                    alpha: 0.1,
                    colorSpace: colorScheme.primary.colorSpace,
                  ),
                  colorScheme.surface,
                ),
              ),
              child: widget.item.imageUrls.isEmpty
                  ? Icon(Icons.image, color: colorScheme.primary)
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₱${widget.item.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.item.condition,
                    style: TextStyle(
                      color: Color.alphaBlend(
                        colorScheme.onSurface.withValues(
                          alpha: 0.6,
                          colorSpace: colorScheme.onSurface.colorSpace,
                        ),
                        colorScheme.surface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: widget.item.isAvailable ? Colors.green : Colors.grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      widget.item.status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchaseDetails(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Purchase Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        _buildDetailRow('Item Price', '₱${widget.item.price.toStringAsFixed(2)}'),
        _buildDetailRow('Condition', widget.item.condition),
        _buildDetailRow('Category', widget.item.category),
        _buildDetailRow('Status', widget.item.status),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              Colors.blue.withValues(
                alpha: 0.1,
                colorSpace: Colors.blue.colorSpace,
              ),
              colorScheme.surface,
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Color.alphaBlend(
                Colors.blue.withValues(
                  alpha: 0.3,
                  colorSpace: Colors.blue.colorSpace,
                ),
                colorScheme.surface,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.info, color: Colors.blue, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'You will coordinate meetup details with the seller in chat',
                  style: TextStyle(
                    color: Colors.blue[800],
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsSection(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Terms & Conditions',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• By confirming this purchase, you agree to coordinate meetup details with the seller\n'
                '• Ensure you inspect the item before completing the transaction\n'
                '• All sales are final once confirmed\n'
                '• EcoByte is not responsible for item condition or transaction disputes',
            style: TextStyle(
              color: Color.alphaBlend(
                colorScheme.onSurface.withValues(
                  alpha: 0.7,
                  colorSpace: colorScheme.onSurface.colorSpace,
                ),
                colorScheme.surface,
              ),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ColorScheme colorScheme) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _isProcessing ? null : _confirmPurchase,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isProcessing
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
                : const Text(
              'Confirm Purchase',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: _isProcessing ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessState(ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              size: 80,
              color: Colors.green,
            ),
            const SizedBox(height: 24),
            Text(
              'Purchase Confirmed!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your purchase has been confirmed. Please coordinate with the seller for meetup details.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Color.alphaBlend(
                  colorScheme.onSurface.withValues(
                    alpha: 0.7,
                    colorSpace: colorScheme.onSurface.colorSpace,
                  ),
                  colorScheme.surface,
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Return to Chat'),
            ),
          ],
        ),
      ),
    );
  }
}