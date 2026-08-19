import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/product_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/order_provider.dart';
import 'routes/app_router.dart';
import 'utils/theme.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Use real browser paths (himachal-photo-house.web.app/shop) instead of
  // the default #/shop hash-based URLs — this is what makes the browser's
  // back/forward buttons behave predictably on Flutter web with go_router.
  // No-op on Android/iOS. Requires the Firebase Hosting SPA rewrite already
  // set up in firebase.json (so a direct/refreshed load of e.g. /admin
  // still serves index.html instead of a 404).
  usePathUrlStrategy();

  // Guard against "[core/duplicate-app] A Firebase App named "[DEFAULT]"
  // already exists". On Android, the Google Services Gradle plugin (driven
  // by google-services.json) auto-initializes a native default FirebaseApp
  // the moment the process starts, before any Dart code runs — so by the
  // time we get here, Firebase.initializeApp() can throw even on a totally
  // fresh launch. Catching the specific error (rather than pre-checking
  // Firebase.apps, which doesn't reliably see that native app in time) is
  // the standard fix: it just means the app is already initialized and
  // usable, so there's nothing to do.
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }

  final notificationService = NotificationService();
  await notificationService.init();

  runApp(MyApp(notificationService: notificationService));
}

class MyApp extends StatelessWidget {
  final NotificationService notificationService;
  const MyApp({super.key, required this.notificationService});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();
    final storageService = StorageService();

    return MultiProvider(
      providers: [
        Provider<FirestoreService>.value(value: firestoreService),
        Provider<StorageService>.value(value: storageService),
        Provider<NotificationService>.value(value: notificationService),
        ChangeNotifierProvider(create: (_) => AuthProvider(authService, notificationService)),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider(firestoreService, storageService)),
        ChangeNotifierProvider(create: (_) => InventoryProvider(firestoreService)),
        ChangeNotifierProvider(create: (_) => OrderProvider(firestoreService)),
      ],
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
