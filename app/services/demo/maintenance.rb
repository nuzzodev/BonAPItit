# app/services/demo/maintenance.rb
# Garantiza que la demo esté lista antes de atender una petición:
#   - primer uso: siembra no destructiva (Demo::Seed)
#   - cada 3 días: limpieza y re-siembra (Demo::Cleanup)
#
# Es una red de seguridad además del job recurrente de Solid Queue, útil en
# desarrollo o si el supervisor de jobs no está corriendo.
class Demo::Maintenance
  class << self
    def ensure_ready!
      return unless Demo.enabled?
      return if fresh?

      ActiveRecord::Base.transaction do
        Demo.lock!
        unless fresh?
          if Setting.exists?(key: Demo::INITIALIZED_KEY)
            Demo::Cleanup.call
          else
            Demo::Seed.call
          end
        end
      end
    rescue ActiveRecord::ActiveRecordError => e
      Rails.logger.warn("[Demo] No se pudo preparar el modo demo: #{e.class}: #{e.message}")
    end

    private

    def fresh?
      raw = Setting.find_by(key: Demo::LAST_CLEANUP_KEY)&.value
      return false if raw.blank?

      Time.zone.parse(raw) > Demo::CLEANUP_INTERVAL.ago
    rescue ArgumentError
      false
    end
  end
end
