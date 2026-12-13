import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/screens/home_screen.dart';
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

        return const HomeScreen();
      },
    );
  }
}
