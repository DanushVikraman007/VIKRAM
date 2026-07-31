import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/portfolio_project.dart';
import '../../domain/repositories/project_repository.dart';

class SettingsState {
  final String? customDomain;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  const SettingsState({
    this.customDomain,
    this.isLoading = true,
    this.isSaving = false,
    this.errorMessage,
  });

  SettingsState copyWith({
    String? customDomain,
    bool clearDomain = false,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SettingsState(
      customDomain: clearDomain ? null : (customDomain ?? this.customDomain),
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Only Custom Domain is wired up so far — the one Settings field that
/// needs zero changes to any file inside `website/` (architecture doc §7.9).
/// SEO/Analytics/other Metadata fields are §8 items, gated on approval.
class SettingsController extends StateNotifier<SettingsState> {
  final PortfolioProject project;
  final ProjectRepository repository;

  SettingsController({required this.project, required this.repository}) : super(const SettingsState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final domain = await repository.readCustomDomain(project);
      state = state.copyWith(customDomain: domain, clearDomain: domain == null, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> saveCustomDomain(String? domain) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await repository.setCustomDomain(project, domain);
      final trimmed = domain?.trim();
      final isEmpty = trimmed == null || trimmed.isEmpty;
      state = state.copyWith(customDomain: trimmed, clearDomain: isEmpty, isSaving: false);
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
    }
  }
}
