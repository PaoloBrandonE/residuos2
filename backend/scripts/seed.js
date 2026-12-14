/**
 * Crea un usuario de prueba en la tabla users.
 * Uso: npm run seed
 *
 * Requiere SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY en .env
 */
import dotenv from 'dotenv';
import { getSupabase } from '../src/config/supabase.js';
import { hashPassword } from '../src/utils/password.js';

dotenv.config();

const TEST_USER = {
  email: process.env.SEED_EMAIL,
  password: process.env.SEED_PASSWORD,
  nombre: 'Root',
  rol: 'Root',
};

async function seed() {
  const supabase = getSupabase();

  const { data: existing } = await supabase
    .from('users')
    .select('id, email')
    .eq('email', TEST_USER.email)
    .maybeSingle();

  if (existing) {
    console.log(`Usuario de prueba ya existe: [reservado]`);
    return;
  }

  const passwordHash = await hashPassword(TEST_USER.password);

  // Obtener rol_id para "Root"
  const { data: roleData, error: roleError } = await supabase
    .from('roles')
    .select('id_rol')
    .eq('nombre', TEST_USER.rol)
    .maybeSingle();

  if (roleError) {
    console.error('Error al obtener rol:', roleError);
    process.exit(1);
  }
  if (!roleData) {
    console.error(`El rol "${TEST_USER.rol}" no existe en la tabla roles.`);
    console.error('Ejecuta primero: INSERT INTO roles (nombre) VALUES');
    console.error("  ('Root'), ('Administrador Municipalidad'), ('Recolector'), ('Ciudadano');");
    process.exit(1);
  }

  const { data, error } = await supabase
    .from('users')
    .insert({
      email: TEST_USER.email,
      password_hash: passwordHash,
      rol_id: roleData.id_rol,
      activo: true,
    })
    .select()
    .single();

  if (error) {
    console.error('Error al crear usuario de prueba:', error);
    process.exit(1);
  }

  // Crear perfil_usuario
  const { error: profileError } = await supabase
    .from('perfil_usuario')
    .insert({
      nombre: TEST_USER.nombre,
      user_id: data.id,
      estado: true,
      fecha_registro: new Date().toISOString(),
    });

  if (profileError) {
    console.error('Error al crear perfil:', profileError);
    process.exit(1);
  }

  console.log(`✅ Usuario de prueba creado: [reservado] (rol: ${TEST_USER.rol})`);
}

seed().catch((err) => {
  console.error('Error inesperado:', err);
  process.exit(1);
});