part of 'devotee_bloc.dart';

abstract class DevoteeState extends Equatable {
  const DevoteeState();

  @override
  List<Object?> get props => [];
}

class DevoteeInitial extends DevoteeState {}

class DevoteeLoading extends DevoteeState {}

class DevoteeLoaded extends DevoteeState {
  final List<DevoteeModel> devotees;
  final bool hasMore;
  final int currentPage;
  final String? searchQuery;
  final DevoteeModel? selectedDevotee;
  final bool isLoadingMore;
  final String? message;

  const DevoteeLoaded({
    required this.devotees,
    this.hasMore = true,
    this.currentPage = 1,
    this.searchQuery,
    this.selectedDevotee,
    this.isLoadingMore = false,
    this.message,
  });

  DevoteeLoaded copyWith({
    List<DevoteeModel>? devotees,
    bool? hasMore,
    int? currentPage,
    String? searchQuery,
    DevoteeModel? selectedDevotee,
    bool? isLoadingMore,
    String? message,
    bool clearMessage = false,
    bool clearSelectedDevotee = false,
  }) {
    return DevoteeLoaded(
      devotees: devotees ?? this.devotees,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedDevotee:
          clearSelectedDevotee ? null : (selectedDevotee ?? this.selectedDevotee),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
        devotees,
        hasMore,
        currentPage,
        searchQuery,
        selectedDevotee,
        isLoadingMore,
        message,
      ];
}

class DevoteeError extends DevoteeState {
  final String message;

  const DevoteeError(this.message);

  @override
  List<Object?> get props => [message];
}

class DevoteeCreating extends DevoteeState {}

class DevoteeCreated extends DevoteeState {
  final DevoteeModel devotee;

  const DevoteeCreated(this.devotee);

  @override
  List<Object?> get props => [devotee];
}

class DevoteeCreateError extends DevoteeState {
  final String message;

  const DevoteeCreateError(this.message);

  @override
  List<Object?> get props => [message];
}
