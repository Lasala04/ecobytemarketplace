// lib/screens/meetup_location_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/item.dart';
import 'review_screen.dart';

class MeetupLocationScreen extends StatefulWidget {
  final Item item;
  final String sellerId;
  final String chatId;
  final String saleId;

  const MeetupLocationScreen({
    super.key,
    required this.item,
    required this.sellerId,
    required this.chatId,
    required this.saleId,
  });

  @override
  State<MeetupLocationScreen> createState() => _MeetupLocationScreenState();
}

class _MeetupLocationScreenState extends State<MeetupLocationScreen> {
  bool _purchaseConfirmed = false;

  void _confirmPurchase() {
    setState(() => _purchaseConfirmed = true);

    // Navigate to review screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewScreen(
          saleId: widget.saleId,
          sellerId: widget.sellerId,
          itemName: widget.item.title,
          chatId: widget.chatId, // Add this parameter
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Use item location or default to Manila
    final meetupLocation = LatLng(
        widget.item.latitude ?? 14.5995,
        widget.item.longitude ?? 120.9842
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Meetup Location'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.primary),
      ),
      body: Column(
        children: [
          // Map Section
          Expanded(
            flex: 2,
            child: _buildMapSection(colorScheme, meetupLocation),
          ),

          // Item Info Section
          Expanded(
            flex: 1,
            child: _buildItemInfoSection(colorScheme),
          ),

          // Action Button
          _buildActionButton(colorScheme),
        ],
      ),
    );
  }

  Widget _buildMapSection(ColorScheme colorScheme, LatLng meetupLocation) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: meetupLocation,
        initialZoom: 15.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ecobytemarketplace.app',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: meetupLocation,
              width: 40,
              height: 40,
              child: const Icon(
                Icons.location_pin,
                color: Colors.red,
                size: 40,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildItemInfoSection(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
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
                  color: colorScheme.primary.withOpacity(0.1),
                ),
                child: widget.item.imageUrls.isEmpty
                    ? Icon(Icons.image, color: colorScheme.primary)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.item.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₱${widget.item.price.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.item.description.length > 100
                          ? '${widget.item.description.substring(0, 100)}...'
                          : widget.item.description,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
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
      ),
    );
  }

  Widget _buildActionButton(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _purchaseConfirmed ? null : _confirmPurchase,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _purchaseConfirmed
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
    );
  }
}