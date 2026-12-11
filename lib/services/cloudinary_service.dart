import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../core/config.dart';

/// Uploads a product photo with an UNSIGNED Cloudinary preset, so no API secret ships in the app.
/// Create the preset in Cloudinary: Settings > Upload > Add upload preset > Signing mode: Unsigned.
/// Without keys it returns the local file path so the flow still works in demo mode.
class CloudinaryService {
  static Future<XFile?> pick() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1400, imageQuality: 85);

  static Future<String> upload(XFile file) async {
    if (!Config.cloudinaryReady) return file.path;
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/${Config.cloudinaryCloud}/image/upload');
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = Config.cloudinaryPreset
      ..fields['folder'] = 'budvmart/products'
      ..files.add(await http.MultipartFile.fromPath('file', file.path));
    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode != 200) throw 'Image upload failed (${res.statusCode})';
    final url = jsonDecode(res.body)['secure_url'] as String;
    return url.replaceFirst('/upload/', '/upload/f_auto,q_auto,w_600/');
  }
}
