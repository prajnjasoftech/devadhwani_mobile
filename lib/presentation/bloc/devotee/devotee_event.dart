part of 'devotee_bloc.dart';

abstract class DevoteeEvent extends Equatable {
  const DevoteeEvent();

  @override
  List<Object?> get props => [];
}

class LoadDevotees extends DevoteeEvent {}

class RefreshDevotees extends DevoteeEvent {}

class LoadMoreDevotees extends DevoteeEvent {}

class SearchDevotees extends DevoteeEvent {
  final String query;

  const SearchDevotees(this.query);

  @override
  List<Object?> get props => [query];
}

class ClearSearch extends DevoteeEvent {}

class SelectDevotee extends DevoteeEvent {
  final DevoteeModel devotee;

  const SelectDevotee(this.devotee);

  @override
  List<Object?> get props => [devotee];
}

class CreateDevotee extends DevoteeEvent {
  final CreateDevoteeRequest request;

  const CreateDevotee(this.request);

  @override
  List<Object?> get props => [request];
}

class UpdateDevotee extends DevoteeEvent {
  final int id;
  final CreateDevoteeRequest request;

  const UpdateDevotee(this.id, this.request);

  @override
  List<Object?> get props => [id, request];
}

class DeleteDevotee extends DevoteeEvent {
  final int id;

  const DeleteDevotee(this.id);

  @override
  List<Object?> get props => [id];
}
