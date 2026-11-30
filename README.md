# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version


* System dependencies
- yarn global
- nodemon global 
- `wkhtmltopdf` para los reportes PDF (ver `docs/reportes_pdf.md`). En Windows: `winget install wkhtmltopdf.wkhtmltox`.

* Configuration
- Copia `.env.example` a `.env` y define las credenciales de PostgreSQL (`DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD`).
- `.env` está en `.gitignore`: nunca se versiona. En producción las variables `DB_*` se definen en el servidor.

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
