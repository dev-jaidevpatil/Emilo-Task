import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../models/user_model.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';
import '../../seller/bloc/product_bloc.dart';
import '../../seller/bloc/product_event.dart';
import '../../seller/bloc/product_state.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  int _selectedIndex = 0;

  static const _titles = ['Admin Dashboard', 'Sellers', 'Products'];

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const LoadSellersRequested());
    context.read<ProductBloc>().add(const LoadActiveProductsRequested());
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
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
          title: Text(_titles[_selectedIndex]),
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
        bottomNavigationBar: _AdminBottomAppBar(
          selectedIndex: _selectedIndex,
          onSelected: (index) {
            setState(() => _selectedIndex = index);
          },
        ),
        body: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            return BlocBuilder<ProductBloc, ProductState>(
              builder: (context, productState) {
                return IndexedStack(
                  index: _selectedIndex,
                  children: [
                    _AdminOverviewView(
                      sellers: authState.sellers,
                      activeProducts: productState.activeProducts,
                      emailController: emailController,
                      passwordController: passwordController,
                      onCreateSeller: _createSeller,
                      onRefresh: _refreshAdminData,
                    ),
                    _SellerDirectoryView(
                      sellers: authState.sellers,
                      activeProducts: productState.activeProducts,
                      onDeactivateSeller: _deactivateSeller,
                      onReactivateSeller: _reactivateSeller,
                      onRefresh: _refreshAdminData,
                    ),
                    _ActiveProductsView(
                      activeProducts: productState.activeProducts,
                      onRefresh: _refreshAdminData,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _refreshAdminData() async {
    context.read<AuthBloc>().add(const LoadSellersRequested());
    context.read<ProductBloc>().add(const LoadActiveProductsRequested());
  }

  Future<bool> _createSeller() async {
    final completer = Completer<bool>();
    context.read<AuthBloc>().add(
      CreateSellerRequested(
        email: emailController.text,
        password: passwordController.text,
        completer: completer,
      ),
    );
    final isCreated = await completer.future;

    if (isCreated) {
      emailController.clear();
      passwordController.clear();
    }

    return isCreated;
  }

  Future<void> _deactivateSeller(UserModel seller) async {
    final completer = Completer<void>();
    context.read<AuthBloc>().add(
      DeactivateSellerRequested(seller: seller, completer: completer),
    );
    await completer.future;
    if (!mounted) return;
    context.read<ProductBloc>().add(const LoadActiveProductsRequested());
  }

  Future<void> _reactivateSeller(UserModel seller) async {
    final completer = Completer<void>();
    context.read<AuthBloc>().add(
      ReactivateSellerRequested(seller: seller, completer: completer),
    );
    await completer.future;
    if (!mounted) return;
    context.read<ProductBloc>().add(const LoadActiveProductsRequested());
  }
}

class _AdminBottomAppBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _AdminBottomAppBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      height: 72,
      elevation: 2,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      child: Row(
        children: [
          _BottomItem(
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard,
            label: 'Home',
            isSelected: selectedIndex == 0,
            onTap: () => onSelected(0),
          ),
          _BottomItem(
            icon: Icons.groups_outlined,
            selectedIcon: Icons.groups,
            label: 'Sellers',
            isSelected: selectedIndex == 1,
            onTap: () => onSelected(1),
          ),
          _BottomItem(
            icon: Icons.inventory_2_outlined,
            selectedIcon: Icons.inventory_2,
            label: 'Products',
            isSelected: selectedIndex == 2,
            onTap: () => onSelected(2),
          ),
        ],
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isSelected ? colorScheme.primary : Colors.grey.shade600;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(isSelected ? selectedIcon : icon, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminOverviewView extends StatelessWidget {
  final List<UserModel> sellers;
  final List<ActiveProductItem> activeProducts;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final Future<bool> Function() onCreateSeller;
  final Future<void> Function() onRefresh;

  const _AdminOverviewView({
    required this.sellers,
    required this.activeProducts,
    required this.emailController,
    required this.passwordController,
    required this.onCreateSeller,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final activeSellers = sellers.where((seller) => seller.isActive).length;
    final inactiveSellers = sellers.length - activeSellers;
    final totalStock = activeProducts.fold<int>(
      0,
      (sum, item) => sum + item.product.stock,
    );

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.groups_outlined,
                  label: 'Sellers',
                  value: sellers.length.toString(),
                  color: Colors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  icon: Icons.check_circle_outline,
                  label: 'Active',
                  value: activeSellers.toString(),
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.block,
                  label: 'Inactive',
                  value: inactiveSellers.toString(),
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Stock',
                  value: totalStock.toString(),
                  color: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _CreateSellerCard(
            emailController: emailController,
            passwordController: passwordController,
            onCreateSeller: onCreateSeller,
          ),
        ],
      ),
    );
  }
}

class _CreateSellerCard extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final Future<bool> Function() onCreateSeller;

  const _CreateSellerCard({
    required this.emailController,
    required this.passwordController,
    required this.onCreateSeller,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.person_add_alt_1,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Create Seller',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Seller Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Temporary Password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 16),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) => SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: state.isLoading ? null : onCreateSeller,
                  child: state.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create Seller'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerDirectoryView extends StatelessWidget {
  final List<UserModel> sellers;
  final List<ActiveProductItem> activeProducts;
  final ValueChanged<UserModel> onDeactivateSeller;
  final ValueChanged<UserModel> onReactivateSeller;
  final Future<void> Function() onRefresh;

  const _SellerDirectoryView({
    required this.sellers,
    required this.activeProducts,
    required this.onDeactivateSeller,
    required this.onReactivateSeller,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          _SectionHeader(
            title: 'Seller List',
            subtitle: '${sellers.length} registered sellers',
          ),
          const SizedBox(height: 12),
          if (sellers.isEmpty)
            const _EmptyState(
              icon: Icons.people_outline,
              text: 'No Sellers Found',
            )
          else
            ...sellers.map((seller) {
              final productCount = activeProducts
                  .where((item) => item.seller.id == seller.id)
                  .length;
              return _SellerTile(
                seller: seller,
                productCount: productCount,
                onDeactivate: () => onDeactivateSeller(seller),
                onReactivate: () => onReactivateSeller(seller),
              );
            }),
        ],
      ),
    );
  }
}

class _ActiveProductsView extends StatelessWidget {
  final List<ActiveProductItem> activeProducts;
  final Future<void> Function() onRefresh;

  const _ActiveProductsView({
    required this.activeProducts,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          _SectionHeader(
            title: 'Active Products',
            subtitle: '${activeProducts.length} products from active sellers',
          ),
          const SizedBox(height: 12),
          if (activeProducts.isEmpty)
            const _EmptyState(
              icon: Icons.inventory_2_outlined,
              text: 'No Active Products',
            )
          else
            ...activeProducts.map((item) {
              return _ActiveProductTile(item: item);
            }),
        ],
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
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
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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

class _SellerTile extends StatelessWidget {
  final UserModel seller;
  final int productCount;
  final VoidCallback onDeactivate;
  final VoidCallback onReactivate;

  const _SellerTile({
    required this.seller,
    required this.productCount,
    required this.onDeactivate,
    required this.onReactivate,
  });

  @override
  Widget build(BuildContext context) {
    final sellerName = seller.shopName.isNotEmpty
        ? seller.shopName
        : seller.email;
    final profilePhotoFile = seller.profilePhoto.isNotEmpty
        ? File(seller.profilePhoto)
        : null;
    final hasProfilePhoto =
        profilePhotoFile != null && profilePhotoFile.existsSync();
    final statusColor = seller.isActive ? Colors.green : Colors.red;
    final statusText = seller.isActive ? 'Active' : 'Inactive';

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
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SellerAvatar(
                image: hasProfilePhoto ? FileImage(profilePhotoFile) : null,
                color: statusColor,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sellerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(label: statusText, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      seller.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SellerInfoPill(
                          icon: Icons.inventory_2_outlined,
                          label: '$productCount products',
                          color: Colors.indigo,
                        ),
                        _SellerInfoPill(
                          icon: Icons.storefront_outlined,
                          label: seller.shopName.isNotEmpty
                              ? 'Profile complete'
                              : 'Profile pending',
                          color: seller.shopName.isNotEmpty
                              ? Colors.teal
                              : Colors.amber.shade800,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  seller.isActive
                      ? 'Seller can access dashboard and list products.'
                      : 'Seller account is deactivated. Reactivate to restore access.',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              seller.isActive
                  ? FilledButton.tonalIcon(
                      onPressed: onDeactivate,
                      icon: const Icon(Icons.block, size: 18),
                      label: const Text('Deactivate'),
                    )
                  : FilledButton.tonalIcon(
                      onPressed: onReactivate,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Reactivate'),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SellerAvatar extends StatelessWidget {
  final ImageProvider? image;
  final MaterialColor color;

  const _SellerAvatar({required this.image, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      width: 54,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade100),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: image == null
                  ? Container(
                      color: color.shade50,
                      child: Icon(
                        Icons.storefront_outlined,
                        color: color.shade700,
                      ),
                    )
                  : Image(image: image!, fit: BoxFit.cover),
            ),
          ),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              height: 14,
              width: 14,
              decoration: BoxDecoration(
                color: color.shade600,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final MaterialColor color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade100),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color.shade800,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SellerInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SellerInfoPill({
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

class _ActiveProductTile extends StatelessWidget {
  final ActiveProductItem item;

  const _ActiveProductTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final sellerName = item.seller.shopName.isNotEmpty
        ? item.seller.shopName
        : item.seller.email;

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
          const _ProductAvatar(),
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
                        item.product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ProductStatusPill(stock: item.product.stock),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SellerInfoPill(
                      icon: Icons.currency_rupee,
                      label: item.product.price.toStringAsFixed(2),
                      color: Colors.teal,
                    ),
                    _SellerInfoPill(
                      icon: Icons.warehouse_outlined,
                      label: '${item.product.stock} stock',
                      color: item.product.stock <= 5
                          ? Colors.amber.shade800
                          : Colors.indigo,
                    ),
                    _SellerInfoPill(
                      icon: Icons.verified_outlined,
                      label: 'Active listing',
                      color: Colors.green,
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

class _ProductAvatar extends StatelessWidget {
  const _ProductAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      width: 54,
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: Icon(Icons.shopping_bag_outlined, color: Colors.teal.shade700),
    );
  }
}

class _ProductStatusPill extends StatelessWidget {
  final int stock;

  const _ProductStatusPill({required this.stock});

  @override
  Widget build(BuildContext context) {
    final isLowStock = stock <= 5;
    final color = isLowStock ? Colors.amber : Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade100),
      ),
      child: Text(
        isLowStock ? 'Low stock' : 'In stock',
        style: TextStyle(
          color: color.shade800,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyState({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 40, color: Colors.grey.shade500),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
