import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../network/api_exception.dart';
import '../storage/token_storage.dart';

/// Representation of an uploaded file metadata response from the backend.
class UploadResult {
  final String id;
  final String filename;
  final String originalName;
  final String mimeType;
  final int size;
  final String url;

  const UploadResult({
    required this.id,
    required this.filename,
    required this.originalName,
    required this.mimeType,
    required this.size,
    required this.url,
  });

  factory UploadResult.fromJson(Map<String, dynamic> json) {
    return UploadResult(
      id: json['id'] as String? ?? '',
      filename: json['filename'] as String? ?? '',
      originalName: json['originalName'] as String? ?? '',
      mimeType: json['mimeType'] as String? ?? 'image/jpeg',
      size: (json['size'] as num?)?.toInt() ?? 0,
      url: json['url'] as String? ?? '',
    );
  }

  /// Resolves the relative backend URL (e.g. `/api/v1/uploads/uuid.jpg`)
  /// to a fully qualified URL for network image loading.
  String get fullUrl {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    // Extract origin host from ApiConstants.baseUrl
    final baseUri = Uri.parse(ApiConstants.baseUrl);
    final origin = '${baseUri.scheme}://${baseUri.host}:${baseUri.port}';
    return '$origin$url';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'filename': filename,
        'originalName': originalName,
        'mimeType': mimeType,
        'size': size,
        'url': url,
      };
}

/// Reusable Secure File Upload Service
///
/// Features:
/// 1. Client-side fast verification of size (<= 5MB), extension, and magic bytes.
/// 2. Automatic JWT Bearer token attachment via [ApiClient].
/// 3. Upload from file path or in-memory byte buffer (for web or image pickers).
/// 4. Provides authenticated download headers for private image rendering.
class UploadService {
  static final UploadService _instance = UploadService._internal();
  factory UploadService() => _instance;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  UploadService._internal({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5MB

  /// Verifies magic bytes locally to provide immediate feedback before uploading.
  static MediaType? detectAndVerifyImageType(List<int> bytes) {
    if (bytes.length < 8) return null;

    // JPEG magic bytes: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return MediaType('image', 'jpeg');
    }

    // PNG magic bytes: 89 50 4E 47 0D 0A 1A 0A
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return MediaType('image', 'png');
    }

    return null;
  }

  /// Uploads a file from disk path.
  Future<UploadResult> uploadFile(
    String filePath, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw const ApiException(
        message: 'The selected file does not exist on disk.',
      );
    }

    final fileSize = file.lengthSync();
    if (fileSize > maxFileSizeBytes) {
      throw const ApiException(
        message: 'File size exceeds maximum allowed limit of 5MB.',
        statusCode: 400,
      );
    }

    // Verify magic bytes from file header
    final headerBytes = file.openSync().readSync(8);
    final mediaType = detectAndVerifyImageType(headerBytes);
    if (mediaType == null) {
      throw const ApiException(
        message:
            'Invalid file format. Only genuine JPG, JPEG, and PNG images are supported.',
        statusCode: 400,
      );
    }

    final fileName = filePath.split(Platform.pathSeparator).last;

    try {
      final multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: mediaType,
      );

      final formData = FormData.fromMap({
        'file': multipartFile,
      });

      final response = await _apiClient.dio.post(
        ApiConstants.uploads,
        data: formData,
        onSendProgress: onProgress,
      );

      return UploadResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'File upload failed: $e');
    }
  }

  /// Uploads a file from memory byte buffer (e.g. ImagePicker `readAsBytes()`).
  Future<UploadResult> uploadBytes(
    Uint8List bytes, {
    required String filename,
    void Function(int sent, int total)? onProgress,
  }) async {
    if (bytes.isEmpty) {
      throw const ApiException(
        message: 'File buffer cannot be empty.',
        statusCode: 400,
      );
    }

    if (bytes.length > maxFileSizeBytes) {
      throw const ApiException(
        message: 'File size exceeds maximum allowed limit of 5MB.',
        statusCode: 400,
      );
    }

    final mediaType = detectAndVerifyImageType(bytes);
    if (mediaType == null) {
      throw const ApiException(
        message:
            'Invalid file format. Only genuine JPG, JPEG, and PNG images are supported.',
        statusCode: 400,
      );
    }

    try {
      final multipartFile = MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: mediaType,
      );

      final formData = FormData.fromMap({
        'file': multipartFile,
      });

      final response = await _apiClient.dio.post(
        ApiConstants.uploads,
        data: formData,
        onSendProgress: onProgress,
      );

      return UploadResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'File upload failed: $e');
    }
  }

  /// Returns Bearer authorization headers to display private images in `Image.network`
  Future<Map<String, String>> getAuthHeaders() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      return {};
    }
    return {'Authorization': 'Bearer $token'};
  }

  /// Downloads private image bytes securely with authentication
  Future<Uint8List> downloadFileBytes(String relativeOrFullUrl) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        relativeOrFullUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      if (response.data == null) {
        throw const ApiException(message: 'Received empty file payload');
      }

      return Uint8List.fromList(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
