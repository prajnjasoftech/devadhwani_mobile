part of 'purchase_bloc.dart';

abstract class PurchaseEvent extends Equatable {
  const PurchaseEvent();

  @override
  List<Object?> get props => [];
}

class LoadPurchases extends PurchaseEvent {}

class RefreshPurchases extends PurchaseEvent {}

class LoadMorePurchases extends PurchaseEvent {}

class LoadPurchaseLookups extends PurchaseEvent {}

class CreatePurchase extends PurchaseEvent {
  final CreatePurchaseRequest request;

  const CreatePurchase(this.request);

  @override
  List<Object?> get props => [request];
}

class SelectPurchase extends PurchaseEvent {
  final PurchaseModel purchase;

  const SelectPurchase(this.purchase);

  @override
  List<Object?> get props => [purchase];
}
