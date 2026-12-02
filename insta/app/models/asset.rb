# == Schema Information
#
# Table name: assets
#
#  id            :bigint           not null, primary key
#  position      :integer
#  viewable_type :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  viewable_id   :bigint
#
# Indexes
#
#  index_assets_on_viewable  (viewable_type,viewable_id)
#
class Asset < ApplicationRecord
  VIEWABLE_TYPES = ["Post"].freeze
  SUPPORTED_CONTENT_TYPES = [
    "image/jpeg",
    "image/png",
    "image/gif",
    "image/webp",
    "video/mp4",
    "video/webm",
  ].freeze
  MAX_FILE_SIZE = 25.megabytes

  belongs_to :viewable, polymorphic: true, touch: true
  has_one_attached :attachment

  delegate :key, :attached?, :variant, :variable?, :blob, :filename, to: :attachment

  validates :viewable_type, inclusion: { in: VIEWABLE_TYPES }
  validate :attachment_is_supported

  def url(style)
    return placeholder(style) unless attachment.attached?

    attachment.variant(resize_to_limit: dimensions_for_style(style))
  end

  def placeholder(style)
    "noimage/#{style}.png"
  end

  def dimensions_for_style(style)
    dimensions = self.class.styles.with_indifferent_access[style] || self.class.styles.with_indifferent_access[default_style]
    dimensions.split('x').map(&:to_i)
  end

  def square
    attachment.variant(resize_to_limit: [460, 625])
  end

  # Portrait (vertical)
  def portrait
    attachment.variant(resize_to_fill: [1080, 1350])
  end

  # Landscape (horizontal)
  def landscape
    attachment.variant(resize_to_fill: [1080, 566])
  end

  private

  def attachment_is_supported
    return unless attachment.attached?

    if SUPPORTED_CONTENT_TYPES.exclude?(attachment.content_type)
      errors.add(:attachment, "must be a JPEG, PNG, GIF, WebP, MP4, or WebM file")
    end
    errors.add(:attachment, "must be no larger than 25 MB") if attachment.byte_size > MAX_FILE_SIZE
  end
end
