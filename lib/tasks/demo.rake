# lib/tasks/demo.rake
namespace :demo do
  desc "Siembra datos de demostración sin borrar datos existentes (requiere DEMO_MODE=true)"
  task seed: :environment do
    abort "DEMO_MODE no está activo. Define DEMO_MODE=true en el entorno." unless Demo.enabled?

    Demo::Seed.call
    puts "Datos de demo listos. Credenciales:"
    Demo::ACCOUNTS.each do |account|
      puts "  #{account[:role].ljust(14)} #{account[:email]} / #{Demo::PASSWORD}"
    end
  end

  desc "Limpia los datos de demo y vuelve a sembrarlos (requiere DEMO_MODE=true)"
  task cleanup: :environment do
    abort "DEMO_MODE no está activo. Define DEMO_MODE=true en el entorno." unless Demo.enabled?

    Demo::Cleanup.call
    puts "Demo limpia y restaurada con datos de ejemplo."
  end
  task reset: :cleanup
end
