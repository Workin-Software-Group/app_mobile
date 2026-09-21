import '../models/provider_model.dart';

/// Session_id persistente por usuario para manter historico no searchIA.
String buildSearchIASessionId(String? userId, {required String scope}) {
  if (userId != null && userId.isNotEmpty) {
    return 'user-$userId-$scope';
  }
  return 'guest-$scope';
}

/// Prestadores sugeridos pela IA que ainda nao aparecem na lista REST.
List<ProviderModel> mergeAiSuggestedProviders({
  required List<ProviderModel> restResults,
  required List<ProviderModel> aiProviders,
}) {
  final restIds = restResults.map((provider) => provider.id).toSet();
  return aiProviders
      .where((provider) => !restIds.contains(provider.id))
      .toList(growable: false);
}
