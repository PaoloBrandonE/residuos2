# Configuración local de App_Residuos

La copia conserva la estructura de la revisión af50be1. No contiene credenciales ni el historial de origen. Las plantillas solo indican los nombres de las variables. Sustituye los ejemplos en copias locales y reinicia los procesos tras los cambios.

## Servidor
Copia backend/.env.example en backend/.env. Configura el proyecto y los buckets de Supabase, la clave de servicio, JWT_SECRET, los orígenes CORS y TELEGRAM_WEBHOOK_URL. Define SEED_EMAIL y SEED_PASSWORD únicamente para preparar usuarios de prueba. Guarda el archivo JSON de la cuenta de servicio en backend/firebase-service-account.json o configura FIREBASE_SERVICE_ACCOUNT_PATH. La ruta relativa se resuelve desde backend. La copia histórica de App_Residuos-main/backend usa su propia plantilla y variables JWT independientes.

## Aplicaciones
- Flutter usa una copia de .env.example en .env con los valores públicos de API_BASE_URL, SUPABASE_URL, SUPABASE_ANON_KEY y los campos FIREBASE de cada plataforma. Ejecuta \`flutter run --dart-define-from-file=.env\`. Las constantes de compilación pueden leerse en el cliente. No uses claves de servidor en esta plantilla.
- Para Android, instala localmente android/app/google-services.json desde tu proyecto Firebase y exporta MAPS_API_KEY en el entorno del proceso de Gradle. Si usas FlutterFire CLI, restaura firebase.json localmente y conserva el archivo lib/firebase_options.dart parametrizado.
- En app-residuos-web copia .env.example en .env y configura VITE_API_BASE_URL. El valor por defecto de ambas aplicaciones es localhost en el puerto 8080. En dispositivos utiliza una dirección accesible para ellos.
- Los scripts de database leen SUPABASE_URL y SUPABASE_KEY del entorno del proceso. Usa una clave pública de pruebas. Para tool/test_supabase.dart y tool/test_database_connection.dart pasa SUPABASE_URL y SUPABASE_ANON_KEY como definiciones de Dart.

## Evidencia de pruebas
La propuesta actual está en docs/ISTQB/Plan_ISTQB_App_Residuos.docx. Se conservan también los borradores previos. Para repetir los ensayos desde la raíz con Node.js 22.20.0 ejecuta \`node --experimental-test-module-mocks docs/ISTQB/probe.mjs\`. El archivo evidencia.jsonl contiene la salida de referencia con datos simulados. Los dobles sustituyen el acceso a Supabase y la evaluación de geocercas. Los resultados no verifican la configuración real de servicios externos.
