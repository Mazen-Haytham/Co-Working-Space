import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';

/// Fallback screen shown when a user is signed in to Firebase Auth but does
/// not yet have a `customers/{uid}` profile document in Firestore.
class CompleteProfileScreen extends StatefulWidget {
  final String uid;
  final String email;

  const CompleteProfileScreen({
    super.key,
    required this.uid,
    required this.email,
  });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();

  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _phoneFocus = FocusNode();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final customer = Customer(
      id: widget.uid,
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: widget.email.trim(),
      phone: _phoneController.text.trim(),
    );
    context.read<CustomerCubit>().createCustomerProfile(customer);
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required.';
    }
    final digitsCount = trimmed.replaceAll(RegExp(r'\D'), '').length;
    if (digitsCount < 7) {
      return 'Enter a valid phone number (at least 7 digits).';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocListener<CustomerCubit, CustomerState>(
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
      listener: (context, state) {
        final message = state.errorMessage;
        if (message == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(message), backgroundColor: AppColors.brick),
          );
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Complete your profile')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('One last step', style: textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Your account is ready, but we still need your profile details to continue.',
                        style: textTheme.bodyMedium,
                      ),
                      if (widget.email.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(widget.email, style: textTheme.labelLarge),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _firstNameController,
                              focusNode: _firstNameFocus,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'First name',
                              ),
                              validator: (v) =>
                                  _validateRequired(v, 'First name'),
                              onFieldSubmitted: (_) =>
                                  _lastNameFocus.requestFocus(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _lastNameController,
                              focusNode: _lastNameFocus,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Last name',
                              ),
                              validator: (v) =>
                                  _validateRequired(v, 'Last name'),
                              onFieldSubmitted: (_) =>
                                  _phoneFocus.requestFocus(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phoneController,
                        focusNode: _phoneFocus,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          hintText: '+20 100 000 0000',
                        ),
                        validator: _validatePhone,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 24),
                      BlocBuilder<CustomerCubit, CustomerState>(
                        buildWhen: (prev, curr) =>
                            prev.isLoading != curr.isLoading,
                        builder: (context, state) {
                          return FilledButton(
                            onPressed: state.isLoading ? null : _submit,
                            child: state.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Text('Save profile'),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      BlocBuilder<AuthCubit, AuthState>(
                        buildWhen: (prev, curr) =>
                            prev.isLoading != curr.isLoading,
                        builder: (context, authState) {
                          return TextButton(
                            onPressed: authState.isLoading
                                ? null
                                : () => context.read<AuthCubit>().signOut(),
                            child: const Text('Sign out'),
                          );
                        },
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
