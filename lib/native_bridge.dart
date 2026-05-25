import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.example.sample_flutter/bearer_key');

  static const String defaultKeyLabel = 'sample-bearer-key';
  static const String defaultApplicationTag =
      'br.com.certisign.signtoken.bearerKey';

  /// Gera par RSA no keychain nativo e devolve a chave pública em PEM.
  static Future<String> generateBearerKey({
    String keyLabel = defaultKeyLabel,
    String applicationTag = defaultApplicationTag,
  }) async {
    final String? result = await _channel.invokeMethod<String>(
      'generateBearerKey',
      {
        'keyLabel': keyLabel,
        'applicationTag': applicationTag,
      },
    );
    return result ?? '';
  }
}
