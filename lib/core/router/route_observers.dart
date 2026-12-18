import 'package:flutter/material.dart';

/// Observador compartilhado para [RouteAware] (ex.: refresh ao voltar para uma tela).
final appRouteObserver = RouteObserver<ModalRoute<void>>();