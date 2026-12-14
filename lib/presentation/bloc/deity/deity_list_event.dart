part of 'deity_list_bloc.dart';

abstract class DeityListEvent extends Equatable {
  const DeityListEvent();

  @override
  List<Object?> get props => [];
}

/// Load the first page with the current search and type filter.
/// [silent] keeps the list on screen while reloading (pull to refresh,
/// or returning from the add/edit form).
class LoadDeities extends DeityListEvent {
  final bool silent;

  const LoadDeities({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

class SearchDeities extends DeityListEvent {
  final String query;

  const SearchDeities(this.query);

  @override
  List<Object?> get props => [query];
}

/// Null shows all types.
class FilterDeityType extends DeityListEvent {
  final DeityType? deityType;

  const FilterDeityType(this.deityType);

  @override
  List<Object?> get props => [deityType];
}

class LoadMoreDeities extends DeityListEvent {
  const LoadMoreDeities();
}

class DeleteDeity extends DeityListEvent {
  final DeityDetailModel deity;

  const DeleteDeity(this.deity);

  @override
  List<Object?> get props => [deity];
}
