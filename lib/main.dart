import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

// 1. BUILD CONFIGURATION (--dart-define=ENV=prod)
const String appEnv = String.fromEnvironment('ENV', defaultValue: 'DEV');

// Notification Plugin Instance
final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  // 2. GLOBAL ERROR CATCHING
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('Caught UI Error: ${details.exception}');
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Caught Async Error: $error');
      return true;
    };

    // Initialize Local Notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await notificationsPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    runApp(const ProviderScope(child: ShopProApp()));
  }, (error, stackTrace) {
    debugPrint('Zoned Error: $error');
  });
}

// 3. MODELS & MOCK DATA
class Product {
  final String id;
  final String name;
  final double price;
  final IconData icon;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.icon,
  });
}

const mockProducts = [
  Product(id: '1', name: 'Wireless Headphones', price: 2499, icon: Icons.headphones),
  Product(id: '2', name: 'Smart Watch Pro', price: 4999, icon: Icons.watch),
  Product(id: '3', name: 'Mechanical Keyboard', price: 3299, icon: Icons.keyboard),
  Product(id: '4', name: 'USB-C Hub', price: 1199, icon: Icons.usb),
];

// 4. ADVANCED STATE MANAGEMENT (RIVERPOD)
class CartNotifier extends StateNotifier<List<Product>> {
  CartNotifier() : super([]);

  void addItem(Product product) => state = [...state, product];

  void removeItem(Product product) {
    final index = state.indexOf(product);
    if (index != -1) {
      final updated = [...state]..removeAt(index);
      state = updated;
    }
  }

  void clearCart() => state = [];

  double get totalAmount => state.fold(0, (sum, item) => sum + item.price);
}

final cartProvider = StateNotifierProvider<CartNotifier, List<Product>>((ref) {
  return CartNotifier();
});

// MAIN APP WIDGET
class ShopProApp extends StatelessWidget {
  const ShopProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShopPro ($appEnv)',
      debugShowCheckedModeBanner: appEnv == 'DEV',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const ProductCatalogScreen(),
    );
  }
}

// SCREEN 1: PRODUCT CATALOG
class ProductCatalogScreen extends ConsumerWidget {
  const ProductCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('ShopPro [$appEnv]'),
        actions: [
          // Camera Overlay Button (Visual Search / Barcode Scanner)
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Product',
            onPressed: () async {
              final status = await Permission.camera.request();
              if (status.isGranted && context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CameraOverlayScreen()),
                );
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Camera permission denied')),
                );
              }
            },
          ),
          // Cart Button with Badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                ),
              ),
              if (cart.isNotEmpty)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: Colors.red,
                    child: Text(
                      '${cart.length}',
                      style: const TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.85,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: mockProducts.length,
        itemBuilder: (context, index) {
          final product = mockProducts[index];
          return Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(product.icon, size: 56, color: Colors.indigo),
                  Text(
                    product.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('₹${product.price.toStringAsFixed(0)}'),
                  ElevatedButton.icon(
                    onPressed: () {
                      ref.read(cartProvider.notifier).addItem(product);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${product.name} added to cart'),
                          duration: const Duration(milliseconds: 800),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// SCREEN 2: CHECKOUT WITH GPS LOCATION, GALLERY PICKER & NOTIFICATIONS
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _locationText = 'Location not fetched';
  File? _reviewImage;
  bool _loadingLocation = false;

  // Hardware API: Location Coordinates
  Future<void> _fetchLocation() async {
    setState(() => _loadingLocation = true);
    try {
      final status = await Permission.location.request();
      if (!status.isGranted) {
        setState(() => _locationText = 'Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() {
        _locationText =
            'Lat: ${pos.latitude.toStringAsFixed(4)}, Lng: ${pos.longitude.toStringAsFixed(4)}';
      });
    } catch (e) {
      setState(() => _locationText = 'Error fetching GPS: $e');
    } finally {
      setState(() => _loadingLocation = false);
    }
  }

  // Hardware API: Gallery Image Picker
  Future<void> _pickGalleryImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _reviewImage = File(picked.path));
    }
  }

  // Local Notification Trigger
  Future<void> _placeOrder() async {
    await Permission.notification.request();

    const androidDetails = AndroidNotificationDetails(
      'order_channel',
      'Order Updates',
      importance: Importance.max,
      priority: Priority.high,
    );

    await notificationsPlugin.show(
      0,
      'Order Confirmed! 🎉',
      'Your items will be delivered to $_locationText',
      const NotificationDetails(android: androidDetails),
    );

    ref.read(cartProvider.notifier).clearCart();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order Placed! Notification sent.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final total = ref.read(cartProvider.notifier).totalAmount;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: cart.isEmpty
                  ? const Center(child: Text('Your cart is empty'))
                  : ListView.builder(
                      itemCount: cart.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: Icon(cart[i].icon),
                        title: Text(cart[i].name),
                        trailing: Text('₹${cart[i].price.toStringAsFixed(0)}'),
                      ),
                    ),
            ),
            const Divider(),
