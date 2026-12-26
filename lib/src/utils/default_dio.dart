import 'dart:convert';
import 'dart:io' show HttpClient, SecurityContext;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:openfuelfr/src/constant/sectigo_root_r46.dart';

/// The platform's trusted roots, plus the one the price feed relies on.
///
/// Certificates are still fully verified: this only adds a root that older
/// devices are missing.
SecurityContext createSecurityContext() =>
    SecurityContext(withTrustedRoots: true)..setTrustedCertificatesBytes(ascii.encode(sectigoRootR46));

/// The client used when the caller does not bring their own.
Dio createDefaultDio() => Dio()
  ..httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () => HttpClient(context: createSecurityContext()),
  );
