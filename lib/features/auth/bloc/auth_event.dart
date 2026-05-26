import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../models/user_model.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class LoadSellersRequested extends AuthEvent {
  const LoadSellersRequested();
}

class AdminRegisterRequested extends AuthEvent {
  final String email;
  final String password;

  const AdminRegisterRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class CreateSellerRequested extends AuthEvent {
  final String email;
  final String password;
  final Completer<bool> completer;

  const CreateSellerRequested({
    required this.email,
    required this.password,
    required this.completer,
  });

  @override
  List<Object?> get props => [email, password];
}

class DeactivateSellerRequested extends AuthEvent {
  final UserModel seller;
  final Completer<void>? completer;

  const DeactivateSellerRequested({required this.seller, this.completer});

  @override
  List<Object?> get props => [seller.id, seller.isActive];
}

class ReactivateSellerRequested extends AuthEvent {
  final UserModel seller;
  final Completer<void>? completer;

  const ReactivateSellerRequested({required this.seller, this.completer});

  @override
  List<Object?> get props => [seller.id, seller.isActive];
}

class PickProfilePhotoRequested extends AuthEvent {
  const PickProfilePhotoRequested();
}

class SaveSellerProfileRequested extends AuthEvent {
  final String shopName;
  final String address;

  const SaveSellerProfileRequested({
    required this.shopName,
    required this.address,
  });

  @override
  List<Object?> get props => [shopName, address];
}

class ClearInactiveSellerSessionRequested extends AuthEvent {
  final bool navigateToLogin;
  final bool showMessage;

  const ClearInactiveSellerSessionRequested({
    this.navigateToLogin = false,
    this.showMessage = true,
  });

  @override
  List<Object?> get props => [navigateToLogin, showMessage];
}
