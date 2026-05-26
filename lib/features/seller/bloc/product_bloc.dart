import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/core/constants/hive_box_constants.dart';
import 'package:task/core/services/local_storage_service.dart';
import 'package:task/core/widgets/app_snackbar.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/models/product_model.dart';
import 'package:task/models/user_model.dart';
import 'product_event.dart';
import 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final AuthBloc _authBloc;

  ProductBloc(this._authBloc) : super(const ProductState.initial()) {
    on<LoadSellerProductsRequested>(_onLoadSellerProductsRequested);
    on<LoadActiveProductsRequested>(_onLoadActiveProductsRequested);
    on<AddProductRequested>(_onAddProductRequested);
    on<UpdateProductRequested>(_onUpdateProductRequested);
    on<DeleteProductRequested>(_onDeleteProductRequested);

    add(const LoadSellerProductsRequested());
    add(const LoadActiveProductsRequested());
  }

  Future<void> _onLoadSellerProductsRequested(
    LoadSellerProductsRequested event,
    Emitter<ProductState> emit,
  ) async {
    if (_authBloc.hasInactiveSellerSession()) {
      _authBloc.clearInactiveSellerSession(navigateToLogin: true);
      emit(state.copyWith(products: const []));
      return;
    }

    final sellerId = _authBloc.currentUser?.id;
    if (sellerId == null) {
      emit(state.copyWith(products: const []));
      return;
    }

    emit(state.copyWith(products: _loadSellerProducts(sellerId)));
  }

  Future<void> _onLoadActiveProductsRequested(
    LoadActiveProductsRequested event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(activeProducts: _loadActiveProducts()));
  }

  Future<void> _onAddProductRequested(
    AddProductRequested event,
    Emitter<ProductState> emit,
  ) async {
    final sellerId = _authBloc.currentUser?.id;
    final trimmedTitle = event.title.trim();
    final parsedPrice = double.tryParse(event.price.trim());
    final parsedStock = int.tryParse(event.stock.trim());

    if (sellerId == null) {
      _showError(emit, 'Seller session not found');
      event.completer.complete(false);
      return;
    }

    if (trimmedTitle.isEmpty) {
      _showError(emit, 'Title is required');
      event.completer.complete(false);
      return;
    }

    if (parsedPrice == null || parsedPrice <= 0) {
      _showError(emit, 'Price must be greater than 0');
      event.completer.complete(false);
      return;
    }

    if (parsedStock == null || parsedStock < 0) {
      _showError(emit, 'Stock cannot be negative');
      event.completer.complete(false);
      return;
    }

    emit(
      state.copyWith(status: ProductStatus.loading, clearSnackBarMessage: true),
    );

    final now = DateTime.now();
    final product = ProductModel(
      id: now.microsecondsSinceEpoch.toString(),
      sellerId: sellerId,
      title: trimmedTitle,
      price: parsedPrice,
      stock: parsedStock,
      createdAt: now,
      updatedAt: now,
    );

    await LocalStorageService.save(
      HiveBoxConstants.productsBox,
      product.id,
      product.toMap(),
    );

    emit(
      state.copyWith(
        status: ProductStatus.success,
        products: _loadSellerProducts(sellerId),
        activeProducts: _loadActiveProducts(),
      ),
    );
    _showSuccess(emit, 'Product created successfully');
    event.completer.complete(true);
  }

  Future<void> _onUpdateProductRequested(
    UpdateProductRequested event,
    Emitter<ProductState> emit,
  ) async {
    final sellerId = _authBloc.currentUser?.id;
    final trimmedTitle = event.title.trim();
    final parsedPrice = double.tryParse(event.price.trim());
    final parsedStock = int.tryParse(event.stock.trim());

    if (sellerId == null || event.product.sellerId != sellerId) {
      _showError(emit, 'Product not found');
      event.completer.complete(false);
      return;
    }

    if (trimmedTitle.isEmpty) {
      _showError(emit, 'Title is required');
      event.completer.complete(false);
      return;
    }

    if (parsedPrice == null || parsedPrice <= 0) {
      _showError(emit, 'Price must be greater than 0');
      event.completer.complete(false);
      return;
    }

    if (parsedStock == null || parsedStock < 0) {
      _showError(emit, 'Stock cannot be negative');
      event.completer.complete(false);
      return;
    }

    emit(
      state.copyWith(status: ProductStatus.loading, clearSnackBarMessage: true),
    );

    final updatedProduct = event.product.copyWith(
      title: trimmedTitle,
      price: parsedPrice,
      stock: parsedStock,
      updatedAt: DateTime.now(),
    );

    await LocalStorageService.save(
      HiveBoxConstants.productsBox,
      updatedProduct.id,
      updatedProduct.toMap(),
    );

    emit(
      state.copyWith(
        status: ProductStatus.success,
        products: _loadSellerProducts(sellerId),
        activeProducts: _loadActiveProducts(),
      ),
    );
    _showSuccess(emit, 'Product updated successfully');
    event.completer.complete(true);
  }

  Future<void> _onDeleteProductRequested(
    DeleteProductRequested event,
    Emitter<ProductState> emit,
  ) async {
    final sellerId = _authBloc.currentUser?.id;
    if (sellerId == null || event.product.sellerId != sellerId) {
      _showError(emit, 'Product not found');
      event.completer?.complete();
      return;
    }

    await LocalStorageService.delete(
      HiveBoxConstants.productsBox,
      event.product.id,
    );
    emit(
      state.copyWith(
        products: _loadSellerProducts(sellerId),
        activeProducts: _loadActiveProducts(),
      ),
    );
    _showSuccess(emit, 'Product deleted successfully');
    event.completer?.complete();
  }

  List<ProductModel> _loadSellerProducts(String sellerId) {
    final sellerProducts = <ProductModel>[];

    for (final value in LocalStorageService.productsBox.values) {
      final product = ProductModel.fromMap(Map<String, dynamic>.from(value));
      if (product.sellerId == sellerId) {
        sellerProducts.add(product);
      }
    }

    sellerProducts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sellerProducts;
  }

  List<ActiveProductItem> _loadActiveProducts() {
    final activeSellers = <String, UserModel>{};

    for (final value in LocalStorageService.usersBox.values) {
      final seller = UserModel.fromMap(Map<String, dynamic>.from(value));
      if (seller.role == 'seller' && seller.isActive) {
        activeSellers[seller.id] = seller;
      }
    }

    final items = <ActiveProductItem>[];

    for (final value in LocalStorageService.productsBox.values) {
      final product = ProductModel.fromMap(Map<String, dynamic>.from(value));
      final seller = activeSellers[product.sellerId];
      if (seller != null) {
        items.add(ActiveProductItem(product: product, seller: seller));
      }
    }

    items.sort((a, b) => b.product.updatedAt.compareTo(a.product.updatedAt));
    return items;
  }

  void _showError(Emitter<ProductState> emit, String message) {
    emit(
      state.copyWith(
        status: ProductStatus.error,
        snackBarMessage: AppSnackBarMessage(
          message: message,
          type: AppSnackBarType.error,
        ),
      ),
    );
  }

  void _showSuccess(Emitter<ProductState> emit, String message) {
    emit(
      state.copyWith(
        status: ProductStatus.success,
        snackBarMessage: AppSnackBarMessage(
          message: message,
          type: AppSnackBarType.success,
        ),
      ),
    );
  }
}
