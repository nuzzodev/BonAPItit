# app/jobs/demo/cleanup_job.rb
class Demo::CleanupJob < ApplicationJob
  queue_as :default

  def perform
    return unless Demo.enabled?

    Demo::Cleanup.call
  end
end
