export interface MunicipalidadModel {
  id: string;
  nombre: string;
  ruc: string | null;
  direccion: string | null;
  telefono: string | null;
  email: string | null;
  activo: boolean;
  idZona: number | null;
  zonaNombre: string | null;
  fechaRegistro: string | null;
}

export interface MunicipalidadCrearModel {
  nombre: string;
  ruc?: string;
  direccion?: string;
  telefono?: string;
  email?: string;
  idZona?: number | null;
}

export interface MunicipalidadEditarModel {
  nombre?: string;
  ruc?: string;
  direccion?: string;
  telefono?: string;
  email?: string;
  idZona?: number | null;
}