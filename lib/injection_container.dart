import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/core/constants/gemini_config.dart';
import 'package:mm/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:mm/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mm/features/auth/domain/repositories/auth_repository.dart';
import 'package:mm/features/auth/domain/usecases/get_currentuser_usecase.dart';
import 'package:mm/features/auth/domain/usecases/login_usecase.dart';
import 'package:mm/features/auth/domain/usecases/logout_usecase.dart';
import 'package:mm/features/auth/domain/usecases/register_usecase.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/wardrobe/data/datasources/wardrobe_remote_data_source.dart';
import 'package:mm/features/wardrobe/data/repositories/wardrobe_repository_impl.dart';
import 'package:mm/features/wardrobe/domain/repositories/wardrobe_repository.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/outfits/data/datasources/outfit_ai_data_source.dart';
import 'package:mm/features/outfits/data/datasources/outfit_remote_data_source.dart';
import 'package:mm/features/outfits/data/repositories/outfit_repository_impl.dart';
import 'package:mm/features/outfits/domain/repositories/outfit_repository.dart';
import 'package:mm/features/outfits/presentation/bloc/outfit_bloc.dart';
import 'package:mm/features/auth/domain/usecases/otp_usecases.dart';

//Service Locator
final sl = GetIt.instance;

Future<void> init() async {
  //Auth Feature
  //BLoC
  sl.registerFactory(
    () => AuthBloc(
      loginUsecase: sl(),
      logoutUsecase: sl(),
      getCurrentuserUsecase: sl(),
      registerUsecase: sl(),
    ),
  );

  //Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl()),
  );

  // UseCases
  sl.registerLazySingleton(() => LoginUsecase(repository: sl()));
  sl.registerLazySingleton(() => RegisterUsecase(repository: sl()));
  sl.registerLazySingleton(() => LogoutUsecase(repository: sl()));
  sl.registerLazySingleton(() => GetCurrentuserUsecase(repository: sl()));
  sl.registerLazySingleton(() => SendOtpUsecase(repository: sl()));
  sl.registerLazySingleton(() => VerifyOtpUsecase(repository: sl()));
  sl.registerLazySingleton(() => UpdatePasswordUsecase(repository: sl()));
  //Data Source
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(supabaseClient: sl()),
  );

  //2. External (Supabase)
  final supabaseClient = Supabase.instance.client;

  sl.registerLazySingleton(() => supabaseClient);

  //----------------------------------------------------//
  //Wardrobe Feature
  //BLoC
  sl.registerFactory(() => WardrobeBloc(repository: sl()));

  //Repository
  sl.registerLazySingleton<WardrobeRepository>(
    () => WardrobeRepositoryImpl(remoteDataSource: sl()),
  );

  //Data Source
  sl.registerLazySingleton<WardrobeRemoteDataSource>(
    () => WardrobeRemoteDataSourceImpl(supabaseClient: sl()),
  );

  //----------------------------------------------------//
  //----------------------------------------------------//
  //Outfit Feature
  //BLoC
  sl.registerFactory(() => OutfitBloc(repository: sl()));

  //Repository
  sl.registerLazySingleton<OutfitRepository>(
        () => OutfitRepositoryImpl(remoteDataSource: sl(), aiDataSource: sl()),
  );

  //Data Sources
  sl.registerLazySingleton<OutfitRemoteDataSource>(
        () => OutfitRemoteDataSourceImpl(supabaseClient: sl()),
  );
  sl.registerLazySingleton<OutfitAiDataSource>(
        () => OutfitAiDataSourceImpl(),
  );
}
