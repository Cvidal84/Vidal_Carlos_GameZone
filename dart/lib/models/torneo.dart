import 'package:gamezone/models/entidad.dart';
import 'package:gamezone/utils/validacion_exception.dart';

/// Un torneo de videojuegos. Corresponde a la tabla `torneos`.
class Torneo extends Entidad {
  @override
  final int? id;
  String nombre;
  String videojuego;
  DateTime fechaInicio;
  DateTime fechaFin;
  int aforoMaximo;
  double cuota;

  /// Solo puede valer: 'abierto', 'en curso' o 'finalizado'.
  String estado;

  Torneo({
    this.id,
    required this.nombre,
    required this.videojuego,
    required this.fechaInicio,
    required this.fechaFin,
    required this.aforoMaximo,
    this.cuota = 0,
    this.estado = 'abierto',
  }) {
    // Las mismas reglas que tiene la base de datos (RN3), comprobadas
    // antes de enviar nada: así el usuario recibe un mensaje claro.
    if (fechaFin.isBefore(fechaInicio)) {
      throw ValidacionException(
        'La fecha de fin no puede ser anterior a la de inicio',
      );
    }
    if (aforoMaximo <= 0) {
      throw ValidacionException('El aforo máximo debe ser mayor que 0');
    }
    if (cuota < 0) {
      throw ValidacionException('La cuota no puede ser negativa');
    }
    if (!['abierto', 'en curso', 'finalizado'].contains(estado)) {
      throw ValidacionException('Estado no válido: $estado');
    }
  }

  /// De Supabase a Dart.
  /// `cuota` llega como número (a veces entero, a veces decimal), por eso
  /// se lee como `num` y se convierte a double.
  factory Torneo.fromMap(Map<String, dynamic> m) => Torneo(
    id: m['id'] as int,
    nombre: m['nombre'] as String,
    videojuego: m['videojuego'] as String,
    fechaInicio: DateTime.parse(m['fecha_inicio'] as String),
    fechaFin: DateTime.parse(m['fecha_fin'] as String),
    aforoMaximo: m['aforo_maximo'] as int,
    cuota: (m['cuota'] as num).toDouble(),
    estado: m['estado'] as String,
  );

  @override
  String get tabla => 'torneos';

  /// De Dart a Supabase. Las fechas se envían como 'AAAA-MM-DD'.
  @override
  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'videojuego': videojuego,
    'fecha_inicio': _soloFecha(fechaInicio),
    'fecha_fin': _soloFecha(fechaFin),
    'aforo_maximo': aforoMaximo,
    'cuota': cuota,
    'estado': estado,
  };

  /// Quita la hora: '2026-12-15T00:00:00.000' -> '2026-12-15'.
  static String _soloFecha(DateTime f) => f.toIso8601String().substring(0, 10);

  @override
  String resumen() => '$nombre ($videojuego) - $estado';
}
