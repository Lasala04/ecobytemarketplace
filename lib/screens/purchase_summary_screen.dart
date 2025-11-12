import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../services/transaction_service.dart';
import '../widgets/location_display.dart';
import '../widgets/review_dialog.dart';

class PurchaseSummaryScreen extends StatefulWidget {
  final String itemId;
  final String sellerId;
  final String conversationId;
  final Map<String, dynamic> itemDetails;

  const PurchaseSummaryScreen({
    super.key,
    required this.itemId,
    required this.sellerId,
    required this.conversationId,
    required this.itemDetails,
  });

  @override
  State<PurchaseSummaryScreen> createState() => _PurchaseSummaryScreenState();
}

class _PurchaseSummaryScreenState extends State<PurchaseSummaryScreen> {
  final TransactionService _transactionService = TransactionService();
  bool _isCompleting = false;

  Future<void> _completePurchase() async {
    setState(() => _isCompleting = true);
    try {
      // Create transaction record
      final transactionId = await _transactionService.createTransaction(
        itemId: widget.itemId,
        sellerId: widget.sellerId,
      );

      // Mark as completed
      await _transactionService.completeTransaction(transactionId);

      // Archive chat
      await _transactionService.archiveChat(widget.conversationId);

      // Store context locally to avoid async gap issues
      final currentContext = context;

      if (!mounted) return;

      // Show review dialog - FIXED: Use saleId instead of transactionId
      await showDialog(
        context: currentContext,
        barrierDismissible: false,
        builder: (context) => ReviewDialog(
          saleId: transactionId, // FIXED: Changed parameter name
          sellerId: widget.sellerId,
        ),
      );

      // Navigate to home screen
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(currentContext, '/home', (route) => false);

    } catch (e) {
      // Handle errors safely - FIXED: Use proper context checking
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final meetupLocation = widget.itemDetails['meetup_location'];
    LatLng? location;

    if (meetupLocation != null) {
      location = LatLng(
        (meetupLocation['latitude'] as num).toDouble(),
        (meetupLocation['longitude'] as num).toDouble(),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Summary')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Details
            Row(
              children: [
                if (widget.itemDetails['image_urls'] != null &&
                    (widget.itemDetails['image_urls'] as List).isNotEmpty)
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: NetworkImage(
                            (widget.itemDetails['image_urls'] as List).first),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.itemDetails['title'] ?? 'Unknown Item',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Condition: ${widget.itemDetails['condition'] ?? 'Unknown'}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Meetup Location
            if (location != null)
              LocationDisplay(location: location),

            const Spacer(),

            // Complete Purchase Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isCompleting ? null : _completePurchase,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _isCompleting
                    ? const CircularProgressIndicator()
                    : const Text(
                  'Complete Purchase',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}