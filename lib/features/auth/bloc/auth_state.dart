import 'package:equatable/equatable.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../models/user_model.dart';

enum AuthStatus { initial, loading, success, error }

class AuthState extends Equatable {
  final AuthStatus status;
  final List<UserModel> sellers;
  final String pickedProfilePhotoPath;
  final AppSnackBarMessage? snackBarMessage;

  const AuthState({
    required this.status,
    required this.sellers,
    required this.pickedProfilePhotoPath,
    this.snackBarMessage,
  });

  const AuthState.initial()
    : status = AuthStatus.initial,
      sellers = const [],
      pickedProfilePhotoPath = '',
      snackBarMessage = null;

  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    List<UserModel>? sellers,
    String? pickedProfilePhotoPath,
    AppSnackBarMessage? snackBarMessage,
    bool clearSnackBarMessage = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      sellers: sellers ?? this.sellers,
      pickedProfilePhotoPath:
          pickedProfilePhotoPath ?? this.pickedProfilePhotoPath,
      snackBarMessage: clearSnackBarMessage
          ? null
          : snackBarMessage ?? this.snackBarMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    sellers,
    pickedProfilePhotoPath,
    snackBarMessage?.id,
  ];
}
