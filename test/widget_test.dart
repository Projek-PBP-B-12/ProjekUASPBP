import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projekuaspbp/main.dart';
import 'package:projekuaspbp/screens/beranda.dart';
import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/widgets/left_drawer.dart';

void main() {
  testWidgets('Beranda menyediakan rute Papan Berbagi di drawer', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(Beranda), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final drawer = scaffold.drawer! as LeftDrawer;
    final menu = drawer.drawerItems.singleWhere(
      (item) => item.title == 'Papan Berbagi',
    );
    expect(menu.page, isA<PapanBerbagi>());
  });
}
