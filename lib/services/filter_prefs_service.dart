import 'package:shared_preferences/shared_preferences.dart';

class FilterPrefsService {
  static const _categoryKey = 'filter_category';
  static const _conditionKey = 'filter_condition';
  static const _searchKey = 'filter_search';

  static Future<void> saveFilters({String? category, String? condition, String? search}) async {
    final prefs = await SharedPreferences.getInstance();
    if (category != null) prefs.setString(_categoryKey, category);
    if (condition != null) prefs.setString(_conditionKey, condition);
    if (search != null) prefs.setString(_searchKey, search);
  }

  static Future<Map<String, String?>> loadFilters() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'category': prefs.getString(_categoryKey),
      'condition': prefs.getString(_conditionKey),
      'search': prefs.getString(_searchKey),
    };
  }

  static Future<void> clearFilters() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_categoryKey);
    await prefs.remove(_conditionKey);
    await prefs.remove(_searchKey);
  }
}