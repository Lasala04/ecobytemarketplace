import 'package:flutter/material.dart';
import '../services/transaction_service.dart';
import '../screens/purchase_summary_screen.dart'; // Added import

class ChatPurchaseFlow extends StatefulWidget {
  final String itemId;
  final String sellerId;
  final String conversationId;
  final Map<String, dynamic> itemDetails;

  const ChatPurchaseFlow({
    super.key,
    required this.itemId,
    required this.sellerId,
    required this.conversationId,
    required this.itemDetails,
  });

  @override
  State<ChatPurchaseFlow> createState() => _ChatPurchaseFlowState();
}

class _ChatPurchaseFlowState extends State<ChatPurchaseFlow> {
  final TransactionService _transactionService = TransactionService();
  bool _isProcessing = false;

  void _proceedWithPurchase() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PurchaseSummaryScreen(
          itemId: widget.itemId,
          sellerId: widget.sellerId,
          conversationId: widget.conversationId,
          itemDetails: widget.itemDetails,
        ),
      ),
    );
  }

  Future<void> _cancelPurchase() async {
    // Store context locally before async operations
    final currentContext = context;

    final confirmed = await showDialog<bool>(
      context: currentContext,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Purchase'),
        content: const Text('Are you sure you want to cancel your purchase?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      setState(() => _isProcessing = true);

      try {
        // Create transaction record
        final transactionId = await _transactionService.createTransaction(
          itemId: widget.itemId,
          sellerId: widget.sellerId,
        );

        // Mark as cancelled
        await _transactionService.cancelTransaction(transactionId);

        // Archive chat
        await _transactionService.archiveChat(widget.conversationId);

        if (!mounted) return;
        ScaffoldMessenger.of(currentContext).showSnackBar(
          const SnackBar(content: Text('Purchase cancelled')),
        );

        // Navigate back or refresh chat
        if (!mounted) return;
        Navigator.pop(currentContext);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      } finally {
        if (mounted) {
          setState(() => _isProcessing = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _proceedWithPurchase,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: _isProcessing
                ? const CircularProgressIndicator()
                : const Text('Proceed with Item Purchase?'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _isProcessing ? null : _cancelPurchase,
            child: const Text('Cancel Purchase'),
          ),
        ),
      ],
    );
  }
}