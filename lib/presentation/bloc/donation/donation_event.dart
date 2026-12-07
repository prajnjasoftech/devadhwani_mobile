part of 'donation_bloc.dart';

abstract class DonationEvent extends Equatable {
  const DonationEvent();

  @override
  List<Object?> get props => [];
}

class LoadDonations extends DonationEvent {}

class RefreshDonations extends DonationEvent {}

class LoadMoreDonations extends DonationEvent {}

class LoadDonationLookups extends DonationEvent {}

class CreateDonation extends DonationEvent {
  final CreateDonationRequest request;

  const CreateDonation(this.request);

  @override
  List<Object?> get props => [request];
}

class SelectDonation extends DonationEvent {
  final DonationModel donation;

  const SelectDonation(this.donation);

  @override
  List<Object?> get props => [donation];
}
