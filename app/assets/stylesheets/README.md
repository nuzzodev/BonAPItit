<!-- app/assets/stylesheets/README.md -->
# Estilos (Sass)

Un único bundle (`app/assets/builds/application.css`), compilado desde
`application.sass.scss`.

## Estructura

```
stylesheets/
├── application.sass.scss   # entrypoint: solo imports, en orden
├── base/                   # :root, elementos globales y utilidades propias
├── themes/                 # un partial por tema + tokens compartidos
├── bootstrap-overrides/    # overrides de clases Bootstrap
├── components/             # clases propias (app-*, kds-*, product-*, …)
└── pages/                  # estilos de una página (landing)
```

## Reglas

- Los **temas** solo contienen variables `--bs-*` / `--brand-*` y ajustes
  puntuales de esa paleta. Los tokens compartidos van en `themes/_base.scss`.
- En **bootstrap-overrides** solo hay selectores de clases Bootstrap.
  Si una regla combina una clase Bootstrap con una clase propia
  (`.kds-detail-card .btn-info`), va al componente correspondiente.
- Los **componentes** se nombran con prefijo propio (`app-`, `kds-`, `product-`,
  `image-`, `theme-`, `status-`).
- La **landing** vive en `pages/landing/` y se divide por secciones.
- El orden de imports del entrypoint es: vendor → tokens → temas →
  overrides → base → componentes → páginas.
