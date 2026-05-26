import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:task/core/constants/hive_box_constants.dart';
import 'package:task/core/services/local_storage_service.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/seller/bloc/product_bloc.dart';
import 'package:task/features/seller/bloc/product_event.dart';
import 'package:task/models/product_model.dart';
import 'package:task/models/user_model.dart';

void main() {
  late Directory hiveDirectory;
  late AuthBloc authBloc;
  late ProductBloc productBloc;

  setUp(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('task_hive_test_');
    Hive.init(hiveDirectory.path);
    await LocalStorageService.init();
    authBloc = AuthBloc();
    productBloc = ProductBloc(authBloc);
  });

  tearDown(() async {
    await productBloc.close();
    await authBloc.close();
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  test('active products only include products from active sellers', () async {
    final activeSeller = UserModel(
      id: 'seller-1',
      email: 'active@seller.com',
      password: '123456',
      role: 'seller',
      isActive: true,
      firstLogin: false,
      shopName: 'Active Shop',
      address: 'Address',
      profilePhoto: '',
    );
    final inactiveSeller = activeSeller.copyWith(
      id: 'seller-2',
      email: 'inactive@seller.com',
      isActive: false,
      shopName: 'Inactive Shop',
    );
    final now = DateTime.now();
    final activeProduct = ProductModel(
      id: 'product-1',
      sellerId: activeSeller.id,
      title: 'Visible Product',
      price: 10,
      stock: 5,
      createdAt: now,
      updatedAt: now,
    );
    final inactiveProduct = activeProduct.copyWith(
      id: 'product-2',
      sellerId: inactiveSeller.id,
      title: 'Hidden Product',
    );

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      activeSeller.id,
      activeSeller.toMap(),
    );
    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      inactiveSeller.id,
      inactiveSeller.toMap(),
    );
    await LocalStorageService.save(
      HiveBoxConstants.productsBox,
      activeProduct.id,
      activeProduct.toMap(),
    );
    await LocalStorageService.save(
      HiveBoxConstants.productsBox,
      inactiveProduct.id,
      inactiveProduct.toMap(),
    );

    productBloc.add(const LoadActiveProductsRequested());
    await pumpEventQueue();

    expect(productBloc.state.activeProducts.length, 1);
    expect(
      productBloc.state.activeProducts.first.product.title,
      'Visible Product',
    );
    expect(
      productBloc.state.activeProducts.first.seller.email,
      'active@seller.com',
    );

    await Hive.close();
    Hive.init(hiveDirectory.path);
    await LocalStorageService.init();

    productBloc.add(const LoadActiveProductsRequested());
    await pumpEventQueue();

    expect(productBloc.state.activeProducts.length, 1);
    expect(
      productBloc.state.activeProducts.first.product.title,
      'Visible Product',
    );
  });

  test(
    'seller CRUD saves ownership timestamps and reloads after restart',
    () async {
      final seller = UserModel(
        id: 'seller-1',
        email: 'seller@test.com',
        password: '123456',
        role: 'seller',
        isActive: true,
        firstLogin: false,
        shopName: 'Seller Shop',
        address: 'Address',
        profilePhoto: '',
      );
      final otherSeller = seller.copyWith(
        id: 'seller-2',
        email: 'other@test.com',
        shopName: 'Other Shop',
      );
      final otherProduct = ProductModel(
        id: 'other-product',
        sellerId: otherSeller.id,
        title: 'Other Product',
        price: 99,
        stock: 1,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await LocalStorageService.save(
        HiveBoxConstants.usersBox,
        seller.id,
        seller.toMap(),
      );
      await LocalStorageService.save(
        HiveBoxConstants.usersBox,
        otherSeller.id,
        otherSeller.toMap(),
      );
      await LocalStorageService.sessionBox.putAll({
        'currentUserId': seller.id,
        'role': seller.role,
      });
      await LocalStorageService.save(
        HiveBoxConstants.productsBox,
        otherProduct.id,
        otherProduct.toMap(),
      );

      final createCompleter = Completer<bool>();
      productBloc.add(
        AddProductRequested(
          title: 'Seller Product',
          price: '12.5',
          stock: '3',
          completer: createCompleter,
        ),
      );
      final isCreated = await createCompleter.future;

      expect(isCreated, true);
      expect(productBloc.state.products.length, 1);
      expect(productBloc.state.products.first.sellerId, seller.id);
      expect(productBloc.state.products.first.createdAt, isA<DateTime>());
      expect(productBloc.state.products.first.updatedAt, isA<DateTime>());

      final createdProduct = productBloc.state.products.first;
      final oldUpdatedAt = createdProduct.updatedAt;

      await Future<void>.delayed(const Duration(milliseconds: 2));

      final updateCompleter = Completer<bool>();
      productBloc.add(
        UpdateProductRequested(
          product: createdProduct,
          title: 'Updated Product',
          price: '15',
          stock: '6',
          completer: updateCompleter,
        ),
      );
      final isUpdated = await updateCompleter.future;

      expect(isUpdated, true);
      expect(productBloc.state.products.length, 1);
      expect(productBloc.state.products.first.title, 'Updated Product');
      expect(
        productBloc.state.products.first.updatedAt.isAfter(oldUpdatedAt),
        true,
      );

      await Hive.close();
      Hive.init(hiveDirectory.path);
      await LocalStorageService.init();

      productBloc.add(const LoadSellerProductsRequested());
      await pumpEventQueue();

      expect(productBloc.state.products.length, 1);
      expect(productBloc.state.products.first.title, 'Updated Product');
      expect(productBloc.state.products.first.sellerId, seller.id);
    },
  );
}
