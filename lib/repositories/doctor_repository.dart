import '../core/network/api_client.dart';
import '../models/doctor.dart';
import '../models/doctor_day_off.dart';
import '../models/paged_result.dart';

class DoctorRepository {
  DoctorRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  ApiClient get apiClient => _apiClient;

  Future<PagedResult<Doctor>> getDoctors({int page = 1, int pageSize = 10}) async {
    final res = await _apiClient.get(
      '/api/doctors',
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
      },
    );

    return PagedResult<Doctor>.fromJson(
      res as Map<String, dynamic>,
      (j) => Doctor.fromJson(j as Map<String, dynamic>),
    );
  }

  Future<PagedResult<Doctor>> getDepartmentDoctors(
    int departmentId, {
    int page = 1,
    int pageSize = 10,
  }) async {
    final result = await _apiClient.get(
      '/api/departments/$departmentId/doctors',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PagedResult<Doctor>.fromJson(
      result as Map<String, dynamic>,
      (item) => Doctor.fromJson(item as Map<String, dynamic>),
    );
  }

  Future<Doctor> getDoctorById(int id) async {
    final res = await _apiClient.get('/api/doctors/$id');
    return Doctor.fromJson(res as Map<String, dynamic>);
  }

  Future<List<DoctorDayOff>> getDoctorDayOffs(
    int doctorId, {
    DateTime? from,
    DateTime? to,
  }) async {
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final queryParams = <String, dynamic>{};
    if (from != null) queryParams['from'] = fmt(from);
    if (to != null) queryParams['to'] = fmt(to);

    final res = await _apiClient.get(
      '/api/doctors/$doctorId/day-offs',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    if (res is List) {
      return res
          .whereType<Map>()
          .map((e) => DoctorDayOff.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<PagedResult<Doctor>> getRelatedDoctors(
    int id, {
    int page = 1,
    int pageSize = 5,
  }) async {
    final res = await _apiClient.get(
      '/api/doctors/$id/related',
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
      },
    );

    return PagedResult<Doctor>.fromJson(
      res as Map<String, dynamic>,
      (j) => Doctor.fromJson(j as Map<String, dynamic>),
    );
  }

  Future<PagedResult<Doctor>> searchDoctors({
    String? keyword,
    int? departmentId,
    int page = 1,
    int pageSize = 10,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
    };
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }
    if (departmentId != null) {
      queryParams['departmentId'] = departmentId;
    }

    final res = await _apiClient.get(
      '/api/doctors/search',
      queryParameters: queryParams,
    );

    return PagedResult<Doctor>.fromJson(
      res as Map<String, dynamic>,
      (j) => Doctor.fromJson(j as Map<String, dynamic>),
    );
  }

  Future<Doctor> createDoctor(
    DoctorFormInput input, {
    List<int>? imageBytes,
    String? imageFilename,
    String? avatarUrl,
  }) async {
    final files = <MultipartFileItem>[];
    if (imageBytes != null && imageBytes.isNotEmpty && imageFilename != null) {
      files.add(
        MultipartFileItem(
          field: 'Image',
          bytes: imageBytes,
          filename: imageFilename,
        ),
      );
    }

    final res = await _apiClient.sendMultipart(
      method: 'POST',
      path: '/api/doctors',
      fields: {...input.toFields(), 'AvatarUrl': ?avatarUrl},
      files: files.isNotEmpty ? files : null,
    );

    return Doctor.fromJson(res as Map<String, dynamic>);
  }

  Future<Doctor> updateDoctor(
    int id,
    DoctorFormInput input, {
    List<int>? imageBytes,
    String? imageFilename,
    String? avatarUrl,
  }) async {
    final files = <MultipartFileItem>[];
    if (imageBytes != null && imageBytes.isNotEmpty && imageFilename != null) {
      files.add(
        MultipartFileItem(
          field: 'Image',
          bytes: imageBytes,
          filename: imageFilename,
        ),
      );
    }

    final res = await _apiClient.sendMultipart(
      method: 'PUT',
      path: '/api/doctors/$id',
      fields: {...input.toFields(), 'AvatarUrl': ?avatarUrl},
      files: files.isNotEmpty ? files : null,
    );

    return Doctor.fromJson(res as Map<String, dynamic>);
  }

  Future<void> deleteDoctor(int id) async {
    await _apiClient.delete('/api/doctors/$id');
  }

  String? imageUrl(String? path) => _apiClient.imageUrl(path);
}
