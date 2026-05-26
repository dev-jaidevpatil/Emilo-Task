import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/widgets/app_snackbar.dart';
import '/models/product_model.dart';
import '../../../models/user_model.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';
import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  @override
  void initState() {
    super.initState();
    final authBloc = context.read<AuthBloc>();
    if (authBloc.hasInactiveSellerSession()) {
      authBloc.clearInactiveSellerSession(navigateToLogin: true);
      return;
    }

    context.read<ProductBloc>().add(const LoadSellerProductsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc>();

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              previous.snackBarMessage?.id != current.snackBarMessage?.id,
          listener: (context, state) {
            AppSnackBar.fromMessage(context, state.snackBarMessage);
          },
        ),
        BlocListener<ProductBloc, ProductState>(
          listenWhen: (previous, current) =>
              previous.snackBarMessage?.id != current.snackBarMessage?.id,
          listener: (context, state) {
            AppSnackBar.fromMessage(context, state.snackBarMessage);
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Seller Dashboard'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filledTonal(
                onPressed: () => authBloc.add(const LogoutRequested()),
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
              ),
            ),
          ],
        ),
        body: BlocBuilder<ProductBloc, ProductState>(
          builder: (context, state) {
            final user = context.read<AuthBloc>().currentUser;
            return _SellerProductWorkspace(
              user: user,
              products: state.products,
              onAddProduct: () => _showProductSheet(context),
              onEditProduct: (product) =>
                  _showProductSheet(context, product: product),
              onDeleteProduct: (product) => _confirmDelete(context, product),
              onRefresh: _refreshProducts,
            );
          },
        ),
      ),
    );
  }

  Future<void> _refreshProducts() async {
    context.read<ProductBloc>().add(const LoadSellerProductsRequested());
  }

  void _showProductSheet(BuildContext context, {ProductModel? product}) {
    final productBloc = context.read<ProductBloc>();
    final titleController = TextEditingController(text: product?.title ?? '');
    final priceController = TextEditingController(
      text: product == null ? '' : product.price.toString(),
    );
    final stockController = TextEditingController(
      text: product == null ? '' : product.stock.toString(),
    );
    final isEditing = product != null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (context) {
        return SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditing ? 'Edit Product' : 'Add Product',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stock',
                    prefixIcon: Icon(Icons.inventory_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                BlocBuilder<ProductBloc, ProductState>(
                  builder: (context, state) => ElevatedButton(
                    onPressed: state.isLoading
                        ? null
                        : () async {
                            final completer = Completer<bool>();
                            if (isEditing) {
                              productBloc.add(
                                UpdateProductRequested(
                                  product: product,
                                  title: titleController.text,
                                  price: priceController.text,
                                  stock: stockController.text,
                                  completer: completer,
                                ),
                              );
                            } else {
                              productBloc.add(
                                AddProductRequested(
                                  title: titleController.text,
                                  price: priceController.text,
                                  stock: stockController.text,
                                  completer: completer,
                                ),
                              );
                            }
                            final isSaved = await completer.future;

                            if (isSaved && context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                    child: state.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isEditing ? 'Update Product' : 'Add Product'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProductModel product,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Product'),
          content: Text('Delete ${product.title}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true && context.mounted) {
      final completer = Completer<void>();
      context.read<ProductBloc>().add(
        DeleteProductRequested(product: product, completer: completer),
      );
      await completer.future;
    }
  }
}

class _SellerProductWorkspace extends StatelessWidget {
  final UserModel? user;
  final List<ProductModel> products;
  final VoidCallback onAddProduct;
  final ValueChanged<ProductModel> onEditProduct;
  final ValueChanged<ProductModel> onDeleteProduct;
  final Future<void> Function() onRefresh;

  const _SellerProductWorkspace({
    required this.user,
    required this.products,
    required this.onAddProduct,
    required this.onEditProduct,
    required this.onDeleteProduct,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final totalStock = products.fold<int>(0, (sum, item) => sum + item.stock);
    final lowStockCount = products.where((item) => item.stock <= 5).length;
    final totalValue = products.fold<double>(
      0,
      (sum, item) => sum + item.price * item.stock,
    );

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          _SellerHeroCard(user: user),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Products',
                  value: products.length.toString(),
                  color: Colors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  icon: Icons.warehouse_outlined,
                  label: 'Stock',
                  value: totalStock.toString(),
                  color: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.warning_amber_outlined,
                  label: 'Low Stock',
                  value: lowStockCount.toString(),
                  color: Colors.amber.shade800,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Value',
                  value: 'Rs. ${totalValue.toStringAsFixed(0)}',
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: _SectionHeader(
                  title: 'My Product Catalog',
                  subtitle: 'Only your products are visible here',
                ),
              ),
              IconButton.filledTonal(
                onPressed: onAddProduct,
                icon: const Icon(Icons.add),
                tooltip: 'Add Product',
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (products.isEmpty)
            _EmptyProductsCard(onAddProduct: onAddProduct)
          else
            ...products.map(
              (product) => _SellerProductCard(
                product: product,
                onEdit: () => onEditProduct(product),
                onDelete: () => onDeleteProduct(product),
              ),
            ),
        ],
      ),
    );
  }
}

class _SellerHeroCard extends StatelessWidget {
  final UserModel? user;

  const _SellerHeroCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final profilePhotoFile = user != null && user!.profilePhoto.isNotEmpty
        ? File(user!.profilePhoto)
        : null;
    final hasProfilePhoto =
        profilePhotoFile != null && profilePhotoFile.existsSync();
    final shopName = user?.shopName.isNotEmpty == true
        ? user!.shopName
        : 'Seller';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ShopAvatar(
                image: hasProfilePhoto ? FileImage(profilePhotoFile) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seller Workspace',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      shopName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (user?.address.isNotEmpty == true) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    user!.address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopAvatar extends StatelessWidget {
  final ImageProvider? image;

  const _ShopAvatar({required this.image});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      width: 58,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: image == null
            ? Container(
                color: Colors.teal.shade50,
                child: Icon(Icons.store, color: Colors.teal.shade700),
              )
            : Image(image: image!, fit: BoxFit.cover),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _EmptyProductsCard extends StatelessWidget {
  final VoidCallback onAddProduct;

  const _EmptyProductsCard({required this.onAddProduct});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.teal.shade50,
            child: Icon(
              Icons.inventory_2_outlined,
              size: 30,
              color: Colors.teal.shade700,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No Products Found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Create your first product to start managing your catalog.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAddProduct,
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
          ),
        ],
      ),
    );
  }
}

class _SellerProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SellerProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ProductBadge(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ProductActions(onEdit: onEdit, onDelete: onDelete),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoPill(
                      icon: Icons.currency_rupee,
                      label: product.price.toStringAsFixed(2),
                      color: Colors.teal,
                    ),
                    _InfoPill(
                      icon: Icons.warehouse_outlined,
                      label: '${product.stock} stock',
                      color: product.stock <= 5
                          ? Colors.amber.shade800
                          : Colors.indigo,
                    ),
                    _InfoPill(
                      icon: product.stock <= 5
                          ? Icons.warning_amber_outlined
                          : Icons.verified_outlined,
                      label: product.stock <= 5 ? 'Low stock' : 'In stock',
                      color: product.stock <= 5
                          ? Colors.amber.shade800
                          : Colors.green,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductActions extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductActions({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ActionIconButton(icon: Icons.edit, tooltip: 'Edit', onPressed: onEdit),
        const SizedBox(width: 6),
        _ActionIconButton(
          icon: Icons.delete_outline,
          tooltip: 'Delete',
          onPressed: onDelete,
          color: Colors.red,
        ),
      ],
    );
  }
}

class _ProductBadge extends StatelessWidget {
  const _ProductBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 48,
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: Icon(Icons.shopping_bag_outlined, color: Colors.teal.shade700),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;

    return Tooltip(
      message: tooltip,
      child: SizedBox(
        height: 38,
        width: 38,
        child: IconButton.filledTonal(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          color: resolvedColor,
        ),
      ),
    );
  }
}
