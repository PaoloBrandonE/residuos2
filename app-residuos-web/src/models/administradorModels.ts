export interface AdministradorModel {
  id: string;
  nombre: string;
  email: string;
  telefono: string | null;
  rol: string;
  rolId: number | null;
  activo: boolean;
  avatarUrl: string | null;
  idMunicipalidad: string | null;
  municipalidadNombre: string | null;
  fechaRegistro: string | null;
  ultimoLogin: string | null;
}

export interface AdministradorCrearModel {
  nombre: string;
  email: string;
  password: string;
  telefono?: string;
  rol: string;
  idMunicipalidad?: string | null;
}

export interface AdministradorEditarModel {
  nombre?: string;
  telefono?: string;
  rol?: string;
  idMunicipalidad?: string | null;
}