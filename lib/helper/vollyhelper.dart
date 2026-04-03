import 'package:http/http.dart' as http;
import 'dart:convert';

class VolleyHelper {
  static final VolleyHelper instance = VolleyHelper._init();
  VolleyHelper._init();

  void makePostRequest({
    required String endpoint,
    required Map<String, String> headers,
    required Map<String, dynamic> body,
    required Function(Map<String, dynamic>?, String?) callback,
  }) async {
    try {
      final uri = Uri.parse(endpoint);

      // Ensure headers include Content-Type
      final Map<String, String> requestHeaders = {
        'Content-Type': 'application/json',
        ...headers, // This will override if x-api-key is also there
      };

      // Encode the body to JSON string
      final String jsonBody = jsonEncode(body);

      print("Sending POST to: $endpoint");
      print("Headers: $requestHeaders");
      print("Body: $jsonBody");

      final response = await http.post(
        uri,
        headers: requestHeaders,
        body: jsonBody, // This must be a STRING, not a Map
      );

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> result = jsonDecode(response.body);
        callback(result, null);
      } else {
        callback(null, "Error ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      print("Exception in makePostRequest: $e");
      callback(null, "Network error: $e");
    }
  }

  void makeGetRequest({
    required String endpoint,
    required Map<String, String> headers,
    required Function(Map<String, dynamic>?, String?) callback,
  }) async {
    try {
      final uri = Uri.parse(endpoint);

      final response = await http.get(uri, headers: headers);

      print("GET Response status: ${response.statusCode}");
      print("GET Response body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> result = jsonDecode(response.body);
        callback(result, null);
      } else {
        callback(null, "Server error: ${response.statusCode}");
      }
    } catch (e) {
      print("Exception in makeGetRequest: $e");
      callback(null, "Network error: $e");
    }
  }
}
