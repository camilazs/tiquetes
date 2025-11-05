class Ticket {
  final String id;
  final String userId;
  final String titulo;
  final String descripcion;
  final String? categoriaAi;
  final String? prioridadAi;
  final String? respuestaSugeridaAi;
  final String? respuestaCortaAi;
  final String? estado;

  const Ticket({
    required this.id,
    required this.userId,
    required this.titulo,
    required this.descripcion,
    this.categoriaAi,
    this.prioridadAi,
    this.respuestaSugeridaAi,
    this.respuestaCortaAi,
    this.estado,
  });

  factory Ticket.fromMap(Map<String, dynamic> map) {
    return Ticket(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      titulo: map['titulo'] as String? ?? '',
      descripcion: map['descripcion'] as String? ?? '',
      categoriaAi: map['categoria_ai'] as String?,
      prioridadAi: map['prioridad_ai'] as String?,
      respuestaSugeridaAi: map['respuesta_sugerida_ai'] as String?,
      respuestaCortaAi: map['respuesta_corta_ai'] as String?,
      estado: map['estado'] as String?,
    );
  }
}
