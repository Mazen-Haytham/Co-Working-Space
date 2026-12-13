import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';
import 'complete_profile_screen.dart';
import 'login_screen.dart';

/// Root gate that switches between loading, [LoginScreen], profile completion,
/// and the signed-in home screen based on [AuthCubit] and [CustomerCubit].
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
            final user = state.user;
            if (user == null) {
              return const LoginScreen();
            }
            return _AuthenticatedGate(
              key: ValueKey(user.uid),
              uid: user.uid,
              email: user.email,
            );
        }
      },
    );
  }
}

class _AuthenticatedGate extends StatefulWidget {
  final String uid;
  final String? email;

  const _AuthenticatedGate({super.key, required this.uid, this.email});

  @override
  State<_AuthenticatedGate> createState() => _AuthenticatedGateState();
}

class _AuthenticatedGateState extends State<_AuthenticatedGate> {
  bool _hasCheckedProfile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CustomerCubit>().fetchCustomerProfile().whenComplete(() {
        if (mounted) {
          setState(() => _hasCheckedProfile = true);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CustomerCubit, CustomerState>(
      builder: (context, customerState) {
        if (!_hasCheckedProfile ||
            (customerState.isLoading && customerState.customer == null)) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.lagoon),
            ),
          );
        }

        if (customerState.customer == null) {
          return CompleteProfileScreen(
            uid: widget.uid,
            email: widget.email ?? '',
          );
        }

        return _HomePlaceholder(email: widget.email);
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
