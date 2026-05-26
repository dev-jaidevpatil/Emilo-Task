import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/hive_box_constants.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../models/user_model.dart';
import '../../../routing/app_router.dart';
import '../../../routing/route_names.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(const AuthState.initial()) {
    on<LoadSellersRequested>(_onLoadSellersRequested);
    on<AdminRegisterRequested>(_onAdminRegisterRequested);
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<CreateSellerRequested>(_onCreateSellerRequested);
    on<DeactivateSellerRequested>(_onDeactivateSellerRequested);
    on<ReactivateSellerRequested>(_onReactivateSellerRequested);
    on<PickProfilePhotoRequested>(_onPickProfilePhotoRequested);
    on<SaveSellerProfileRequested>(_onSaveSellerProfileRequested);
    on<ClearInactiveSellerSessionRequested>(
      _onClearInactiveSellerSessionRequested,
    );

    add(const LoadSellersRequested());
  }

  UserModel? getUserByEmail(String email) {
    return _findUserByEmail(email.trim().toLowerCase());
  }

  bool hasUserWithEmail(String email) {
    return _findUserByEmail(email.trim().toLowerCase()) != null;
  }

  UserModel? get currentUser {
    final userId = LocalStorageService.sessionBox.get('currentUserId');
    if (userId == null) return null;

    final userMap = LocalStorageService.usersBox.get(userId);
    if (userMap == null) return null;

    return UserModel.fromMap(Map<String, dynamic>.from(userMap));
  }

  bool get hasSession {
    return LocalStorageService.sessionBox.get('currentUserId') != null;
  }

  String? get currentRole {
    return LocalStorageService.sessionBox.get('role');
  }

  bool hasInactiveSellerSession() {
    final user = currentUser;
    return user != null && user.role == 'seller' && !user.isActive;
  }

  void clearInactiveSellerSession({
    bool navigateToLogin = false,
    bool showMessage = true,
  }) {
    add(
      ClearInactiveSellerSessionRequested(
        navigateToLogin: navigateToLogin,
        showMessage: showMessage,
      ),
    );
  }

  String getSessionRedirectPath() {
    final user = currentUser;
    if (user == null) {
      return '/login';
    }

    if (user.role == 'admin') {
      return '/admin-dashboard';
    }

    if (user.role == 'seller' && user.firstLogin) {
      return '/seller-profile-setup';
    }

    if (user.role == 'seller') {
      return '/seller-dashboard';
    }

    return '/login';
  }

  Future<void> _onLoadSellersRequested(
    LoadSellersRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(sellers: _loadSellers()));
  }

  Future<void> _onAdminRegisterRequested(
    AdminRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    final trimmedEmail = event.email.trim().toLowerCase();

    if (trimmedEmail.isEmpty) {
      _showError(emit, 'Email is required');
      return;
    }

    if (event.password.isEmpty) {
      _showError(emit, 'Password is required');
      return;
    }

    if (_findUserByEmail(trimmedEmail) != null) {
      _showError(emit, 'User already exists');
      return;
    }

    emit(
      state.copyWith(status: AuthStatus.loading, clearSnackBarMessage: true),
    );

    final user = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: trimmedEmail,
      password: event.password,
      role: 'admin',
      isActive: true,
      firstLogin: false,
      shopName: '',
      address: '',
      profilePhoto: '',
    );

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      user.id,
      user.toMap(),
    );
    await _saveSession(user);

    emit(state.copyWith(status: AuthStatus.success));
    _showSuccess(emit, 'Admin registered successfully');
    AppRouter.router.goNamed(RouteNames.adminDashboard);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    final trimmedEmail = event.email.trim().toLowerCase();

    if (trimmedEmail.isEmpty) {
      _showError(emit, 'Email is required');
      return;
    }

    if (event.password.isEmpty) {
      _showError(emit, 'Password is required');
      return;
    }

    emit(
      state.copyWith(status: AuthStatus.loading, clearSnackBarMessage: true),
    );

    final user = _findUserByEmail(trimmedEmail);
    if (user == null || user.password != event.password) {
      emit(state.copyWith(status: AuthStatus.error));
      _showError(emit, 'Invalid credentials');
      return;
    }

    if (user.role == 'seller' && !user.isActive) {
      emit(state.copyWith(status: AuthStatus.error));
      _showError(emit, 'Seller account is inactive');
      return;
    }

    await _saveSession(user);

    emit(state.copyWith(status: AuthStatus.success));
    _showSuccess(emit, 'Login successful');
    _redirectUser(user);
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await LocalStorageService.clear(HiveBoxConstants.sessionBox);
    _showSuccess(emit, 'Logged out successfully');
    AppRouter.router.goNamed(RouteNames.login);
  }

  Future<void> _onCreateSellerRequested(
    CreateSellerRequested event,
    Emitter<AuthState> emit,
  ) async {
    final trimmedEmail = event.email.trim().toLowerCase();

    if (trimmedEmail.isEmpty) {
      _showError(emit, 'Email is required');
      event.completer.complete(false);
      return;
    }

    if (event.password.isEmpty) {
      _showError(emit, 'Temporary password is required');
      event.completer.complete(false);
      return;
    }

    if (_findUserByEmail(trimmedEmail) != null) {
      _showError(emit, 'User already exists');
      event.completer.complete(false);
      return;
    }

    emit(
      state.copyWith(status: AuthStatus.loading, clearSnackBarMessage: true),
    );

    final seller = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: trimmedEmail,
      password: event.password,
      role: 'seller',
      isActive: true,
      firstLogin: true,
      shopName: '',
      address: '',
      profilePhoto: '',
    );

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      seller.id,
      seller.toMap(),
    );

    emit(state.copyWith(status: AuthStatus.success, sellers: _loadSellers()));
    _showSuccess(emit, 'Seller created successfully');
    event.completer.complete(true);
  }

  Future<void> _onDeactivateSellerRequested(
    DeactivateSellerRequested event,
    Emitter<AuthState> emit,
  ) async {
    final inactiveSeller = event.seller.copyWith(isActive: false);

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      inactiveSeller.id,
      inactiveSeller.toMap(),
    );

    emit(state.copyWith(sellers: _loadSellers()));
    _showSuccess(emit, 'Seller deactivated successfully');
    event.completer?.complete();
  }

  Future<void> _onReactivateSellerRequested(
    ReactivateSellerRequested event,
    Emitter<AuthState> emit,
  ) async {
    final activeSeller = event.seller.copyWith(isActive: true);

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      activeSeller.id,
      activeSeller.toMap(),
    );

    emit(state.copyWith(sellers: _loadSellers()));
    _showSuccess(emit, 'Seller reactivated successfully');
    event.completer?.complete();
  }

  Future<void> _onPickProfilePhotoRequested(
    PickProfilePhotoRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null) return;

      emit(state.copyWith(pickedProfilePhotoPath: image.path));
    } catch (_) {
      emit(state.copyWith(pickedProfilePhotoPath: ''));
      _showError(emit, 'Profile photo picker is unavailable');
    }
  }

  Future<void> _onSaveSellerProfileRequested(
    SaveSellerProfileRequested event,
    Emitter<AuthState> emit,
  ) async {
    final user = currentUser;
    final trimmedShopName = event.shopName.trim();
    final trimmedAddress = event.address.trim();

    if (user == null || user.role != 'seller') {
      _showError(emit, 'Seller session not found');
      return;
    }

    if (trimmedShopName.isEmpty) {
      _showError(emit, 'Shop name is required');
      return;
    }

    if (trimmedAddress.isEmpty) {
      _showError(emit, 'Address is required');
      return;
    }

    emit(
      state.copyWith(status: AuthStatus.loading, clearSnackBarMessage: true),
    );

    final updatedSeller = user.copyWith(
      shopName: trimmedShopName,
      address: trimmedAddress,
      profilePhoto: state.pickedProfilePhotoPath,
      firstLogin: false,
    );

    await LocalStorageService.save(
      HiveBoxConstants.usersBox,
      updatedSeller.id,
      updatedSeller.toMap(),
    );

    emit(
      state.copyWith(status: AuthStatus.success, pickedProfilePhotoPath: ''),
    );
    _showSuccess(emit, 'Profile saved successfully');
    AppRouter.router.goNamed(RouteNames.sellerDashboard);
  }

  Future<void> _onClearInactiveSellerSessionRequested(
    ClearInactiveSellerSessionRequested event,
    Emitter<AuthState> emit,
  ) async {
    LocalStorageService.sessionBox.clear();
    if (event.showMessage) {
      _showError(emit, 'Your account has been deactivated');
    }

    if (event.navigateToLogin) {
      AppRouter.router.goNamed(RouteNames.login);
    }
  }

  Future<void> _saveSession(UserModel user) async {
    await LocalStorageService.sessionBox.putAll({
      'currentUserId': user.id,
      'role': user.role,
    });
  }

  List<UserModel> _loadSellers() {
    final sellerUsers = <UserModel>[];

    for (final value in LocalStorageService.usersBox.values) {
      final user = UserModel.fromMap(Map<String, dynamic>.from(value));
      if (user.role == 'seller') {
        sellerUsers.add(user);
      }
    }

    return sellerUsers;
  }

  UserModel? _findUserByEmail(String email) {
    for (final value in LocalStorageService.usersBox.values) {
      final user = UserModel.fromMap(Map<String, dynamic>.from(value));
      if (user.email.toLowerCase() == email) {
        return user;
      }
    }

    return null;
  }

  void _redirectUser(UserModel user) {
    if (user.role == 'admin') {
      AppRouter.router.goNamed(RouteNames.adminDashboard);
      return;
    }

    if (user.role == 'seller' && user.firstLogin) {
      AppRouter.router.goNamed(RouteNames.sellerProfileSetup);
      return;
    }

    AppRouter.router.goNamed(RouteNames.sellerDashboard);
  }

  void _showError(Emitter<AuthState> emit, String message) {
    emit(
      state.copyWith(
        status: AuthStatus.error,
        snackBarMessage: AppSnackBarMessage(
          message: message,
          type: AppSnackBarType.error,
        ),
      ),
    );
  }

  void _showSuccess(Emitter<AuthState> emit, String message) {
    emit(
      state.copyWith(
        status: AuthStatus.success,
        snackBarMessage: AppSnackBarMessage(
          message: message,
          type: AppSnackBarType.success,
        ),
      ),
    );
  }
}
