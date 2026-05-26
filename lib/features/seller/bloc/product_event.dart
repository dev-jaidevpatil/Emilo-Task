import 'dart:async';
import 'package:equatable/equatable.dart';
import '/models/product_model.dart';

sealed class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

class LoadSellerProductsRequested extends ProductEvent {
  const LoadSellerProductsRequested();
}

class LoadActiveProductsRequested extends ProductEvent {
  const LoadActiveProductsRequested();
}

class AddProductRequested extends ProductEvent {
  final String title;
  final String price;
  final String stock;
  final Completer<bool> completer;

  const AddProductRequested({
    required this.title,
    required this.price,
    required this.stock,
    required this.completer,
  });

  @override
  List<Object?> get props => [title, price, stock];
}

class UpdateProductRequested extends ProductEvent {
  final ProductModel product;
  final String title;
  final String price;
  final String stock;
  final Completer<bool> completer;

  const UpdateProductRequested({
    required this.product,
    required this.title,
    required this.price,
    required this.stock,
    required this.completer,
  });

  @override
  List<Object?> get props => [product.id, title, price, stock];
}

class DeleteProductRequested extends ProductEvent {
  final ProductModel product;
  final Completer<void>? completer;

  const DeleteProductRequested({required this.product, this.completer});

  @override
  List<Object?> get props => [product.id];
}
