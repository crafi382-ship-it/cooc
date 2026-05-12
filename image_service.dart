import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/app_error.dart';

class ImageService {
  static final _picker = ImagePicker();
  static final _client = Supabase.instance.client;

  static Future<String?> pickFromGallery() async {
    try {
      final xFile =
          await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (xFile == null) return null;
      return _saveLocally(File(xFile.path));
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<String?> pickFromCamera() async {
    try {
      final xFile =
          await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
      if (xFile == null) return null;
      return _saveLocally(File(xFile.path));
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<String> _saveLocally(File file) async {
    final dir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(dir.path, 'note_images'));
    if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}';
    final dest = File(p.join(imagesDir.path, fileName));
    await file.copy(dest.path);
    return dest.path;
  }

  static Future<String?> uploadToCloud(String localPath, String noteId) async {
    try {
      final file = File(localPath);
      if (!await file.exists()) return null;
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;
      final ext = p.extension(localPath);
      final remotePath =
          '$userId/$noteId/${DateTime.now().millisecondsSinceEpoch}$ext';
      await _client.storage.from('note-images').upload(remotePath, file);
      return _client.storage.from('note-images').getPublicUrl(remotePath);
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteLocal(String localPath) async {
    try {
      final file = File(localPath);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
