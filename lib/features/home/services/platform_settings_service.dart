import 'package:shared_preferences/shared_preferences.dart';

class PlatformSettings {
  final String? firstCategory;
  final int visibleCategories;

  const PlatformSettings({this.firstCategory, this.visibleCategories = 4});

  PlatformSettings copyWith({
    String? firstCategory,
    int? visibleCategories,
    bool clearFirstCategory = false,
  }) {
    return PlatformSettings(
      firstCategory: clearFirstCategory
          ? null
          : firstCategory ?? this.firstCategory,
      visibleCategories: visibleCategories ?? this.visibleCategories,
    );
  }
}

class PlatformSettingsService {
  static const _firstCategoryKey = 'platform_home_first_category';
  static const _visibleCategoriesKey = 'platform_home_visible_categories';
  static const minVisibleCategories = 1;
  static const maxVisibleCategories = 4;

  static const defaultCategories = [
    'Eletricista',
    'Encanador',
    'Reformas',
    'Limpeza',
    'Pintura',
    'Marcenaria',
    'Montagem',
    'Jardinagem',
    'Ar-condicionado',
    'Chaveiro',
    'Informatica',
    'Dedetizacao',
  ];

  Future<PlatformSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final visible = prefs.getInt(_visibleCategoriesKey) ?? 4;
    final firstCategory = prefs.getString(_firstCategoryKey);

    return PlatformSettings(
      firstCategory: firstCategory?.trim().isEmpty == true
          ? null
          : firstCategory,
      visibleCategories: visible.clamp(
        minVisibleCategories,
        maxVisibleCategories,
      ),
    );
  }

  Future<void> save(PlatformSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final firstCategory = settings.firstCategory?.trim();
    if (firstCategory == null || firstCategory.isEmpty) {
      await prefs.remove(_firstCategoryKey);
    } else {
      await prefs.setString(_firstCategoryKey, firstCategory);
    }
    await prefs.setInt(
      _visibleCategoriesKey,
      settings.visibleCategories.clamp(
        minVisibleCategories,
        maxVisibleCategories,
      ),
    );
  }
}
