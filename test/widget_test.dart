import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/app.dart';
import 'package:skinsense/core/di/app_dependencies.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID');
  });

  testWidgets('SkinSense app can be rendered', (tester) async {
    final deps = await AppDependencies.create();

    await tester.pumpWidget(SkinSenseApp(deps: deps));
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
