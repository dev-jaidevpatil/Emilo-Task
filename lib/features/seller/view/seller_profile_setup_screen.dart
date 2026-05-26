import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';

class SellerProfileSetupScreen extends StatefulWidget {
  const SellerProfileSetupScreen({super.key});

  @override
  State<SellerProfileSetupScreen> createState() =>
      _SellerProfileSetupScreenState();
}

class _SellerProfileSetupScreenState extends State<SellerProfileSetupScreen> {
  final shopNameController = TextEditingController();
  final addressController = TextEditingController();

  @override
  void dispose() {
    shopNameController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc>();

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.snackBarMessage?.id != current.snackBarMessage?.id,
      listener: (context, state) {
        AppSnackBar.fromMessage(context, state.snackBarMessage);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Seller Profile Setup'),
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
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Set Up Your Shop',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Add the details customers will see.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final photoPath = state.pickedProfilePhotoPath;
                          final photoFile = photoPath.isEmpty
                              ? null
                              : File(photoPath);
                          final hasPhoto =
                              photoFile != null && photoFile.existsSync();

                          return Column(
                            children: [
                              CircleAvatar(
                                radius: 54,
                                backgroundImage: hasPhoto
                                    ? FileImage(photoFile)
                                    : null,
                                child: !hasPhoto
                                    ? const Icon(Icons.store, size: 40)
                                    : null,
                              ),
                              TextButton.icon(
                                onPressed: () => authBloc.add(
                                  const PickProfilePhotoRequested(),
                                ),
                                icon: const Icon(Icons.photo_library),
                                label: const Text('Choose Profile Photo'),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: shopNameController,
                        decoration: const InputDecoration(
                          labelText: 'Shop Name',
                          prefixIcon: Icon(Icons.store_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: addressController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) => ElevatedButton(
                          onPressed: state.isLoading
                              ? null
                              : () {
                                  authBloc.add(
                                    SaveSellerProfileRequested(
                                      shopName: shopNameController.text,
                                      address: addressController.text,
                                    ),
                                  );
                                },
                          child: state.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Save Profile'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
