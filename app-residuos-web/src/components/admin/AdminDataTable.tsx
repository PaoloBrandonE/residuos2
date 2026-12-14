import { useEffect, useMemo, useState } from 'react';
import type { ReactNode } from 'react';

/**
 * Tabla de datos reutilizable para los módulos del Administrador Municipal.
 *
 * Proporciona:
 *   - Tabla responsive
 *   - Búsqueda
 *   - Filtros opcionales
 *   - Paginación (10 por página)
 *   - Estados vacíos
 *   - Loading (skeleton)
 *   - Error state
 *
 * Uso:
 *   <AdminDataTable
 *     titulo="Reportes Administrativos"
 *     columnas={['Título', 'Zona', 'Estado', 'Fecha', 'Acciones']}
 *     filas={reportes}
 *     renderFila={(r) => [<span>{r.titulo}</span>, ...] }
 *     cargando={cargando}
 *     error={error}
 *     mensajeVacio="No hay reportes registrados"
 *     mensajeVacioFiltrado="No hay reportes con los filtros actuales"
 *     filtros={(ops) => <select>...opciones...</select>}
 *     buscar={(item, q) => item.titulo.toLowerCase().includes(q)}
 *     onRefrescar={cargar}
 *   />
 */

const POR_PAGINA = 10;

interface AdminDataTableProps<T> {
  /** Título del módulo */
  titulo?: string;
  /** Columnas de la tabla */
  columnas: string[];
  /** Fila de datos actual (paginada y filtrada se aplica internamente) */
  data: T[];
  /** Función que renderiza una fila como array de celdas */
  renderFila: (item: T) => ReactNode[];
  /** Función de búsqueda: devuelve true si el item coincide con el texto */
  buscar: (item: T, query: string) => boolean;
  /** Estado de carga */
  cargando?: boolean;
  /** Estado de error */
  error?: string | null;
  /** Mensaje cuando no hay datos */
  mensajeVacio?: string;
  /** Mensaje cuando hay búsqueda/filtros pero no hay coincidencias */
  mensajeVacioFiltrado?: string;
  /** Controles de filtro (selects, chips, etc.) que se renderizan junto a la búsqueda */
  filtros?: (setFiltroActivo: () => void) => ReactNode;
  /** Callback para refrescar */
  onRefrescar?: () => void;
  /** Texto del placeholder de búsqueda */
  placeholderBusqueda?: string;
  /** Color de acento para botones de paginación (default #0EA5E9) */
  colorAcento?: string;
}

export default function AdminDataTable<T>({
  titulo,
  columnas,
  data,
  renderFila,
  buscar,
  cargando = false,
  error = null,
  mensajeVacio = 'No hay registros',
  mensajeVacioFiltrado = 'No hay resultados con los filtros actuales',
  filtros,
  onRefrescar,
  placeholderBusqueda = '🔍 Buscar…',
  colorAcento = '#0EA5E9',
}: AdminDataTableProps<T>) {
  const [busqueda, setBusqueda] = useState('');
  const [pagina, setPagina] = useState(1);
  const [filtroActivo, setFiltroActivo] = useState(false);

  // Reiniciar página cuando cambian los datos filtrados (búsqueda/filtros)
  const filtradas = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    const l = q ? data.filter((item) => buscar(item, q)) : data;
    // Si hay filtros externos, ellos controlan data (ya filtrado)
    return l;
  }, [data, busqueda, buscar]);

  useEffect(() => {
    setPagina(1);
  }, [busqueda, filtroActivo]);

  const totalPag = Math.max(1, Math.ceil(filtradas.length / POR_PAGINA));
  const pag = Math.min(pagina, totalPag);
  const actual = filtradas.slice((pag - 1) * POR_PAGINA, pag * POR_PAGINA);

  const hayFiltros = busqueda.trim().length > 0 || filtroActivo;
  const vacio = filtradas.length === 0;

  // Skeleton de carga
  const filasSkeleton = Array.from({ length: 5 }, (_, i) => (
    <tr key={`sk${i}`}>
      {columnas.map((_, j) => (
        <td key={j}>
          <div style={{ height: 14, borderRadius: 4, background: 'rgba(255,255,255,0.08)', width: `${70 - (j * 10)}%` }} />
        </td>
      ))}
    </tr>
  ));

  const botonesPag = Array.from({ length: Math.min(totalPag, 5) }, (_, i) => {
    const desde = Math.max(1, Math.min(pag - 2, totalPag - 4));
    const n = desde + i;
    if (n > totalPag) return null;
    return (
      <button
        key={n}
        className="dat-pag-btn"
        style={n === pag ? { background: `${colorAcento}33`, borderColor: colorAcento, color: colorAcento } : undefined}
        onClick={() => setPagina(n)}
      >
        {n}
      </button>
    );
  });

  return (
    <div>
      {titulo && (
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 14 }}>
          <h2 style={{ fontSize: 16, fontWeight: 700, color: '#fff', margin: 0 }}>{titulo}</h2>
          <div style={{ flex: 1 }} />
          {onRefrescar && (
            <button
              className="dat-refresh-btn"
              onClick={cargando ? undefined : onRefrescar}
              disabled={cargando}
              title="Actualizar"
            >
              {cargando ? '⏳' : '🔄'}
            </button>
          )}
        </div>
      )}

      {/* Controles: búsqueda + filtros */}
      <div className="dat-controls">
        <input
          className="dat-input"
          placeholder={placeholderBusqueda}
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
        {filtros && filtros(() => setFiltroActivo(true))}
      </div>

      {/* Error */}
      {error && <div className="dash-error-banner">⚠️ {error}</div>}

      {/* Tabla */}
      <div className="dat-tabla-wrap">
        <table className="dat-tabla">
          <thead>
            <tr>
              {columnas.map((c, i) => (
                <th key={i}>{c}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              filasSkeleton
            ) : vacio ? (
              <tr>
                <td colSpan={columnas.length}>
                  <div className="dat-vacio">
                    <div className="dat-vacio-icono">{hayFiltros ? '🔍' : '📭'}</div>
                    <div className="dat-vacio-titulo">
                      {hayFiltros ? mensajeVacioFiltrado : mensajeVacio}
                    </div>
                  </div>
                </td>
              </tr>
            ) : (
              actual.map((item, idx) => (
                <tr key={idx}>{renderFila(item)}</tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* Paginación */}
      {!cargando && filtradas.length > 0 && (
        <div className="dat-paginacion">
          <span className="dat-pag-info">
            Mostrando {actual.length} de {filtradas.length} registros · Página {pag} de {totalPag}
          </span>
          <div className="dat-pag-botones">
            <button className="dat-pag-btn" disabled={pag <= 1} onClick={() => setPagina(Math.max(1, pag - 1))}>
              ← Anterior
            </button>
            {botonesPag}
            <button className="dat-pag-btn" disabled={pag >= totalPag} onClick={() => setPagina(Math.min(totalPag, pag + 1))}>
              Siguiente →
            </button>
          </div>
        </div>
      )}
    </div>
  );
}