import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  static const String baseUrl = "http://localhost:8080/api/tasks";

  static const _headers = {
    "Content-Type": "application/json",
  };

  static const _timeout = Duration(seconds: 10);

  // ================= GET TASKS =================

  static Future<Map<String, dynamic>> getTasks({
    required int page,
    required String sortBy,
    String? search,
    String? status,
  }) async {
    final queryParams = {
      "page": page.toString(),
      "size": "10",
      "sortBy": sortBy,
      if (search != null && search.isNotEmpty) "search": search,
      if (status != null && status.isNotEmpty) "status": status,
    };

    final uri = Uri.http(
      "backend:8080",
      "/api/tasks",
      queryParams,
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception("Failed to load tasks");
    }

    return jsonDecode(response.body);
  }

  // ================= CREATE =================

  static Future<Map<String, dynamic>> createTask(
      Map<String, dynamic> task) async {
    final response = await http
        .post(
          Uri.parse(baseUrl),
          headers: _headers,
          body: jsonEncode(task),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  // ================= UPDATE =================

  static Future<Map<String, dynamic>> updateTask(
      String id, Map<String, dynamic> task) async {
    final response = await http
        .put(
          Uri.parse("$baseUrl/$id"),
          headers: _headers,
          body: jsonEncode(task),
        )
        .timeout(_timeout);

    return _handleResponse(response);
  }

  // ================= DELETE =================

  static Future<void> deleteTask(String id) async {
    final response = await http
        .delete(Uri.parse("$baseUrl/$id"))
        .timeout(_timeout);

    if (response.statusCode != 204) {
      throw _extractError(response);
    }
  }

  // ================= COMMON HANDLER =================

  static Map<String, dynamic> _handleResponse(http.Response response) {
    final status = response.statusCode;

    if (status >= 200 && status < 300) {
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body);
    } else {
      throw _extractError(response);
    }
  }

  static Exception _extractError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      return Exception(decoded.toString());
    } catch (_) {
      return Exception(
          "HTTP ${response.statusCode}: ${response.reasonPhrase}");
    }
  }
}