import 'package:equatable/equatable.dart';
import '/core/widgets/app_snackbar.dart';
import '/models/product_model.dart';
import '/models/user_model.dart';

enum ProductStatus { initial, loading, success, error }

class ActiveProductItem extends Equatable {
  final ProductModel product;
  final UserModel seller;

  const ActiveProductItem({required this.product, required this.seller});

  @override
  List<Object?> get props => [product.id, product.updatedAt, seller.id];
}

class ProductState extends Equatable {
  final ProductStatus status;
  final List<ProductModel> products;
  final List<ActiveProductItem> activeProducts;
  final AppSnackBarMessage? snackBarMessage;

  const ProductState({
    required this.status,
    required this.products,
    required this.activeProducts,
    this.snackBarMessage,
  });

  const ProductState.initial()
    : status = ProductStatus.initial,
      products = const [],
      activeProducts = const [],
      snackBarMessage = null;

  bool get isLoading => status == ProductStatus.loading;

  ProductState copyWith({
    ProductStatus? status,
    List<ProductModel>? products,
    List<ActiveProductItem>? activeProducts,
    AppSnackBarMessage? snackBarMessage,
    bool clearSnackBarMessage = false,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      activeProducts: activeProducts ?? this.activeProducts,
      snackBarMessage: clearSnackBarMessage
          ? null
          : snackBarMessage ?? this.snackBarMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    activeProducts,
    snackBarMessage?.id,
  ];
}
