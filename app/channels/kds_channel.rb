# app/channels/kds_channel.rb
# Canal en vivo del KDS.
#
# El servidor solo envía una señal `refresh`; cada cliente vuelve a pedir
# `kds/board` con su propia sesión. Así se respetan los permisos por rol
# (los botones de acción se renderizan según la habilidad de cada usuario)
# y el tablero se mantiene ligero en el socket.
class KdsChannel < ApplicationCable::Channel
  STREAM = "kds".freeze

  # Notifica a todos los KDS conectados que el tablero cambió.
  def self.broadcast_refresh
    ActionCable.server.broadcast(STREAM, { event: "refresh" })
  end

  def subscribed
    reject unless Ability.new(current_user).can?(:read, :kds)

    stream_from STREAM
  end
end
