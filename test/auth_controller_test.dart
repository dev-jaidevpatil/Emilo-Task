import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:task/core/constants/hive_box_constants.dart';
import 'package:task/core/services/local_storage_service.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/models/user_model.dart';

void main() {
  late Directory hiveDirectory;
  late AuthBloc authBloc;

  setUp(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('task_hive_test_');
    Hive.init(hiveDirectory.path);
    await LocalStorageService.init();
    authBloc = AuthBloc();
  });

  tearDown(() async {
    await authBloc.close();
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  test('admin register creates persistent admin session', () async {
    authBloc.add(
      const AdminRegisterRequested(email: 'admin@test.com', password: '123456'),
    );
    await pumpEventQueue();

    expect(LocalStorageService.sessionBox.get('currentUserId'), isNotNull);
    expect(LocalStorageService.sessionBox.get('role'), 'admin');
    expect(authBloc.getSessionRedirectPath(), '/admin-dashboard');

    await Hive.close();
    Hive.init(hiveDirectory.path);
    await LocalStorageService.init();

    expect(LocalStorageService.sessionBox.get('currentUserId'), isNotNull);
    expect(LocalStorageService.sessionBox.get('role'), 'admin');
    expect(authBloc.getSessionRedirectPath(), '/admin-dashboard');
  });

  test('admin can reactivate inactive seller account', () async {
    final seller = UserModel(
      id: 'seller-1',
      email: 'seller@test.com',
      password: '123456',
      role: 'seller',
      isActive: false,
      firstLogin: false,
      shopName: 'Seller Shop',
      address: 'Address',
      profilePhoto: '',
    );

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      seller.id,
      seller.toMap(),
    );

    authBloc.add(const LoadSellersRequested());
    await pumpEventQueue();

    final completer = Completer<void>();
    authBloc.add(
      ReactivateSellerRequested(seller: seller, completer: completer),
    );
    await completer.future;

    final storedSeller = UserModel.fromMap(
      Map<String, dynamic>.from(LocalStorageService.usersBox.get(seller.id)),
    );

    expect(storedSeller.isActive, true);
    expect(authBloc.state.sellers.single.isActive, true);
  });
}
