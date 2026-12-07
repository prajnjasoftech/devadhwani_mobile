part of 'lookup_bloc.dart';

abstract class LookupEvent extends Equatable {
  const LookupEvent();

  @override
  List<Object?> get props => [];
}

class LoadLookups extends LookupEvent {}

class RefreshLookups extends LookupEvent {}
