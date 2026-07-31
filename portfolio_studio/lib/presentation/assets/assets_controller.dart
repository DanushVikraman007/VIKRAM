import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/project_asset.dart';
import '../../domain/repositories/asset_repository.dart';

class AssetsState {
  final List<ProjectAsset> assets;
  final bool isLoading;
  final String? errorMessage;

  const AssetsState({
    this.assets = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  AssetsState copyWith({
    List<ProjectAsset>? assets,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AssetsState(
      assets: assets ?? this.assets,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AssetsController extends StateNotifier<AssetsState> {
  final PortfolioProject project;
  final AssetRepository repository;

  AssetsController({required this.project, required this.repository}) : super(const AssetsState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final assets = await repository.listAssets(project);
      state = state.copyWith(assets: assets, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> import(String sourceFilePath, AssetKind kind) async {
    state = state.copyWith(clearError: true);
    try {
      await repository.importAsset(project, sourceFilePath: sourceFilePath, kind: kind);
      await refresh();
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> delete(ProjectAsset asset) async {
    try {
      await repository.deleteAsset(project, asset);
      await refresh();
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }
}
