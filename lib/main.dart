import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';

import 'data/datasources/api_config.dart';
import 'data/datasources/skin_detection_remote_datasource.dart';
import 'data/repositories/skin_detection_repository_impl.dart';
import 'presentation/cubit/skin_detection_cubit.dart';
import 'presentation/pages/scan_page.dart';

void main() {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectionTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
    ),
  );

  final remoteDataSource = SkinDetectionRemoteDataSource(dio);

  final repository = SkinDetectionRepositoryImpl(remoteDataSource);

  runApp(SkinSenseApp(repository: repository));
}

class SkinSenseApp extends StatelessWidget {
  final SkinDetectionRepositoryImpl repository;

  const SkinSenseApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BlocProvider(
        create: (_) => SkinDetectionCubit(repository),
        child: const ScanPage(),
      ),
    );
  }
}
