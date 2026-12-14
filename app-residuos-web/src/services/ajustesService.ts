export interface Prefs { push: boolean; email: boolean; sonido: boolean; tamano: number; idioma: string; }

const C = { push: 'ajustes_push', email: 'ajustes_email', sonido: 'ajustes_sonido', tamano: 'ajustes_tamano_texto', idioma: 'ajustes_idioma' } as const;

export const ajustesService = {
  cargar(): Prefs {
    const l = localStorage;
    return {
      push: l.getItem(C.push) === null ? true : l.getItem(C.push) === 'true',
      email: l.getItem(C.email) === null ? false : l.getItem(C.email) === 'true',
      sonido: l.getItem(C.sonido) === null ? true : l.getItem(C.sonido) === 'true',
      tamano: l.getItem(C.tamano) !== null ? Number(l.getItem(C.tamano)) : 1,
      idioma: l.getItem(C.idioma) ?? 'Español',
    };
  },
  setPush(v: boolean) { localStorage.setItem(C.push, String(v)); },
  setEmail(v: boolean) { localStorage.setItem(C.email, String(v)); },
  setSonido(v: boolean) { localStorage.setItem(C.sonido, String(v)); },
  setTamano(v: number) { localStorage.setItem(C.tamano, String(v)); },
  setIdioma(v: string) { localStorage.setItem(C.idioma, v); },
};