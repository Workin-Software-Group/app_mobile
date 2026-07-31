import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workin/features/home/services/platform_settings_service.dart';

void main() {
  const firstCategoryKey = 'platform_home_first_category';
  const visibleCategoriesKey = 'platform_home_visible_categories';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('load normaliza categoria e limita quantidade visivel', () async {
    SharedPreferences.setMockInitialValues({
      firstCategoryKey: '  Limpeza  ',
      visibleCategoriesKey: 99,
    });

    final settings = await PlatformSettingsService().load();

    expect(settings.firstCategory, 'Limpeza');
    expect(
      settings.visibleCategories,
      PlatformSettingsService.maxVisibleCategories,
    );
  });

  test('save remove categoria vazia e limita quantidade visivel', () async {
    SharedPreferences.setMockInitialValues({firstCategoryKey: 'Eletricista'});
    final service = PlatformSettingsService();

    await service.save(
      const PlatformSettings(firstCategory: '  ', visibleCategories: -1),
    );

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey(firstCategoryKey), isFalse);
    expect(
      preferences.getInt(visibleCategoriesKey),
      PlatformSettingsService.minVisibleCategories,
    );
  });
}
