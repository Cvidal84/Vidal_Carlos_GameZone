import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

/// Cliente HTTP que corta cualquier petición que tarde más de 15 segundos.
/// Sin esto, si no hay red el programa se quedaría esperando sin fin.
class _ClienteConTiempoLimite extends http.BaseClient {
  final http.Client _interno = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _interno.send(request).timeout(const Duration(seconds: 15));

  @override
  void close() => _interno.close();
}

class Conexion {
  static SupabaseClient? _cliente;
  static SupabaseClient get cliente {
    if (_cliente == null) {
      final env = DotEnv()..load();
      final url = env['SUPABASE_URL'];
      final clave = env['SUPABASE_ANON_KEY'];
      if (url == null || clave == null) {
        throw Exception('Faltan SUPABASE_URL o SUPABASE_ANON_KEY en el .env');
      }
      _cliente = SupabaseClient(
        url,
        clave,
        httpClient: _ClienteConTiempoLimite(),
      );
    }
    return _cliente!;
  }

  /// Cierra la conexión. Hay que llamarla al terminar el programa:
  /// si no, el cliente de Supabase mantiene recursos abiertos y el
  /// programa se queda "colgado" sin volver a la Terminal.
  static Future<void> cerrar() async {
    await _cliente?.dispose();
    _cliente = null;
  }
}
