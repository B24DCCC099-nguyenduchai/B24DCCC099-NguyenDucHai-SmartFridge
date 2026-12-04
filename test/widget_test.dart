import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fridge_chef_ai/main.dart';
import 'package:fridge_chef_ai/models.dart';
import 'package:fridge_chef_ai/screens/login_screen.dart';
import 'package:fridge_chef_ai/screens/registration_screen.dart';
import 'package:fridge_chef_ai/screens/recipe_suggestions_screen.dart';
import 'package:fridge_chef_ai/screens/saved_recipes_screen.dart';
import 'package:fridge_chef_ai/widgets/dashboard_tab.dart';

void main() {
  testWidgets('login screen validates email before sign-in', (tester) async {
    await tester.pumpWidget(const SmartFridgeApp());

    expect(find.text('SmartFridge'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();

    expect(find.text('Email chưa đúng định dạng.'), findsOneWidget);
  });

  testWidgets('registration screen is reachable from login', (tester) async {
    await tester.pumpWidget(const SmartFridgeApp());
    await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
    await tester.pumpAndSettle();

    expect(find.text('Tạo tài khoản'), findsWidgets);
    expect(find.text('Tên người dùng'), findsOneWidget);
    expect(find.text('Xác nhận mật khẩu'), findsOneWidget);
  });

  testWidgets('incorrect credentials banner appears only after sign-in fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          onAuthenticated: (_) {},
          signIn: (_, _) async => null,
        ),
      ),
    );
    expect(find.text('Email hoặc mật khẩu chưa chính xác.'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'user@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mật khẩu'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Email hoặc mật khẩu chưa chính xác.'), findsOneWidget);
  });

  testWidgets('password confirmation error appears after invalid submit', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegistrationScreen()));
    expect(find.text('Mật khẩu xác nhận chưa khớp.'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên người dùng'),
      'Minh',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'minh@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mật khẩu (ít nhất 8 ký tự)'),
      'password123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Xác nhận mật khẩu'),
      'password321',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
    await tester.pumpAndSettle();

    expect(find.text('Mật khẩu xác nhận chưa khớp.'), findsOneWidget);
  });

  testWidgets('registration password fields can be shown and hidden', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegistrationScreen()));

    expect(_isObscured(tester, 'Mật khẩu (ít nhất 8 ký tự)'), isTrue);
    expect(_isObscured(tester, 'Xác nhận mật khẩu'), isTrue);

    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pump();
    await tester.tap(find.byTooltip('Hiện mật khẩu xác nhận'));
    await tester.pump();

    expect(_isObscured(tester, 'Mật khẩu (ít nhất 8 ký tự)'), isFalse);
    expect(_isObscured(tester, 'Xác nhận mật khẩu'), isFalse);
  });

  testWidgets('dashboard displays the signed-in user and saved ingredients', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardTab(
            username: 'Minh',
            ingredients: const [
              Ingredient(id: 1, name: 'Cà chua', quantity: 3, unit: 'quả'),
              Ingredient(id: 2, name: 'Trứng', quantity: 6, unit: 'quả'),
            ],
            onScan: () {},
            onOpenIngredients: () {},
            onOpenRecipes: () {},
          ),
        ),
      ),
    );

    expect(find.text('Xin chào, Minh 👋'), findsOneWidget);
    expect(find.text('Cà chua · 3 quả'), findsOneWidget);
    expect(find.text('Trứng · 6 quả'), findsOneWidget);
    expect(find.text('8'), findsNothing);
  });

  testWidgets('saved recipe opens its ingredients and instructions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SavedRecipesScreen(
          userId: 7,
          refreshToken: 0,
          loadRecipes: (_) async => [_savedRecipe],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trứng xào cà chua'));
    await tester.pumpAndSettle();

    expect(find.text('2 quả trứng'), findsOneWidget);
    expect(find.text('Đánh trứng rồi chiên cùng cà chua.'), findsOneWidget);
  });

  testWidgets('duplicate recipe save closes details and shows a notice', (
    tester,
  ) async {
    var refreshCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeSuggestions(
            userId: 7,
            ingredients: const [
              Ingredient(id: 1, name: 'Trứng', quantity: 2, unit: 'quả'),
            ],
            onRecipeSaved: () => refreshCount++,
            suggestRecipes: (_) async => [_savedRecipe.toRecipe()],
            saveRecipe: (_, _) async => false,
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Gợi ý món ăn'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, _savedRecipe.name));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Lưu công thức'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Lưu công thức'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Lưu công thức'), findsNothing);
    expect(find.text('Công thức này đã được lưu trước đó.'), findsOneWidget);
    expect(refreshCount, 0);
  });

  testWidgets('saved recipe deletion is scoped to the current user', (
    tester,
  ) async {
    var recipes = [_savedRecipe];
    var deletedRecipeId = -1;
    var deletedForUserId = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: SavedRecipesScreen(
          userId: 7,
          refreshToken: 0,
          loadRecipes: (_) async => List.of(recipes),
          deleteRecipe: (recipeId, userId) async {
            deletedRecipeId = recipeId;
            deletedForUserId = userId;
            recipes = [];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Xóa công thức'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();

    expect(deletedRecipeId, 12);
    expect(deletedForUserId, 7);
    expect(find.text('Chưa có công thức nào được lưu.'), findsOneWidget);
  });
}

bool _isObscured(WidgetTester tester, String label) {
  final field = find.widgetWithText(TextFormField, label);
  return tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .obscureText;
}

const _savedRecipe = SavedRecipe(
  id: 12,
  name: 'Trứng xào cà chua',
  ingredients: ['2 quả trứng', '1 quả cà chua'],
  instructions: ['Đánh trứng rồi chiên cùng cà chua.'],
);
