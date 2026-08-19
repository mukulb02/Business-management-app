// ===========================================================================
// TEMPLATE CONFIGURATION
// ===========================================================================
// This app was built for Himachal Photo House, but everything business-
// specific lives in this one file (plus lib/utils/theme.dart for colors,
// web/manifest.json + web/index.html for the browser/home-screen branding,
// and functions/index.js's BUSINESS_NAME constant for push notification
// text). To reuse this template for a different business, that's the full
// list of places to touch — see README.md "Reusing this for another
// business" for the step-by-step setup (Firebase project, Cloudinary
// account, etc).
// ===========================================================================
class AppConstants {
  static const appName = 'Himachal Photo House';

  // Set this to your business WhatsApp/contact number for the "Contact Us" screen.
  static const supportPhone = '+91XXXXXXXXXX';
  static const supportEmail = 'support@himachalphotohouse.com';

  static const indiaPostTrackingBaseUrl =
      'https://www.indiapost.gov.in/_layouts/15/dop.portal.tracking/trackconsignment.aspx';

  // Cloudinary (used for product image uploads instead of Firebase
  // Storage — see README.md "Image hosting setup"). Get these from your
  // free Cloudinary dashboard: cloudName is shown on the dashboard home;
  // uploadPreset is one you create under Settings → Upload → Upload
  // presets → Add upload preset, with Signing Mode set to "Unsigned".
  static const cloudinaryCloudName = 'wp1amal1';
  static const cloudinaryUploadPreset = 'photohouse';

  // Web-only OAuth client ID required by the `google_sign_in` package on
  // Flutter Web (the Android/iOS builds don't need this — they use the
  // values already baked into firebase_options.dart / google-services.json).
  // Get it from: Firebase Console → Authentication → Sign-in method →
  // Google → click to expand → "Web SDK configuration" → "Web client ID".
  // It looks like: 38169673802-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.apps.googleusercontent.com
  static const googleWebClientId = '38169673802-sduas6d57r3dc1ub4oen3h3a3jrhhnnp.apps.googleusercontent.com';

  static const defaultProductCategories = [
    'Wooden Frame',
    'Metal Frame',
    'Collage Frame',
    'Table Frame',
    'Custom Frame',
  ];

  static const List<String> inventoryUnits = ['pcs', 'sheets', 'meters', 'rolls', 'kg', 'boxes'];
}
