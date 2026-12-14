/** Utilidades compartidas de formato y colores por estado */

export function colorEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso': return '#0EA5E9';
    case 'Resuelto': return '#10B981';
    case 'Rechazado': return '#EF4444';
    default: return '#F59E0B';
  }
}

export function bgEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso': return 'rgba(14, 165, 233, 0.15)';
    case 'Resuelto': return 'rgba(16, 185, 129, 0.15)';
    case 'Rechazado': return 'rgba(239, 68, 68, 0.15)';
    default: return 'rgba(245, 158, 11, 0.15)';
  }
}

export function formatoFecha(fechaStr?: string | null): string {
  if (!fechaStr) return '—';
  try {
    const f = new Date(fechaStr);
    if (Number.isNaN(f.getTime())) return '—';
    return f.toLocaleDateString('es-PE', { day: '2-digit', month: '2-digit', year: 'numeric' });
  } catch { return '—'; }
}

/** "Ahora", "Hace X min/h/d" o fecha dd/mm/aa */
export function tiempoRelativo(fechaStr?: string | null): string {
  if (!fechaStr) return '';
  try {
    const f = new Date(fechaStr);
    if (Number.isNaN(f.getTime())) return '';
    const diff = Date.now() - f.getTime();
    const seg = Math.floor(diff / 1000);
    if (seg < 60) return 'Ahora';
    const min = Math.floor(seg / 60);
    if (min < 60) return `Hace ${min} min`;
    const h = Math.floor(min / 60);
    if (h < 24) return `Hace ${h} h`;
    const d = Math.floor(h / 24);
    if (d < 7) return `Hace ${d} d`;
    return formatoFecha(fechaStr);
  } catch { return ''; }
}

/** Extrae HH:mm de "HH:mm:ss" */
export function formatoHora(h?: string): string {
  if (!h) return '—';
  return h.split(':').slice(0, 2).join(':');
}

/** Mapeo de zonas oficiales */
export function nombreZona(idZona?: number | null): string {
  const zonas: Record<number, string> = { 1: 'Cusco', 2: 'Santiago', 3: 'Wanchaq', 4: 'San Sebastián', 5: 'San Jerónimo', 6: 'Saylla' };
  return idZona != null ? (zonas[idZona] ?? `Zona ${idZona}`) : 'No asignado';
}