# Integrar el proyecto en tu portafolio actual / Add to your current portfolio

## Español

El proyecto está preparado para incorporarse al repositorio que ya publica tu web: `Diquinon/diego-quinones-portfolio`. No necesitas crear otro repositorio ni cambiar la configuración de GitHub Pages.

1. Descarga y descomprime `MUREX_DataMart_Financial_Reporting_Demo.zip`.
2. Abre la carpeta del repositorio local `diego-quinones-portfolio` en el Explorador de Windows (desde GitHub Desktop: **Repository → Show in Explorer**).
3. Dentro del repositorio crea esta ruta: `projects/murex/`.
4. Copia dentro de `projects/murex/` el contenido del paquete: `README.md`, `sql/`, `data/`, `docs/` y `portfolio/`.
5. Abre `projects/murex/portfolio/murex-project.html` localmente para revisar la página de demostración.
6. Para enlazarla desde tu página principal, abre `index.html` y agrega el contenido de `portfolio/website-section-snippet.html` dentro de la sección de proyectos. Si tu `index.html` no tiene una sección de proyectos, no pegues el bloque a ciegas: comparte el archivo para ubicarlo correctamente.
7. En GitHub Desktop revisa los archivos nuevos en **Changes**, escribe `Add MUREX DataMart portfolio demo` en Summary, haz **Commit to main** y después **Push origin**.
8. Tras publicarse, la demo quedará en:
   `https://diquinon.github.io/diego-quinones-portfolio/projects/murex/portfolio/murex-project.html`

La carpeta del proyecto en GitHub quedará en:
`https://github.com/Diquinon/diego-quinones-portfolio/tree/main/projects/murex`

## English

This project is designed to live inside your existing GitHub Pages repository. Copy the package contents into `projects/murex/`, add the supplied project-card snippet to the Projects section of your root `index.html`, then commit and push using GitHub Desktop.

## Nota técnica

El bloque HTML es un fragmento de ejemplo y puede requerir adaptar sus clases CSS a las que ya utiliza tu página. No reemplaces tu `index.html` completo por este fragmento. La página `murex-project.html` es independiente y puede publicarse aunque todavía no agregues la tarjeta a la página principal.
