<div align="center">

<img src="img/logo.png" alt="Logo de ShareBeat" width="220">

</div>

# Especificación de Requisitos Software (ERS)

**Módulo:** Proyecto Intermodular - 2º DAW

**Equipo de desarrollo:**
- Alejandro López Jiménez
- Laura Sierra Arrabal
- María Victoria Depaoli

**Repositorio:** https://github.com/vicky-dep/sharebeat

**Fecha de entrega:** 22 de noviembre de 2026

## 1. Introducción

### 1.1. Propósito

ShareBeat es una aplicación web gratuita para escuchar música de forma colaborativa en salas virtuales. Los usuarios registrados podrán gestionar su cuenta, crear salas, acceder mediante invitaciones, visualizar participantes, seleccionar canciones de YouTube y SoundCloud, colaborar en una cola compartida, votar canciones y escuchar música de forma sincronizada. La actualización de participantes, cola y eventos de reproducción utilizará WebSockets.

El MVP no contempla aplicaciones móviles nativas, almacenamiento o distribución propios de audio, recomendaciones mediante IA, chat de voz ni suscripciones de pago. La disponibilidad de contenido y las posibilidades de control y sincronización dependen de las condiciones y capacidades de las integraciones oficiales de YouTube y SoundCloud.

### 1.2. Perfiles y roles

| Rol | Descripción | Acciones permitidas |
|---|---|---|
| Visitante | Persona sin sesión iniciada. | Registrarse e iniciar sesión. |
| Usuario registrado | Persona autenticada. | Gestionar su cuenta, crear y acceder a salas y participar en sesiones musicales. |
| Administrador de sala | Usuario registrado creador de una sala. | Todas las acciones de participante y configuración de privacidad de su sala. |

El administrador de sala es un rol asociado a una sala concreta; no se define un administrador global para el MVP. Para utilizar las funcionalidades colaborativas es obligatorio disponer de una cuenta.

### 1.3. Restricciones tecnológicas

- **Frontend:** Angular 20, interfaz web adaptable a diferentes tamaños de pantalla.
- **Backend:** Java 21 y Spring Boot 3.5.
- **Persistencia:** MySQL 8.4.
- **Comunicación en tiempo real:** WebSockets.
- **Entorno:** Docker y Docker Compose.
- **Música:** YouTube y SoundCloud mediante reproductores e integraciones oficiales, sin alojar archivos de audio.

## 2. Requisitos funcionales

### 2.1. Autenticación y gestión de usuarios

#### RF-01. Registro de usuarios

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** El sistema permitirá crear una cuenta mediante correo electrónico y contraseña.
- **Entradas:** Correo electrónico y contraseña.
- **Reglas de negocio:**
  1. Ambos campos serán obligatorios.
  2. El correo tendrá un formato válido y no podrá estar registrado previamente.
  3. La contraseña cumplirá las condiciones de seguridad definidas por la aplicación.
  4. La contraseña se almacenará mediante un hash seguro, nunca en texto plano.
- **Salidas esperadas:** Confirmación del registro o mensaje de error que identifique la validación incumplida.

#### RF-02. Inicio de sesión

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** El sistema autenticará a usuarios registrados para acceder a las funcionalidades protegidas.
- **Entradas:** Correo electrónico y contraseña.
- **Reglas de negocio:**
  1. Solo se concederá acceso si las credenciales son válidas y la cuenta está activa.
  2. Las credenciales incorrectas producirán un rechazo de autenticación.
  3. Las operaciones protegidas exigirán autenticación válida.
- **Salidas esperadas:** Sesión autenticada o mensaje de error sin revelar la contraseña.

#### RF-03. Cierre de sesión

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** El sistema permitirá finalizar la sesión activa del usuario.
- **Entradas:** Solicitud de cierre de sesión.
- **Reglas de negocio:**
  1. Se eliminará del cliente la información de autenticación utilizada por la sesión.
  2. Tras el cierre, no se podrá acceder a las áreas protegidas desde ese cliente sin autenticarse de nuevo.
- **Salidas esperadas:** Confirmación del cierre y acceso restringido a las áreas protegidas.

#### RF-04. Consulta y modificación del perfil

- **Prioridad MoSCoW:** Could Have.
- **Descripción:** El usuario autenticado podrá consultar y modificar su nombre visible y otros datos básicos editables de su perfil.
- **Entradas:** Solicitud de consulta o nuevos valores de los campos editables.
- **Reglas de negocio:**
  1. Solo el propietario de la cuenta podrá modificar su perfil.
  2. Los valores se validarán antes de guardarse.
  3. Los cambios aceptados persistirán tras cerrar y volver a iniciar sesión.
- **Salidas esperadas:** Datos actuales del perfil, confirmación de cambios o errores de validación.

#### RF-05. Eliminación de cuenta

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** El usuario autenticado podrá solicitar la eliminación de su propia cuenta.
- **Entradas:** Solicitud de eliminación y confirmación expresa.
- **Reglas de negocio:**
  1. La eliminación exigirá confirmación previa.
  2. Solo podrá solicitarse para la cuenta autenticada.
  3. Los datos personales correspondientes se eliminarán o anonimizarán, respetando las obligaciones legales de conservación que resulten aplicables.
  4. La cuenta eliminada no podrá volver a iniciar sesión.
- **Salidas esperadas:** Confirmación de eliminación o mensaje de error.

### 2.2. Gestión de salas y colaboración

#### RF-06. Creación de salas musicales

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Un usuario autenticado podrá crear una sala musical.
- **Entradas:** Solicitud de creación.
- **Reglas de negocio:**
  1. Solo los usuarios autenticados podrán crear salas.
  2. Cada sala recibirá un identificador único.
  3. El creador quedará asociado como administrador de esa sala.
- **Salidas esperadas:** Sala creada, identificador y datos necesarios para acceder a ella.

#### RF-07. Acceso mediante invitación

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Un usuario autenticado podrá acceder a una sala mediante código o enlace de invitación.
- **Entradas:** Código o enlace de invitación.
- **Reglas de negocio:**
  1. El usuario deberá estar autenticado.
  2. La referencia deberá corresponder a una sala existente.
  3. Se comprobarán las restricciones de acceso vigentes para esa sala.
  4. Se rechazará el acceso cuando la sala no exista o el usuario no esté autorizado.
- **Salidas esperadas:** Acceso a la sala o mensaje explicativo de rechazo.

#### RF-08. Configuración de privacidad

- **Prioridad MoSCoW:** Should Have.
- **Descripción:** El administrador de una sala podrá establecerla como pública o privada.
- **Entradas:** Identificador de sala y modalidad de privacidad.
- **Reglas de negocio:**
  1. Solo el administrador podrá modificar la privacidad.
  2. Se admitirán los estados «pública» y «privada».
  3. Las salas privadas requerirán una invitación válida para el acceso.
  4. La configuración se conservará tras recargar la página.
- **Salidas esperadas:** Privacidad actualizada o mensaje de error por falta de permisos o datos inválidos.

#### RF-09. Visualización de participantes

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Los participantes podrán consultar quién está conectado a su sala.
- **Entradas:** Identificador de sala y eventos de conexión o desconexión.
- **Reglas de negocio:**
  1. Se mostrarán los usuarios conectados a la sala correspondiente.
  2. Las entradas y salidas actualizarán la lista mediante WebSockets.
  3. La actualización no requerirá recargar la página.
- **Salidas esperadas:** Lista de participantes conectados actualizada.

### 2.3. Reproducción, listas y catálogo musical

#### RF-10. Selección de canciones

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Un participante podrá seleccionar canciones de YouTube o SoundCloud para la sesión musical.
- **Entradas:** Referencia de canción y proveedor.
- **Reglas de negocio:**
  1. El usuario deberá pertenecer a la sala.
  2. La referencia deberá identificar contenido válido del proveedor indicado.
  3. Se mostrará la información disponible de la canción y se identificará su proveedor.
  4. Si el contenido no está disponible, se comunicará el error.
- **Salidas esperadas:** Canción seleccionada con sus metadatos disponibles o mensaje de error.

#### RF-11. Incorporación a la cola compartida

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Los participantes podrán añadir canciones a la cola musical compartida.
- **Entradas:** Identificador de sala y canción seleccionada.
- **Reglas de negocio:**
  1. Solo los participantes de la sala podrán añadir canciones.
  2. Cada incorporación conservará los elementos ya existentes.
  3. Las incorporaciones simultáneas no provocarán pérdida de aportaciones.
- **Salidas esperadas:** Confirmación de incorporación y cola actualizada.

#### RF-12. Actualización de la cola en tiempo real

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** Los cambios de la cola se comunicarán a los participantes conectados a la sala.
- **Entradas:** Evento de cambio en la cola e identificador de sala.
- **Reglas de negocio:**
  1. La comunicación utilizará WebSockets.
  2. No será necesario recargar la página.
  3. Los participantes recibirán el mismo estado actualizado de la cola.
- **Salidas esperadas:** Cola compartida actualizada en las interfaces conectadas.

#### RF-13. Reproducción sincronizada

- **Prioridad MoSCoW:** Must Have.
- **Descripción:** El sistema coordinará la reproducción musical entre los participantes de una sala.
- **Entradas:** Identificador de sala y eventos de reproducción, pausa o cambio de canción.
- **Reglas de negocio:**
  1. Los eventos se comunicarán a los participantes conectados.
  2. Los clientes mantendrán la misma canción y un estado de reproducción coordinado.
  3. En una prueba de al menos tres usuarios, la diferencia de reproducción entre clientes será inferior a 2 segundos en condiciones normales de conexión.
  4. El control de reproducción estará limitado por las capacidades y condiciones de uso de YouTube y SoundCloud.
- **Salidas esperadas:** Estado de reproducción coordinado o notificación de imposibilidad de reproducción cuando el proveedor lo impida.

#### RF-14. Votación y priorización de canciones

- **Prioridad MoSCoW:** Should Have.
- **Descripción:** Los participantes podrán votar canciones propuestas para influir en el orden de la cola.
- **Entradas:** Identificador de sala, canción y usuario autenticado.
- **Reglas de negocio:**
  1. Solo los participantes de la sala podrán votar.
  2. Cada usuario podrá emitir un voto por canción.
  3. Los votos determinarán la prioridad de las canciones de la cola.
  4. El orden resultante se comunicará a todos los participantes.
- **Salidas esperadas:** Voto registrado, recuento actualizado y cola reordenada.

## 3. Requisitos no funcionales

| Código | Categoría | Requisito | Métrica objetiva y verificación |
|---|---|---|---|
| **RNF-01** | Rendimiento | Las consultas habituales de la API responderán en un tiempo acotado. | Con **20 usuarios concurrentes**, al menos el **95 %** de las consultas de perfil y salas responderá en **menos de 500 ms**, medido mediante prueba de carga. |
| **RNF-02** | Seguridad | Se protegerán credenciales y recursos privados. | El **100 %** de las contraseñas almacenadas utilizará hash **BCrypt con factor de coste ≥ 10**; el **100 %** de las pruebas de acceso no autenticado a endpoints protegidos deberá ser rechazado. Verificación mediante pruebas y revisión de persistencia. |
| **RNF-03** | RGPD | Se informará del tratamiento de datos personales y se atenderá la eliminación de cuentas. | El **100 %** de los formularios que recojan datos personales enlazará la información de privacidad. En el **100 %** de las pruebas de eliminación confirmada, la cuenta quedará inhabilitada y los datos personales se eliminarán o anonimizarán, salvo conservación legal aplicable. |
| **RNF-04** | Usabilidad y accesibilidad | Los flujos principales serán accesibles y la interfaz adaptable. | Los flujos de registro, inicio de sesión, creación y acceso a salas cumplirán los **criterios aplicables de WCAG 2.1 AA**, verificados mediante revisión automática y manual. No habrá desplazamiento horizontal no previsto a **375, 768 y 1440 px** de ancho. |
| **RNF-05** | Despliegue e infraestructura | Los servicios se podrán iniciar con Docker Compose. | `docker compose up -d --build` iniciará correctamente el **100 % de los servicios definidos** y el backend superará una prueba de conexión con MySQL 8.4. |
| **RNF-06** | Tiempo real | Las actualizaciones de participantes y cola se propagarán rápidamente. | Con **10 usuarios conectados a una sala**, al menos el **95 %** de los eventos de entrada, salida y cambio de cola llegará a los clientes en **menos de 2 segundos**, medido desde la emisión del evento. |
| **RNF-07** | Compatibilidad | Los flujos principales funcionarán en navegadores actuales. | El **100 %** de los flujos de registro, inicio de sesión, creación y acceso a salas superará las pruebas en las **dos últimas versiones estables de Chrome y Firefox** y en una versión estable reciente de Chrome para Android. |

## 4. Matriz de trazabilidad

| RF | Requisito funcional | MoSCoW | Historia del backlog | Épica |
|---|---|---|---|---|
| RF-01 | Registro de usuarios | **Must** | US01 | Autenticación y usuarios |
| RF-02 | Inicio de sesión | **Must** | US02 | Autenticación y usuarios |
| RF-03 | Cierre de sesión | **Must** | US02 | Autenticación y usuarios |
| RF-04 | Consulta y modificación del perfil | **Could** | US03 | Autenticación y usuarios |
| RF-05 | Eliminación de cuenta | **Must** | US04 | Autenticación y usuarios |
| RF-06 | Creación de salas musicales | **Must** | US05 | Salas y colaboración |
| RF-07 | Acceso mediante invitación | **Must** | US06 | Salas y colaboración |
| RF-08 | Configuración de privacidad | **Should** | US07 | Salas y colaboración |
| RF-09 | Visualización de participantes | **Must** | US08 | Salas y colaboración |
| RF-10 | Selección de canciones | **Must** | US09 | Reproducción y catálogo |
| RF-11 | Incorporación a la cola compartida | **Must** | US10 | Reproducción y catálogo |
| RF-12 | Actualización de la cola en tiempo real | **Must** | US10 | Reproducción y catálogo |
| RF-13 | Reproducción sincronizada | **Must** | US11 | Reproducción y catálogo |
| RF-14 | Votación y priorización de canciones | **Should** | US12 | Reproducción y catálogo |

Se clasifican como **Should Have** la configuración de privacidad (`RF-08`) y las votaciones (`RF-14`), porque puede validarse una primera experiencia colaborativa con salas accesibles mediante invitación y una cola compartida sin priorización por votos. 

La consulta y modificación del perfil (`RF-04`) se clasifica como **Could Have**, porque no condiciona la escucha musical colaborativa.