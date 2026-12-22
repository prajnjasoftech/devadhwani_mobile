import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/spend_shared.dart';
import 'spend_form_cubit.dart';

class SpendOverviewState extends Equatable {
  /// Null until loaded (the stats cards are hidden until then, as on web).
  final SpendStats? stats;

  /// Filter dropdown options by key ('vendors', 'categories', 'purposes').
  final Map<String, List<NamedLookup>> lookups;

  /// Accounts for the "Record Payment" dialog.
  final List<AccountModel> accounts;

  const SpendOverviewState({
    this.stats,
    this.lookups = const {},
    this.accounts = const [],
  });

  List<NamedLookup> lookup(String key) => lookups[key] ?? const [];

  @override
  List<Object?> get props => [stats, lookups, accounts];
}

/// Everything around the Purchases / Expenses list: the three stats
/// cards, the filter dropdowns and the accounts for recording payments.
class SpendOverviewCubit extends Cubit<SpendOverviewState> {
  final Future<Either<Failure, SpendStats>> Function() statsLoader;
  final Map<String, LookupLoader> lookupLoaders;
  final Future<Either<Failure, List<AccountModel>>> Function() accountsLoader;

  SpendOverviewCubit({
    required this.statsLoader,
    required this.lookupLoaders,
    required this.accountsLoader,
  }) : super(const SpendOverviewState());

  Future<void> load() async {
    await Future.wait([refreshStats(), _loadLookups(), refreshAccounts()]);
  }

  Future<void> refreshStats() async {
    final result = await statsLoader();
    if (isClosed) return;
    result.fold(
      (_) {},
      (stats) => emit(
        SpendOverviewState(
          stats: stats,
          lookups: state.lookups,
          accounts: state.accounts,
        ),
      ),
    );
  }

  Future<void> refreshAccounts() async {
    final result = await accountsLoader();
    if (isClosed) return;
    result.fold(
      (_) {},
      (accounts) => emit(
        SpendOverviewState(
          stats: state.stats,
          lookups: state.lookups,
          accounts: accounts,
        ),
      ),
    );
  }

  Future<void> _loadLookups() async {
    final keys = lookupLoaders.keys.toList();
    final results = await Future.wait([
      for (final key in keys) lookupLoaders[key]!(),
    ]);
    if (isClosed) return;
    final lookups = <String, List<NamedLookup>>{};
    for (var i = 0; i < keys.length; i++) {
      results[i].fold((_) {}, (items) => lookups[keys[i]] = items);
    }
    emit(
      SpendOverviewState(
        stats: state.stats,
        lookups: lookups,
        accounts: state.accounts,
      ),
    );
  }
}
