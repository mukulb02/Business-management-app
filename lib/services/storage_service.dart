import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

/// Handles uploading product images to Cloudinary instead of Firebase
/// Storage — Firebase Storage now requires the paid Blaze plan just to
/// enable it, even though usage itself is still free within its quota.
/// Cloudinary's free tier (25GB storage/bandwidth) needs no credit card
/// and works well for a small product catalog like this.
///
/// Setup (see README.md "Image hosting setup" for full steps):
///   1. Create a free account at cloudinary.com
///   2. Note your "Cloud name" from the dashboard
///   3. Settings → Upload → Add upload preset → Signing Mode: Unsigned
///   4. Put both values into AppConstants below
class StorageService {
  Future<String> uploadProductImageBytes(Uint8List bytes) async {
    if (AppConstants.cloudinaryCloudName == 'REPLACE_ME' ||
        AppConstants.cloudinaryUploadPreset == 'REPLACE_ME') {
      throw Exception(
        'Cloudinary is not configured yet. Set cloudinaryCloudName and '
        'cloudinaryUploadPreset in lib/utils/constants.dart — see README.md '
        '"Image hosting setup".',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'product.jpg'));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Image upload failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['secure_url'] as String;
  }

  /// Cloudinary deletion requires a signed (server-side) request — not
  /// something we can do safely from the app without exposing your API
  /// secret. Old images from replaced/deleted products are simply left in
  /// your Cloudinary media library; free-tier storage is generous enough
  /// that this isn't a practical concern for a small product catalog.
  Future<void> deleteImage(String url) async {
    // Intentional no-op — see comment above.
  }
}
