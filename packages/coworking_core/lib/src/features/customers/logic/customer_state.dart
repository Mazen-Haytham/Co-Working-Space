import 'package:equatable/equatable.dart';
import '../data/models/customer.dart';

/// State representation for the Customers feature.
///
/// Extends [Equatable] so Flutter Bloc can compare states by value.
class CustomerState extends Equatable {
  /// The currently signed-in customer's profile, or null if not loaded / signed out.
  final Customer? customer;

  /// Indicates whether a profile fetch, create, or update is in progress.
  final bool isLoading;

  /// Error message if an operation failed, or null if there is no error.
  final String? errorMessage;

  const CustomerState({
    this.customer,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Preserves existing [customer] data during loading or errors.
  CustomerState copyWith({
    Customer? customer,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CustomerState(
      customer: customer ?? this.customer,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [customer, isLoading, errorMessage];
}
