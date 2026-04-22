import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';

class ImageService {
  ImageService._();

  static final ImagePicker _picker = ImagePicker();
  static const Uuid _uuid = Uuid();

  /// Captures a photo with the camera and returns a compressed file path
  /// stored in the app's documents directory. Returns null if user cancels.
  static Future<String?> captureBill() async {
    final XFile? shot = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: AppConstants.billImageQuality,
      maxWidth: AppConstants.billImageMaxWidth.toDouble(),
    );
    if (shot == null) return null;
    return _compressAndPersist(File(shot.path));
  }

  static Future<String> _compressAndPersist(File source) async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory billsDir = Directory(p.join(docs.path, 'bills'));
    if (!billsDir.existsSync()) {
      billsDir.createSync(recursive: true);
    }
    final String targetPath =
        p.join(billsDir.path, '${_uuid.v4()}.jpg');

    final compressed = await FlutterImageCompress.compressAndGetFile(
      source.absolute.path,
      targetPath,
      quality: AppConstants.billImageQuality,
      minWidth: AppConstants.billImageMaxWidth,
      format: CompressFormat.jpeg,
    );

    if (compressed == null) {
      // Fallback: just move the original file.
      source.copySync(targetPath);
      return targetPath;
    }
    return compressed.path;
  }
}
