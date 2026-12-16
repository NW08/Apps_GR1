import 'package:flutter_test/flutter_test.dart';
import 'package:logistica/main.dart';
import 'package:logistica/models/app_role.dart';
import 'package:logistica/ui/screens/driver_screen.dart';
import 'package:logistica/ui/screens/role_selection_screen.dart';
import 'package:logistica/ui/screens/supervisor_screen.dart';
import 'package:logistica/viewmodels/role_viewmodel.dart';
import 'package:provider/provider.dart';

void main() {
  group('RoleSelectionScreen', () {
    testWidgets('shows both role entry buttons on startup', (tester) async {
      await tester.pumpWidget(const LogisticaApp());

      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(find.text('Entrar como conductor'), findsOneWidget);
      expect(find.text('Entrar como supervisor'), findsOneWidget);
    });

    testWidgets(
      'navigates to DriverScreen and updates RoleViewModel on driver tap',
      (tester) async {
        await tester.pumpWidget(const LogisticaApp());

        await tester.tap(find.text('Entrar como conductor'));
        await tester.pumpAndSettle();

        expect(find.byType(DriverScreen), findsOneWidget);
        expect(find.text('Conductor'), findsOneWidget);

        final element = tester.element(find.byType(DriverScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);
        expect(viewModel.selectedRole, AppRole.driver);

        await tester.tap(find.text('Cambiar rol'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
      },
    );

    testWidgets(
      'navigates to SupervisorScreen and updates RoleViewModel on supervisor tap',
      (tester) async {
        await tester.pumpWidget(const LogisticaApp());

        await tester.tap(find.text('Entrar como supervisor'));
        await tester.pumpAndSettle();

        expect(find.byType(SupervisorScreen), findsOneWidget);
        expect(find.text('Supervisor'), findsOneWidget);

        final element = tester.element(find.byType(SupervisorScreen));
        final viewModel = Provider.of<RoleViewModel>(element, listen: false);
        expect(viewModel.selectedRole, AppRole.supervisor);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
        expect(viewModel.selectedRole, isNull);
      },
    );
  });
}
