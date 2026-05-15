import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String cloudName = 'dgw14bcop';
  static const String uploadPreset = 'jowardrobe_unsigned';
  static final Uri _uploadUri = Uri.parse(
    'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
  );

  final ImagePicker _picker;
  final http.Client _client;

  CloudinaryService({
    ImagePicker? picker,
    http.Client? client,
  })  : _picker = picker ?? ImagePicker(),
        _client = client ?? http.Client();

  Future<List<XFile>> pickMultipleImages() async {
    return _picker.pickMultiImage(imageQuality: 90);
  }

  Future<List<String>> uploadImages(List<XFile> images) async {
    final uploadedUrls = <String>[];

    for (final image in images) {
      uploadedUrls.add(await uploadImage(image));
    }

    return uploadedUrls;
  }

  Future<String> uploadImage(XFile image) async {
    final request = http.MultipartRequest('POST', _uploadUri)
      ..fields['upload_preset'] = uploadPreset;

    request.files.add(
      http.MultipartFile(
        'file',
        image.openRead(),
        await image.length(),
        filename: image.name,
      ),
    );

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloudinary upload failed: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final secureUrl = data['secure_url'] as String?;

    if (secureUrl == null ||
        secureUrl.trim().isEmpty ||
        !secureUrl.startsWith('https://res.cloudinary.com/')) {
      throw Exception('Cloudinary response did not include a valid secure_url.');
    }

    return secureUrl;
  }
}
