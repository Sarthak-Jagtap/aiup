import 'package:universal_html/html.dart' as html;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../utils/api_config.dart';
import '../models/case_model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class ApiService extends ChangeNotifier {
  final String baseUrl = ApiConfig.baseUrl;

  List<CaseModel> _cases = [];
  List<CaseModel> get cases => _cases;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> fetchCases() async {
    _setLoading(true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/cases'));
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        _cases = data.map((json) => CaseModel.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error fetching cases: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<CaseModel?> getCase(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/cases/$caseId'));
      if (response.statusCode == 200) {
        return CaseModel.fromJson(json.decode(response.body));
      }
    } catch (e) {
      debugPrint("Error fetching case: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<String?> createCase(Map<String, dynamic> profileData) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'property_value': null,
          'location': null,
          'profile_details': profileData,
        }),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        await fetchCases();
        return data['id'];
      }
    } catch (e) {
      debugPrint("Error creating case: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<Map<String, dynamic>?> extractDocumentData(PlatformFile file) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/extract-document-data'),
      );

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = json.decode(responseData);
        if (jsonResponse['status'] == 'success' ||
            jsonResponse['status'] == 'mock') {
          return jsonResponse['data'];
        }
      }
    } catch (e) {
      debugPrint("Error extracting data: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<Map<String, dynamic>?> extractPropertyData(PlatformFile file) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/extract-property-data'),
      );

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = json.decode(responseData);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse['data'];
        }
      }
    } catch (e) {
      debugPrint("Error extracting property data: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<bool> submitPropertyDetails(
    String caseId,
    Map<String, dynamic> data,
  ) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/property'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error submitting property details: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<Map<String, dynamic>?> extractHistoryData(PlatformFile file) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/extract-history-data'),
      );

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = json.decode(responseData);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse['data'];
        }
      }
    } catch (e) {
      debugPrint("Error extracting history data: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<bool> submitHistoryDetails(
    String caseId,
    Map<String, dynamic> data,
  ) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/history'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error submitting history details: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<Map<String, dynamic>?> extractInspectionData(PlatformFile file) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/extract-inspection-data'),
      );

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = json.decode(responseData);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse['data'];
        }
      }
    } catch (e) {
      debugPrint("Error extracting inspection data: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<Map<String, dynamic>?> extractInspectionReport(
    PlatformFile file,
  ) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/cases/extract-inspection-report'),
      );

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = json.decode(responseData);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse['data'];
        }
      }
    } catch (e) {
      debugPrint("Error extracting inspection report: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<bool> submitInspectionDetails(
    String caseId,
    Map<String, dynamic> data,
  ) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/inspection'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error submitting inspection details: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> uploadInspectionMedia(String caseId, PlatformFile file) async {
    _setLoading(true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload-inspection-media'),
      );
      request.fields['case_id'] = caseId;

      if (kIsWeb) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('file', file.path!),
        );
      }

      var response = await request.send();
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error uploading inspection media: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> analyzeCase(String caseId, {bool isFinal = false}) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/analyze?is_final=$isFinal'),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error analyzing case: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> overrideCase(
    String caseId,
    double premium,
    String reason,
    String notes,
  ) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/override'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'human_adjusted_premium': premium,
          'override_reason': reason,
          'notes': notes,
        }),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error submitting override: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> deleteCase(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.delete(Uri.parse('$baseUrl/cases/$caseId'));
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error deleting case: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> fetchFullReport(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/cases/$caseId/full-report'),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error fetching full report: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<bool> saveFinalAnalysis(
    String caseId,
    Map<String, dynamic> data,
  ) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/final-analysis'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error saving final analysis: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<bool> closeCase(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/close'),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error closing case: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  Future<void> generateReport(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases/$caseId/generate-report'),
      );
      if (response.statusCode == 200) {
        if (kIsWeb) {
          final blob = html.Blob([response.bodyBytes], 'application/pdf');
          final url = html.Url.createObjectUrlFromBlob(blob);
          html.AnchorElement(href: url)
            ..setAttribute("download", "report_${caseId}.pdf")
            ..click();
          html.Url.revokeObjectUrl(url);
        }
      }
    } catch (e) {
      debugPrint("Error generating report: $e");
    } finally {
      _setLoading(false);
    }
  }
}
