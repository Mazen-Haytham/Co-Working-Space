
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String _cloudName = 'x7euanhl';
  static const String _uploadPreset = 'venue_images';

  Future<String> uploadVenueImage(XFile image) async {
    // Validate image size (5 MB maximum)
    final bytes = await image.readAsBytes(); // reads the selected image.

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Image size must not exceed 5 MB');
    }

    // Cloudinary upload endpoint
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    // Create multipart request
    // creates an HTTP multipart request. This is how files are uploaded over HTTP.
    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: image.name,
      ),
    );

    // Send request
    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    final responseData = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        responseData['error']?['message'] ?? 'Image upload failed',
      );
    }

    // Return the secure image URL
    return responseData['secure_url'] as String;
  }
}
