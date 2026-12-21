import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImageService {
  final ImagePicker _picker;

  ImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Galeri veya kameradan fotoğraf seçer, uygulamanın kalıcı dizinine kopyalar
  /// ve yeni dosya yolunu döndürür. Kullanıcı iptal ederse null döner.
  Future<String?> pickAndSaveImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );

    if (pickedFile == null) return null;

    // Uygulamaya özel kalıcı belgeler dizinini al
    final appDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(appDir.path, 'pet_photos'));

    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    // Dosya uzantısını koru (bazı Android cihazlarda boş gelirse .jpg kullan)
    final rawExt = p.extension(pickedFile.path);
    final ext = rawExt.isNotEmpty ? rawExt : '.jpg';
    final fileName = 'pet_${DateTime.now().millisecondsSinceEpoch}$ext';
    final targetPath = p.join(photosDir.path, fileName);

    // Geçici cache dosyasını kalıcı hedefe kopyala
    final savedFile = await File(pickedFile.path).copy(targetPath);
    return savedFile.path;
  }

  /// Profil silindiğinde veya fotoğraf güncellendiğinde eski dosyayı diskten siler.
  Future<void> deleteImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return;

    final file = File(imagePath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
