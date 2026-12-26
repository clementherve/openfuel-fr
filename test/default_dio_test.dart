import 'dart:convert';
import 'dart:io';

import 'package:dio/io.dart';
import 'package:openfuelfr/src/constant/sectigo_root_r46.dart';
import 'package:openfuelfr/src/utils/default_dio.dart';
import 'package:test/test.dart';

void main() {
  test('the bundled root is a certificate the TLS stack accepts', () {
    final SecurityContext context = SecurityContext(withTrustedRoots: false);
    expect(() => context.setTrustedCertificatesBytes(ascii.encode(sectigoRootR46)), returnsNormally);
  });

  test('the default client is built with the extra root', () {
    final IOHttpClientAdapter adapter = createDefaultDio().httpClientAdapter as IOHttpClientAdapter;
    final HttpClient client = adapter.createHttpClient!();
    addTearDown(client.close);
    // verification must stay on
    expect(adapter.validateCertificate, isNull);
  });

  test('a certificate from an unknown issuer is still rejected', () async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChain('test/fixture/self_signed_cert.pem')
        ..usePrivateKey('test/fixture/self_signed_key.pem'),
    );
    addTearDown(() => server.close(force: true));
    server.listen((request) => request.response.close(), onError: (_) {});

    final HttpClient client = HttpClient(context: createSecurityContext());
    addTearDown(() => client.close(force: true));
    await expectLater(
      client.getUrl(Uri.parse('https://localhost:${server.port}/')),
      throwsA(isA<HandshakeException>()),
    );
  });
}
