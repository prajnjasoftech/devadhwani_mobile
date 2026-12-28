import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';

import 'core/api/api_client.dart';
import 'core/api/api_interceptors.dart';
import 'core/network/network_info.dart';
import 'core/printing/printing.dart';
import 'core/storage/secure_storage.dart';
import 'data/datasources/remote/auth_remote_datasource.dart';
import 'data/datasources/remote/booking_remote_datasource.dart';
import 'data/datasources/remote/daily_pooja_remote_datasource.dart';
import 'data/datasources/remote/dashboard_remote_datasource.dart';
import 'data/datasources/remote/lookup_remote_datasource.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/booking_repository_impl.dart';
import 'data/repositories/daily_pooja_repository_impl.dart';
import 'data/repositories/dashboard_repository_impl.dart';
import 'data/datasources/remote/deity_remote_datasource.dart';
import 'data/datasources/remote/pooja_remote_datasource.dart';
import 'data/datasources/remote/devotee_remote_datasource.dart';
import 'data/datasources/remote/donation_remote_datasource.dart';
import 'data/datasources/remote/purchase_remote_datasource.dart';
import 'data/datasources/remote/employee_remote_datasource.dart';
import 'data/datasources/remote/expense_remote_datasource.dart';
import 'data/datasources/remote/report_remote_datasource.dart';
import 'data/repositories/deity_repository_impl.dart';
import 'data/repositories/pooja_repository_impl.dart';
import 'data/repositories/devotee_repository_impl.dart';
import 'data/repositories/donation_repository_impl.dart';
import 'data/repositories/purchase_repository_impl.dart';
import 'data/repositories/employee_repository_impl.dart';
import 'data/repositories/expense_repository_impl.dart';
import 'data/repositories/report_repository_impl.dart';
import 'data/repositories/lookup_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/repositories/booking_repository.dart';
import 'domain/repositories/daily_pooja_repository.dart';
import 'domain/repositories/dashboard_repository.dart';
import 'domain/repositories/deity_repository.dart';
import 'domain/repositories/pooja_repository.dart';
import 'domain/repositories/devotee_repository.dart';
import 'domain/repositories/donation_repository.dart';
import 'domain/repositories/lookup_repository.dart';
import 'domain/repositories/purchase_repository.dart';
import 'domain/repositories/employee_repository.dart';
import 'domain/repositories/expense_repository.dart';
import 'domain/repositories/report_repository.dart';
import 'presentation/bloc/auth/auth_bloc.dart';
import 'presentation/bloc/booking/booking_detail_bloc.dart';
import 'presentation/bloc/booking/booking_list_bloc.dart';
import 'presentation/bloc/booking/create_booking_bloc.dart';
import 'presentation/bloc/daily_pooja/daily_pooja_bloc.dart';
import 'presentation/bloc/dashboard/dashboard_bloc.dart';
import 'presentation/bloc/deity/deity_list_bloc.dart';
import 'presentation/bloc/pooja/pooja_list_bloc.dart';
import 'presentation/bloc/devotee/devotee_bloc.dart';
import 'presentation/bloc/donation/donation_bloc.dart';
import 'presentation/bloc/lookup/lookup_bloc.dart';
import 'presentation/bloc/report/report_cubit.dart';

final sl = GetIt.instance;

Future<void> init() async {
  //! Core
  // Storage
  sl.registerLazySingleton<SecureStorageService>(
    () => SecureStorageService(),
  );

  // Network
  sl.registerLazySingleton<Connectivity>(() => Connectivity());
  sl.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(connectivity: sl()),
  );

  // Interceptors
  sl.registerLazySingleton<AuthInterceptor>(
    () => AuthInterceptor(storage: sl()),
  );

  // API Client
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(
      networkInfo: sl(),
      authInterceptor: sl(),
    ),
  );

  // Printer Service
  sl.registerLazySingleton<PrinterService>(
    () => PrinterService(),
  );

  //! Data Sources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<DashboardRemoteDataSource>(
    () => DashboardRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<BookingRemoteDataSource>(
    () => BookingRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<DailyPoojaRemoteDataSource>(
    () => DailyPoojaRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<LookupRemoteDataSource>(
    () => LookupRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<DeityRemoteDataSource>(
    () => DeityRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<PoojaRemoteDataSource>(
    () => PoojaRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<DevoteeRemoteDataSource>(
    () => DevoteeRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<DonationRemoteDataSource>(
    () => DonationRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<PurchaseRemoteDataSource>(
    () => PurchaseRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<ExpenseRemoteDataSource>(
    () => ExpenseRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<EmployeeRemoteDataSource>(
    () => EmployeeRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<ReportRemoteDataSource>(
    () => ReportRemoteDataSourceImpl(apiClient: sl()),
  );

  //! Repositories
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      storage: sl(),
    ),
  );

  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<BookingRepository>(
    () => BookingRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<DailyPoojaRepository>(
    () => DailyPoojaRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<LookupRepository>(
    () => LookupRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<DeityRepository>(
    () => DeityRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<PoojaRepository>(
    () => PoojaRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<DevoteeRepository>(
    () => DevoteeRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<DonationRepository>(
    () => DonationRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<PurchaseRepository>(
    () => PurchaseRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<ExpenseRepository>(
    () => ExpenseRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<EmployeeRepository>(
    () => EmployeeRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<ReportRepository>(
    () => ReportRepositoryImpl(remoteDataSource: sl()),
  );

  //! BLoCs
  // Auth BLoC is a singleton (app-wide state)
  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(authRepository: sl()),
  );

  // Other BLoCs are factories (create new instance each time)
  sl.registerFactory<DashboardBloc>(
    () => DashboardBloc(repository: sl()),
  );

  sl.registerFactory<BookingListBloc>(
    () => BookingListBloc(repository: sl()),
  );

  sl.registerFactory<BookingDetailBloc>(
    () => BookingDetailBloc(repository: sl()),
  );

  sl.registerFactory<CreateBookingBloc>(
    () => CreateBookingBloc(
      bookingRepository: sl(),
      devoteeRepository: sl(),
    ),
  );

  sl.registerFactory<DailyPoojaBloc>(
    () => DailyPoojaBloc(repository: sl()),
  );

  sl.registerFactory<LookupBloc>(
    () => LookupBloc(repository: sl()),
  );

  sl.registerFactory<DeityListBloc>(
    () => DeityListBloc(repository: sl()),
  );

  sl.registerFactory<PoojaListBloc>(
    () => PoojaListBloc(repository: sl()),
  );

  sl.registerFactory<DevoteeBloc>(
    () => DevoteeBloc(repository: sl()),
  );

  sl.registerFactory<DonationBloc>(
    () => DonationBloc(repository: sl()),
  );

  sl.registerFactory<ReportCubit>(
    () => ReportCubit(repository: sl()),
  );
}
