/// Nombres que ve el jugador. El id `crazy` es la isla original.
abstract final class NombresMapa {
  static const crazy = 'crazy';
  static const defecto = crazy;

  static String de(String? id) => switch (id) {
        'tejados_lima' => 'Tejados de Lima',
        'bahia_bigote' => 'Bahía Bigote',
        crazy => 'Crazy',
        _ => 'Crazy',
      };
}
