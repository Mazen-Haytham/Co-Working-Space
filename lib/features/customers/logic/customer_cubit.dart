import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/customer.dart';
import '../data/repositories/customer_repository.dart';
import 'customer_state.dart';

/// Cubit responsible for managing the signed-in customer's profile state.
///
/// Communicates with [CustomerRepository] to fetch, create, and update
/// the customer document at `customers/{uid}`.
class CustomerCubit extends Cubit<CustomerState> {
  final CustomerRepository _customerRepository;

  CustomerCubit(this._customerRepository) : super(const CustomerState());

  /// Fetches the profile of the currently signed-in customer.
  Future<void> fetchCustomerProfile() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final customer = await _customerRepository.fetchCustomerProfile();
      emit(state.copyWith(isLoading: false, customer: customer));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load customer profile.',
      ));
    }
  }

  /// Creates the customer profile in Firestore using the Firebase Auth UID.
  Future<void> createCustomerProfile(Customer customer) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _customerRepository.createCustomerProfile(customer);
      emit(state.copyWith(isLoading: false, customer: customer));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  /// Updates the signed-in customer's profile in Firestore and local state.
  Future<void> updateCustomerProfile(Customer customer) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _customerRepository.updateCustomerProfile(customer);
      emit(state.copyWith(isLoading: false, customer: customer));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
