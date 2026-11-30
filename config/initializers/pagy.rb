# Paginación de listados.
#
# El límite global se puede sobreescribir en cada controlador pasando
# `limit:` a `pagy`. El kardex, por ejemplo, usa 50.
Pagy::OPTIONS[:limit] = 25
Pagy::OPTIONS.freeze
