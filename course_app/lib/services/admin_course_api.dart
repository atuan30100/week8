import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/auth_provider.dart';
import 'api_service.dart';

typedef AdminRecord = Map<String, dynamic>;

class AdminCourseData {
  AdminCourseData(AdminRecord json)
      : courses = List<AdminRecord>.from(json['data'] as List),
        categories = List<AdminRecord>.from(json['categories'] as List),
        isAdmin = json['role'] == 'super_admin';

  final List<AdminRecord> courses;
  final List<AdminRecord> categories;
  final bool isAdmin;
}

final adminCourseApiProvider =
    Provider<AdminCourseApi>((ref) => AdminCourseApi());

final adminCoursesProvider =
    FutureProvider.autoDispose<AdminCourseData?>((ref) {
  final uid = ref.watch(authProvider.select((user) => user?.uid));
  return uid == null
      ? Future.value(null)
      : ref.watch(adminCourseApiProvider).courses();
});

class AdminCourseException implements Exception {
  const AdminCourseException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AdminCourseApi {
  final _api = ApiService();
  final _http = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(minutes: 5),
    receiveTimeout: const Duration(minutes: 5),
    followRedirects: false,
  ));

  Future<AdminCourseData> courses() async =>
      AdminCourseData(await _request('GET', '/courses'));

  Future<AdminRecord> directory(String path,
      {int page = 1, String search = ''}) {
    final query = Uri(queryParameters: {
      'page': '$page',
      if (search.isNotEmpty) 'search': search,
    }).query;
    return _request('GET', '/$path?$query');
  }

  Future<void> saveTeacher(AdminRecord fields, {int? id}) async {
    await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? '/teachers' : '/teachers/$id',
      data: fields,
    );
  }

  Future<List<AdminRecord>> lessons(int courseId) async {
    final data = await _request('GET', '/courses/$courseId/lessons');
    return List<AdminRecord>.from(data['data'] as List);
  }

  Future<void> updateStatus(int courseId, String status) async {
    await _request('PATCH', '/courses/$courseId/status',
        data: {'status': status});
  }

  Future<void> saveCourse(AdminRecord fields,
      {int? id, XFile? thumbnail, XFile? video}) async {
    await _upload(id == null ? '/courses' : '/courses/$id', fields,
        editing: id != null, thumbnail: thumbnail, video: video);
  }

  Future<void> saveLesson(int courseId, AdminRecord fields,
      {int? id, XFile? thumbnail, XFile? video}) async {
    await _upload(
        id == null ? '/courses/$courseId/lessons' : '/lessons/$id', fields,
        editing: id != null, thumbnail: thumbnail, video: video);
  }

  String mediaUrl(String value) =>
      Uri.parse(_api.baseUrl).resolve(value).toString();

  Future<void> _upload(String path, AdminRecord fields,
      {required bool editing, XFile? thumbnail, XFile? video}) async {
    final form = FormData.fromMap({
      ...fields,
      if (editing) '_method': 'PUT',
      if (thumbnail != null) 'thumbnail_file': await _file(thumbnail, 5),
      if (video != null) 'video_file': await _file(video, 100),
    });
    await _request('POST', path, data: form);
  }

  Future<MultipartFile> _file(XFile file, int maxMb) async {
    final size = await file.length();
    if (size > maxMb * 1024 * 1024) {
      throw AdminCourseException('${file.name} exceeds $maxMb MB.');
    }
    return MultipartFile.fromStream(file.openRead, size, filename: file.name);
  }

  Future<AdminRecord> _request(String method, String path,
      {Object? data}) async {
    final uri = _api.authenticatedUri('/manage$path');
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const AdminCourseException('Sign in to manage courses.');
    }
    try {
      final response = await _http.requestUri<AdminRecord>(uri,
          data: data,
          options: Options(method: method, headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          }));
      return response.data ?? {};
    } on DioException catch (error) {
      final payload = error.response?.data;
      final status = error.response?.statusCode;
      final message = switch (status) {
        401 => 'Sign in again to manage courses.',
        403 ||
        422 when payload is Map && payload['message'] is String =>
          payload['message'] as String,
        413 => 'The upload is larger than the server allows.',
        _ when status == null => 'Could not connect to the course server.',
        _ => 'Could not complete the request. Please try again.',
      };
      throw AdminCourseException(message);
    }
  }
}
