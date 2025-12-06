import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // Your Cloud Name
  final String _cloudName = "de0ol6rev";

  // Your Upload Preset
  final String _uploadPreset = "book_borrowing";

  // IMPORTANT: Add your API Key here (found in Cloudinary Dashboard > Settings > API Keys)
  // You can find this at: https://console.cloudinary.com/settings/api-keys
  final String _apiKey = "286492239856574";

  Future<String?> uploadImage(XFile imageFile) async {
    try {
      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['api_key'] = _apiKey;

      final bytes = await imageFile.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: imageFile.name),
      );

      print('Uploading to Cloudinary...');
      print('Cloud Name: $_cloudName');
      print('Upload Preset: $_uploadPreset');
      print('File size: ${bytes.length} bytes');

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonMap = jsonDecode(responseString);

      print('Response status: ${response.statusCode}');
      print('Response body: $responseString');

      if (response.statusCode == 200) {
        return jsonMap['secure_url'];
      } else {
        print("Upload failed: ${jsonMap['error']['message']}");
        return null;
      }
    } catch (e) {
      print("Error uploading to Cloudinary: $e");
      return null;
    }
  }
}
