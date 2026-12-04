# Integrar el proyecto en tu portafolio actual / Add to your current portfolio

## Español

### 1. Objetivo

El proyecto MUREX DataMart & Financial Reporting está integrado dentro del repositorio existente:

`Diquinon/diego-quinones-portfolio`

No es necesario crear otro repositorio ni modificar la configuración actual de GitHub Pages.

La ubicación del proyecto es:

`projects/murex/`

### 2. Estructura del repositorio

La estructura del proyecto dentro del portafolio es:

```text
diego-quinones-portfolio/
│
├── assets/
│
├── projects/
│   └── murex/
│       ├── dashboard/
│       ├── data/
│       ├── database/
│       ├── docs/
│       ├── portfolio/
│       ├── reports/
│       ├── scripts/
│       ├── sql/
│       └── README.md
│
├── index.html
└── README.md
```

La carpeta `.venv` contiene el entorno virtual local de Python y no debe publicarse en GitHub.

### 3. Revisar la página de demostración

Antes de publicar, comprueba si existe:

`projects/murex/portfolio/murex-project.html`

Si está disponible, puedes abrirla localmente para revisar la presentación del proyecto.

La página de demostración es independiente de la página principal del portafolio.

### 4. Integrar el proyecto en la página principal

Para mostrar el proyecto MUREX desde la página principal:

1. Abre el `index.html` ubicado en la raíz del repositorio.
2. Identifica la sección de proyectos.
3. Revisa el contenido de `projects/murex/portfolio/website-section-snippet.html`, si existe.
4. Adapta el fragmento HTML a la estructura y clases CSS de la página principal.
5. Guarda los cambios.
6. Comprueba la página localmente antes de publicarla.

No reemplaces el `index.html` completo por un fragmento HTML.

Si la estructura de la página principal no está clara, revisa el archivo completo antes de insertar el bloque.

### 5. Publicar mediante GitHub Desktop

Cuando la revisión local esté terminada:

1. Abre GitHub Desktop.
2. Selecciona el repositorio `diego-quinones-portfolio`.
3. Revisa los archivos modificados en **Changes**.
4. Comprueba que no se incluyan archivos temporales, bases de datos locales innecesarias ni el entorno `.venv`.
5. Escribe el siguiente mensaje en Summary:

`Update MUREX DataMart portfolio project`

6. Selecciona **Commit to main**.
7. Selecciona **Push origin**.

### 6. URLs del proyecto publicado

Repositorio:

https://github.com/Diquinon/diego-quinones-portfolio

Carpeta del proyecto:

https://github.com/Diquinon/diego-quinones-portfolio/tree/main/projects/murex

Página de demostración prevista:

https://diquinon.github.io/diego-quinones-portfolio/projects/murex/portfolio/murex-project.html

La URL de demostración estará disponible si el archivo existe, se publica y GitHub Pages sirve correctamente esa ruta.

### 7. Consideraciones técnicas

- No es necesario crear un repositorio independiente.
- No se debe reemplazar la página principal del portafolio.
- Los fragmentos HTML deben adaptarse a los estilos existentes.
- El entorno virtual `.venv` no debe incluirse en el repositorio.
- La base DuckDB local y los datos sintéticos deben revisarse antes de decidir qué archivos publicar.
- La página de demostración no implica una conexión real con MUREX.
- Los cambios deben probarse localmente antes de hacer commit y push.

---

## English

### Integration with the existing portfolio

The MUREX DataMart & Financial Reporting project is designed to live inside the existing GitHub Pages repository:

`Diquinon/diego-quinones-portfolio`

The project is located in:

`projects/murex/`

No additional repository or GitHub Pages configuration is required.

### Publication workflow

1. Review the MUREX project files locally.
2. Verify the standalone project page, if available.
3. Adapt the supplied HTML project snippet to the root portfolio layout.
4. Test the page locally.
5. Review the changes in GitHub Desktop.
6. Exclude local virtual environments and unnecessary temporary files.
7. Commit the changes.
8. Push the commit to the remote repository.
9. Verify the published GitHub Pages URLs.

### Important considerations

The supplied HTML snippet is an example and may require adaptation to the existing CSS classes.

Do not replace the root `index.html` with a partial HTML fragment.

The MUREX demonstration page can be published independently of the main portfolio project card, provided the file exists and its URL is correctly configured.

The project is a synthetic technical demonstration and does not represent a production MUREX integration.