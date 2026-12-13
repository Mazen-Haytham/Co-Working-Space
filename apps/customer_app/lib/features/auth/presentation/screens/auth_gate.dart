import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';
import 'login_screen.dart';

/// Root gate that switches between loading, [LoginScreen], and the signed-in
/// home screen based on [AuthCubit] state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      buildWhen: (prev, curr) =>
          prev.status != curr.status || prev.user?.uid != curr.user?.uid,
      builder: (context, state) {
        switch (state.status) {
          case AuthStatus.unknown:
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: AppColors.lagoon),
              ),
            );
          case AuthStatus.unauthenticated:
            return const LoginScreen();
          case AuthStatus.authenticated:
            return _HomePlaceholder(email: state.user?.email);
        }
      },
    );
  }
}

class _HomePlaceholder extends StatelessWidget {
  final String? email;

  const _HomePlaceholder({this.email});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Co-Working Space')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Signed in', style: textTheme.headlineMedium),
              if (email != null && email!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  email!,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 24),
              BlocBuilder<AuthCubit, AuthState>(
                buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
                builder: (context, state) {
                  return OutlinedButton(
                    onPressed: state.isLoading
                        ? null
                        : () => context.read<AuthCubit>().signOut(),
                    child: state.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Sign out'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
