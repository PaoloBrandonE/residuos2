import { useCallback, useEffect, useMemo, useState } from 'react';
import { useLocation } from 'react-router-dom';
import RootLayout from '../../layouts/RootLayout';
import RootHeader from '../../components/root/RootHeader';
import { usuariosService, type UsuarioAdminModel, ROLES_VALIDOS } from '../../services/usuariosService';
import './gestion-usuarios.css';

const PAGE_SIZE = 10;

interface Toast { mensaje: string; color: string }
interface Confirm { titulo: string; texto: string; accion: () => void; danger?: boolean }

export default function GestionUsuariosPage() {
  const location = useLocation();
  const [usuarios, setUsuarios] = useState<UsuarioAdminModel[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busqueda, setBusqueda] = useState('');
  const [filtroRol, setFiltroRol] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('');
  const [pagina, setPagina] = useState(1);
  const [toast, setToast] = useState<Toast | null>(null);
  const [confirm, setConfirm] = useState<Confirm | null>(null);
  const [detalle, setDetalle] = useState<UsuarioAdminModel | null>(null);
  const [editando, setEditando] = useState<UsuarioAdminModel | null>(null);
  const [rolSel, setRolSel] = useState('');
  const [guardando, setGuardando] = useState(false);

  const mostrarToast = useCallback((m: string, c: string) => {
    setToast({ mensaje: m, color: c });
    window.setTimeout(() => setToast(null), 3000);
  }, []);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const r = await usuariosService.listarUsers();
    if (r.error) { setError(r.error); setUsuarios([]); } else setUsuarios(r.usuarios);
    setCargando(false);
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const filtrados = useMemo(() => {
    let l = usuarios;
    const q = busqueda.trim().toLowerCase();
    if (q) l = l.filter((u) => u.nombre.toLowerCase().includes(q) || u.email.toLowerCase().includes(q));
    if (filtroRol) l = l.filter((u) => u.rol === filtroRol);
    if (filtroEstado === 'activo') l = l.filter((u) => u.activo);
    if (filtroEstado === 'inactivo') l = l.filter((u) => !u.activo);
    return l;
  }, [usuarios, busqueda, filtroRol, filtroEstado]);

  const totalPag = Math.max(1, Math.ceil(filtrados.length / PAGE_SIZE));
  const pag = Math.min(pagina, totalPag);
  const actual = useMemo(() => filtrados.slice((pag - 1) * PAGE_SIZE, pag * PAGE_SIZE), [filtrados, pag]);

  useEffect(() => { setPagina(1); }, [busqueda, filtroRol, filtroEstado]);

  const toggleEstado = useCallback(async (u: UsuarioAdminModel, activo: boolean) => {
    setConfirm(null);
    setGuardando(true);
    const r = await usuariosService.cambiarEstado(u.id, activo);
    setGuardando(false);
    if (r.error) { mostrarToast('Error: ' + r.error, '#DC2626'); return; }
    if (r.usuario) {
      setUsuarios((prev) => prev.map((x) => (x.id === r.usuario!.id ? r.usuario! : x)));
      mostrarToast(activo ? 'Usuario activado' : 'Usuario desactivado', activo ? '#16A34A' : '#F59E0B');
    }
  }, [mostrarToast]);

  const guardarRol = useCallback(async () => {
    if (!editando || !rolSel) return;
    setGuardando(true);
    const r = await usuariosService.cambiarRol(editando.id, rolSel);
    setGuardando(false);
    if (r.error) { mostrarToast('Error: ' + r.error, '#DC2626'); return; }
    if (r.usuario) {
      setUsuarios((prev) => prev.map((x) => (x.id === r.usuario!.id ? r.usuario! : x)));
      mostrarToast('Rol actualizado correctamente', '#16A34A');
      setEditando(null);
    }
  }, [editando, rolSel, mostrarToast]);

  const ini = (n: string) => (n ? n[0].toUpperCase() : 'U');

  const filasSkeleton = Array.from({ length: 5 }, (_, i) => (
    <tr key={`sk${i}`} className="gest-skel">
      <td><div className="gest-skel-bar" style={{ width: '60%' }} /></td>
      <td><div className="gest-skel-bar" style={{ width: '40%' }} /></td>
      <td><div className="gest-skel-bar" style={{ width: '30%' }} /></td>
      <td><div className="gest-skel-bar" style={{ width: '50%' }} /></td>
    </tr>
  ));

  const filasDatos = actual.map((u) => (
    <tr key={u.id}>
      <td>
        <div className="gest-usuario">
          <div className="gest-avatar">{u.avatarUrl ? <img src={u.avatarUrl} alt="" /> : <span>{ini(u.nombre)}</span>}</div>
          <div style={{ minWidth: 0 }}>
            <div className="gest-nombre">{u.nombre || 'Sin nombre'}</div>
            <div className="gest-email">{u.email}</div>
          </div>
        </div>
      </td>
      <td><span className="gest-badge gest-badge-rol">{u.rol}</span></td>
      <td><span className={`gest-badge ${u.activo ? 'gest-badge-ok' : 'gest-badge-off'}`}>{u.activo ? 'Activo' : 'Inactivo'}</span></td>
      <td>
        <div className="gest-acciones">
          <button className="gest-btn gest-btn-ver" onClick={() => setDetalle(u)}>Ver</button>
          <button className="gest-btn gest-btn-edit" onClick={() => { setEditando(u); setRolSel(u.rol); }}>Rol</button>
          {u.activo ? (
            <button className="gest-btn gest-btn-off" disabled={guardando} onClick={() => setConfirm({ titulo: 'Desactivar usuario', texto: `¿Seguro que deseas desactivar a ${u.nombre || u.email}?`, accion: () => toggleEstado(u, false), danger: true })}>Desactivar</button>
          ) : (
            <button className="gest-btn gest-btn-on" disabled={guardando} onClick={() => setConfirm({ titulo: 'Activar usuario', texto: `¿Seguro que deseas activar a ${u.nombre || u.email}?`, accion: () => toggleEstado(u, true) })}>Activar</button>
          )}
        </div>
      </td>
    </tr>
  ));

  const botonesPag = Array.from({ length: Math.min(totalPag, 5) }, (_, i) => {
    const desde = Math.max(1, Math.min(pag - 2, totalPag - 4));
    const n = desde + i;
    if (n > totalPag) return null;
    return <button key={n} className={`gest-pag-btn ${n === pag ? 'gest-pag-activa' : ''}`} onClick={() => setPagina(n)}>{n}</button>;
  });

  return (
    <RootLayout activo={location.pathname}>
      <RootHeader titulo="Gestión de Usuarios" />

      {error && <div className="dash-error-banner">⚠️ {error}</div>}

      <div className="gest-filtros">
        <input className="gest-input" placeholder="Buscar por nombre o email…" value={busqueda} onChange={(e) => setBusqueda(e.target.value)} />
        <select className="gest-select" value={filtroRol} onChange={(e) => setFiltroRol(e.target.value)}>
          <option value="">Todos los roles</option>
          {ROLES_VALIDOS.map((r) => <option key={r} value={r}>{r}</option>)}
        </select>
        <select className="gest-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
          <option value="">Todos los estados</option>
          <option value="activo">Activos</option>
          <option value="inactivo">Inactivos</option>
        </select>
      </div>

      <div className="gest-tabla-wrap">
        <table className="gest-tabla">
          <thead>
            <tr><th>Usuario</th><th>Rol</th><th>Estado</th><th>Acciones</th></tr>
          </thead>
          <tbody>
            {cargando ? filasSkeleton : actual.length === 0 ? (
              <tr>
                <td colSpan={4}>
                  <div className="gest-vacio">
                    {busqueda || filtroRol || filtroEstado ? 'No se encontraron usuarios con los filtros aplicados.' : 'No hay usuarios registrados.'}
                  </div>
                </td>
              </tr>
            ) : filasDatos}
          </tbody>
        </table>
      </div>

      {!cargando && filtrados.length > 0 && (
        <div className="gest-paginacion">
          <span className="gest-pag-info">Mostrando {actual.length} de {filtrados.length} usuarios · Página {pag} de {totalPag}</span>
          <div className="gest-pag-botones">
            <button className="gest-pag-btn" disabled={pag <= 1} onClick={() => setPagina(pag - 1)}>← Anterior</button>
            {botonesPag}
            <button className="gest-pag-btn" disabled={pag >= totalPag} onClick={() => setPagina(pag + 1)}>Siguiente →</button>
          </div>
        </div>
      )}

      {detalle && (
        <div className="gest-modal-overlay" onClick={() => setDetalle(null)}>
          <div className="gest-modal" onClick={(e) => e.stopPropagation()}>
            <div className="gest-modal-titulo">Detalle del usuario</div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 14, marginBottom: 14 }}>
              <div className="gest-avatar" style={{ width: 56, height: 56, fontSize: 20 }}>
                {detalle.avatarUrl ? <img src={detalle.avatarUrl} alt="" /> : <span>{ini(detalle.nombre)}</span>}
              </div>
              <div>
                <div className="gest-nombre" style={{ fontSize: 15 }}>{detalle.nombre || 'Sin nombre'}</div>
                <div className="gest-email">{detalle.email}</div>
              </div>
            </div>
            <div style={{ display: 'grid', gap: 6, fontSize: 13, marginBottom: 18 }}>
              <div><span style={{ color: 'rgba(255,255,255,0.4)' }}>Rol: </span><span className="gest-badge gest-badge-rol">{detalle.rol}</span></div>
              <div><span style={{ color: 'rgba(255,255,255,0.4)' }}>Estado: </span><span className={`gest-badge ${detalle.activo ? 'gest-badge-ok' : 'gest-badge-off'}`}>{detalle.activo ? 'Activo' : 'Inactivo'}</span></div>
              <div><span style={{ color: 'rgba(255,255,255,0.4)' }}>ID: </span>{detalle.id}</div>
              <div><span style={{ color: 'rgba(255,255,255,0.4)' }}>Último login: </span>{detalle.ultimoLogin ? new Date(detalle.ultimoLogin).toLocaleString() : 'Nunca'}</div>
            </div>
            <div className="gest-modal-acciones">
              <button className="gest-modal-btn gest-modal-cancel" onClick={() => setDetalle(null)}>Cerrar</button>
            </div>
          </div>
        </div>
      )}

      {editando && (
        <div className="gest-modal-overlay" onClick={() => setEditando(null)}>
          <div className="gest-modal" onClick={(e) => e.stopPropagation()}>
            <div className="gest-modal-titulo">Cambiar rol</div>
            <div className="gest-modal-texto">Cambiando el rol de <strong>{editando.nombre || editando.email}</strong></div>
            <select className="gest-modal-input" value={rolSel} onChange={(e) => setRolSel(e.target.value)}>
              {ROLES_VALIDOS.map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
            <div className="gest-modal-acciones">
              <button className="gest-modal-btn gest-modal-cancel" onClick={() => setEditando(null)}>Cancelar</button>
              <button className="gest-modal-btn gest-modal-ok" disabled={guardando} onClick={guardarRol}>{guardando ? 'Guardando…' : 'Guardar rol'}</button>
            </div>
          </div>
        </div>
      )}

      {confirm && (
        <div className="gest-modal-overlay" onClick={() => setConfirm(null)}>
          <div className="gest-modal" onClick={(e) => e.stopPropagation()}>
            <div className="gest-modal-titulo">{confirm.titulo}</div>
            <div className="gest-modal-texto">{confirm.texto}</div>
            <div className="gest-modal-acciones">
              <button className="gest-modal-btn gest-modal-cancel" onClick={() => setConfirm(null)}>Cancelar</button>
              <button className={`gest-modal-btn ${confirm.danger ? 'gest-modal-danger' : 'gest-modal-ok'}`} onClick={confirm.accion}>Confirmar</button>
            </div>
          </div>
        </div>
      )}

      {toast && <div className="gest-toast" style={{ background: toast.color }}>{toast.mensaje}</div>}
    </RootLayout>
  );
}