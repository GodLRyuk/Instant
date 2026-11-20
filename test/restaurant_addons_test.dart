import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:instant_delivery/models/restaurant_models.dart';
import 'package:instant_delivery/restaurant/restaurant_cart.dart';
import 'package:instant_delivery/restaurant/restaurant_menu_screen.dart';
import 'package:instant_delivery/services/restaurant_api.dart';

void main() {
  for (final hasOptions in [true, false]) {
    testWidgets('Add handles menu add-on groups with options: $hasOptions', (
      tester,
    ) async {
      const restaurant = Restaurant(id: 4, name: 'Pizza Shop');
      final item = MenuItem.fromJson({
        'id': 200,
        'restaurant': 4,
        'name': 'Veg Pizza (8 inch)',
        'category': 'Pizza Zone',
        'price': '170.00',
        'addon_groups': [
          {
            'id': 1,
            'name': 'Extra Cheese',
            'min_selections': 0,
            'max_selections': 1,
            'is_active': true,
            'options': [
              if (hasOptions)
                {'id': 105, 'name': 'Mozzarella', 'price': '30.00'},
            ],
          },
        ],
      });
      final cart = RestaurantCart();
      addTearDown(cart.dispose);
      List<int>? optionsWhenCartOpened;
      await tester.pumpWidget(
        MaterialApp(
          home: RestaurantMenuScreen(
            restaurant: restaurant,
            items: [item],
            cart: cart,
            onViewCart: () {
              optionsWhenCartOpened = cart.lines.single.addonOptionIds;
            },
          ),
        ),
      );
      final add = find.text('ADD');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();

      if (!hasOptions) {
        expect(find.byType(BottomSheet), findsNothing);
        expect(cart.lines.single.addonOptionIds, isEmpty);
        expect(optionsWhenCartOpened, isNull);
        return;
      }

      expect(find.text('Extra Cheese'), findsOneWidget);
      expect(cart.isEmpty, isTrue);
      await tester.tap(find.text('Mozzarella'));
      await tester.pumpAndSettle();
      expect(find.text('₹200'), findsOneWidget);
      expect(
        tester.getCenter(find.text('+₹30')).dx,
        greaterThan(tester.getCenter(find.text('Mozzarella')).dx),
      );
      await tester.tap(find.text('Add to cart'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(optionsWhenCartOpened, [105]);
    });
  }

  test(
    'quote and order preserve plain and customized lines and saved prices',
    () async {
      const restaurant = Restaurant(id: 1, name: 'Burger Shop');
      final item = MenuItem.fromJson({
        'id': 42,
        'restaurant': 1,
        'name': 'Burger',
        'price': '180.00',
        'addon_groups': [
          {
            'name': 'Extras',
            'options': [
              {'id': 105, 'name': 'Cheese', 'price': '25.00'},
            ],
          },
        ],
      });
      final cheese = item.addonGroups.single.options.single;
      final cart = RestaurantCart();
      addTearDown(cart.dispose);
      cart.add(restaurant, item, addons: [cheese]);
      cart.increment(cart.lines.single);
      cart.add(restaurant, item);

      final requests = <String, Map<String, dynamic>>{};
      final api = RestaurantApi(
        baseUrl: 'https://example.test/api',
        tokenProvider: () async => 'test-token',
        client: MockClient((request) async {
          requests[request.url.path] =
              jsonDecode(request.body) as Map<String, dynamic>;
          if (request.url.path.endsWith('/quote/')) {
            return http.Response(
              jsonEncode({
                'item_total': '600.00',
                'discount': '0.00',
                'delivery_fee': '0.00',
                'packaging_charge': '0.00',
                'gst': '0.00',
                'total_amount': '600.00',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'id': 1,
              'order_number': 'R1',
              'status': 'placed',
              'status_label': 'Placed',
              'payment_method': 'online',
              'payment_status': 'PAID',
              'total_amount': '600.00',
              'restaurant': {'name': restaurant.name},
              'items': [
                {
                  'name': 'Burger',
                  'quantity': 2,
                  'addons': [
                    {
                      'group_name': 'Extras',
                      'name': 'Cheese',
                      'unit_price': '30.00',
                    },
                  ],
                },
                {'name': 'Burger', 'quantity': 1},
              ],
            }),
            201,
          );
        }),
      );
      final lines = cart.lines;
      final quote = await api.quote(
        restaurantId: 1,
        lines: lines,
        addressId: 3,
      );
      final order = await api.placeOrder(
        restaurantId: 1,
        lines: lines,
        addressId: 3,
        paymentMethod: 'online',
      );

      final quoteItems = requests['/api/restaurants/orders/quote/']!['items'];
      expect(quoteItems, [
        {
          'menu_item_id': 42,
          'quantity': 2,
          'addon_option_ids': [105],
        },
        {'menu_item_id': 42, 'quantity': 1},
      ]);
      expect(requests['/api/restaurants/orders/']!['items'], quoteItems);
      expect(quote.total, 600);
      expect(order.items.first.addons.single.unitPrice, 30);
      expect(order.items.last.addons, isEmpty);
    },
  );

  test('option selection order does not change the cart line identity', () {
    const restaurant = Restaurant(id: 1, name: 'Burger Shop');
    const item = MenuItem(id: 42, restaurantId: 1, name: 'Burger', price: 180);
    const cheese = MenuAddonOption(id: 105, name: 'Cheese', price: 30);
    const sauce = MenuAddonOption(id: 106, name: 'Sauce', price: 10);
    final cart = RestaurantCart();
    addTearDown(cart.dispose);
    cart.add(restaurant, item, addons: [cheese, sauce]);
    cart.add(restaurant, item, addons: [sauce, cheese]);
    cart.add(restaurant, item, addons: [cheese]);

    expect(cart.lines.map((line) => line.qty), [2, 1]);
    cart.decrement(cart.lines.last);
    expect(cart.lines.single.addonOptionIds, [105, 106]);
    expect(cart.lines.single.qty, 2);
  });
}
