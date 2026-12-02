# app/models/concerns/has_images.rb
# Concern for records that can hold multiple uploaded images.
#
# Backend-only property: associates several images through Active Storage and
# caps the total at MAX_IMAGES per record. Not limited to frontend uploads;
# `images.attach(...)`, `images=`, or a permitted `images: []` param all go
# through the same validation.
module HasImages
  extend ActiveSupport::Concern

  MAX_IMAGES = 5

  included do
    has_many_attached :images

    validate :images_within_limit
  end

  # Current total, including any pending (not yet saved) attachments.
  def image_count
    images.count
  end

  # True if one more image can be attached without exceeding MAX_IMAGES.
  def image_slot_available?
    image_count < MAX_IMAGES
  end

  private

  def images_within_limit
    return if image_count <= MAX_IMAGES

    errors.add(:images, "no puede tener más de #{MAX_IMAGES} imágenes")
  end
end
