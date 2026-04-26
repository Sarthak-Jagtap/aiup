import 'dart:convert';
import 'package:http/http.dart' as http;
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
      final response = await http.get(Uri.parse('$baseUrl/cases/list'));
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

  Future<String?> createCase(String name, double value, String location) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/cases'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': name,
          'property_value': value,
          'location': location,
        }),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        await fetchCases();
        return data['case_id'];
      }
    } catch (e) {
      debugPrint("Error creating case: $e");
    } finally {
      _setLoading(false);
    }
    return null;
  }

  Future<bool> analyzeCase(String caseId) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze?case_id=$caseId'),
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

  Future<bool> submitDecision(String caseId, String action, String notes) async {
    _setLoading(true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/decision'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'case_id': caseId,
          'action': action,
          'notes': notes,
        }),
      );
      if (response.statusCode == 200) {
        await fetchCases();
        return true;
      }
    } catch (e) {
      debugPrint("Error submitting decision: $e");
    } finally {
      _setLoading(false);
    }
    return false;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
