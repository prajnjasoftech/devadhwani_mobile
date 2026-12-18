part of 'pooja_list_bloc.dart';

abstract class PoojaListEvent extends Equatable {
  const PoojaListEvent();

  @override
  List<Object?> get props => [];
}

/// Load the first page with the current search and filters.
/// [silent] keeps the list on screen while reloading (pull to refresh,
/// or returning from the add/edit form).
class LoadPoojas extends PoojaListEvent {
  final bool silent;

  const LoadPoojas({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

class SearchPoojas extends PoojaListEvent {
  final String query;

  const SearchPoojas(this.query);

  @override
  List<Object?> get props => [query];
}

/// Null shows poojas of all deities.
class FilterPoojaDeity extends PoojaListEvent {
  final int? deityId;

  const FilterPoojaDeity(this.deityId);

  @override
  List<Object?> get props => [deityId];
}

/// Null shows all frequencies.
class FilterPoojaFrequency extends PoojaListEvent {
  final PoojaFrequency? frequency;

  const FilterPoojaFrequency(this.frequency);

  @override
  List<Object?> get props => [frequency];
}

class LoadMorePoojas extends PoojaListEvent {
  const LoadMorePoojas();
}

class DeletePooja extends PoojaListEvent {
  final PoojaDetailModel pooja;

  const DeletePooja(this.pooja);

  @override
  List<Object?> get props => [pooja];
}
