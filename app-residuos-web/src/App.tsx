import { Suspense, lazy } from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider, useAuth } from './context/AuthContext';

// Auth
import LoginScreen from './screens/auth/LoginScreen';
import RegistroScreen from './screens/auth/RegistroScreen';

// Dashboard
import DashboardCiudadano from './screens/dashboard/DashboardCiudadano';

// Perfil
import PerfilCiudadano from './screens/perfil/PerfilCiudadano';

// Nuevo Reporte
import NuevoReporte from './screens/nuevo_reporte/NuevoReporte';

// Mis Reportes
import MisReportes from './screens/mis_reportes/MisReportes';
import DetalleReporte from './screens/mis_reportes/DetalleReporte';

// Horarios
import Horarios from './screens/horarios/Horarios';

// Notificaciones
import Notificaciones from './screens/notificaciones/Notificaciones';

// Ajustes
import Ajustes from './screens/ajustes/Ajustes';

// Módulo Root
import ProtectedRootRoute from './components/root/ProtectedRootRoute';
import RootDashboardPage from './pages/root/RootDashboardPage';
import RootPerfilPage from './pages/root/RootPerfilPage';
import UsersPage from './pages/root/UsersPage';
import GestionUsuariosPage from './pages/root/GestionUsuariosPage';
import MunicipalidadesPage from './pages/root/MunicipalidadesPage';
import AdministradoresPage from './pages/root/AdministradoresPage';

// Módulo Administrador Municipal (lazy loading)
import ProtectedAdminRoute from './components/admin/ProtectedAdminRoute';

const AdminDashboardPage = lazy(() => import('./pages/admin/AdminDashboardPage'));
const AdminMonitoreoPage = lazy(() => import('./pages/admin/AdminMonitoreoPage'));
const AdminSeguimientoPage = lazy(() => import('./pages/admin/AdminSeguimientoPage'));
const AdminEstadisticasPage = lazy(() => import('./pages/admin/AdminEstadisticasPage'));
const AdminPerfilPage = lazy(() => import('./pages/admin/AdminPerfilPage'));
const AdminNotificacionesPage = lazy(() => import('./pages/admin/AdminNotificacionesPage'));
const AdminAjustesPage = lazy(() => import('./pages/admin/AdminAjustesPage'));
const AdminReportesPage = lazy(() => import('./pages/admin/AdminReportesPage'));
const AdminRutasPage = lazy(() => import('./pages/admin/AdminRutasPage'));
const AdminUnidadesPage = lazy(() => import('./pages/admin/AdminUnidadesPage'));
const AdminHorariosPage = lazy(() => import('./pages/admin/AdminHorariosPage'));
const AdminMalosTrabajosPage = lazy(() => import('./pages/admin/AdminMalosTrabajosPage'));

import './pages/admin/modulos-admin.css';
import './index.css';

function RutaProtegida({ children }: { children: React.ReactNode }) {
  const { usuario, cargando } = useAuth();

  if (cargando) return null;
  if (!usuario) return <Navigate to="/login" replace />;

  if (usuario.rol === 'Administrador Municipalidad') {
    return <Navigate to="/admin" replace />;
  }

  return <>{children}</>;
}

function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          {/* Redirección */}
          <Route path="/" element={<Navigate to="/login" replace />} />

          {/* Auth */}
          <Route path="/login" element={<LoginScreen />} />
          <Route path="/registro" element={<RegistroScreen />} />

          {/* Dashboard */}
          <Route
            path="/home"
            element={
              <RutaProtegida>
                <DashboardCiudadano />
              </RutaProtegida>
            }
          />

          {/* Perfil */}
          <Route
            path="/perfil"
            element={
              <RutaProtegida>
                <PerfilCiudadano />
              </RutaProtegida>
            }
          />

          {/* Reportes */}
          <Route
            path="/nuevo-reporte"
            element={
              <RutaProtegida>
                <NuevoReporte />
              </RutaProtegida>
            }
          />
          <Route
            path="/mis-reportes"
            element={
              <RutaProtegida>
                <MisReportes />
              </RutaProtegida>
            }
          />
          <Route
            path="/mis-reportes/:id"
            element={
              <RutaProtegida>
                <DetalleReporte />
              </RutaProtegida>
            }
          />

          {/* Horarios */}
          <Route
            path="/horarios"
            element={
              <RutaProtegida>
                <Horarios />
              </RutaProtegida>
            }
          />

          {/* Notificaciones */}
          <Route
            path="/notificaciones"
            element={
              <RutaProtegida>
                <Notificaciones />
              </RutaProtegida>
            }
          />

          {/* Ajustes */}
          <Route
            path="/ajustes"
            element={
              <RutaProtegida>
                <Ajustes />
              </RutaProtegida>
            }
          />

          {/* Módulo Root */}
          <Route
            path="/root"
            element={
              <ProtectedRootRoute>
                <RootDashboardPage />
              </ProtectedRootRoute>
            }
          />
          <Route
            path="/root/municipalidades"
            element={
              <ProtectedRootRoute>
                <MunicipalidadesPage />
              </ProtectedRootRoute>
            }
          />
          <Route
            path="/root/administradores"
            element={
              <ProtectedRootRoute>
                <AdministradoresPage />
              </ProtectedRootRoute>
            }
          />
          <Route
            path="/root/usuarios"
            element={
              <ProtectedRootRoute>
                <UsersPage />
              </ProtectedRootRoute>
            }
          />
          <Route
            path="/root/usuarios/gestion"
            element={
              <ProtectedRootRoute>
                <GestionUsuariosPage />
              </ProtectedRootRoute>
            }
          />
          <Route
            path="/root/perfil"
            element={
              <ProtectedRootRoute>
                <RootPerfilPage />
              </ProtectedRootRoute>
            }
          />

          {/* Módulo Administrador Municipal */}
          <Route
            path="/admin"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando panel…
                    </div>
                  }
                >
                  <AdminDashboardPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/reportes"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando reportes…
                    </div>
                  }
                >
                  <AdminReportesPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/rutas"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando rutas…
                    </div>
                  }
                >
                  <AdminRutasPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/unidades"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando unidades…
                    </div>
                  }
                >
                  <AdminUnidadesPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/horarios"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando horarios…
                    </div>
                  }
                >
                  <AdminHorariosPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/malos-trabajos"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando malos trabajos…
                    </div>
                  }
                >
                  <AdminMalosTrabajosPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/monitoreo"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando monitoreo…
                    </div>
                  }
                >
                  <AdminMonitoreoPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/seguimiento"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando seguimiento…
                    </div>
                  }
                >
                  <AdminSeguimientoPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/estadisticas"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando estadísticas…
                    </div>
                  }
                >
                  <AdminEstadisticasPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/notificaciones"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando notificaciones…
                    </div>
                  }
                >
                  <AdminNotificacionesPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/perfil"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando perfil…
                    </div>
                  }
                >
                  <AdminPerfilPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />
          <Route
            path="/admin/ajustes"
            element={
              <ProtectedAdminRoute>
                <Suspense
                  fallback={
                    <div style={{ padding: 40, textAlign: 'center', color: '#fff' }}>
                      Cargando ajustes…
                    </div>
                  }
                >
                  <AdminAjustesPage />
                </Suspense>
              </ProtectedAdminRoute>
            }
          />

          <Route path="*" element={<Navigate to="/login" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}

export default App;