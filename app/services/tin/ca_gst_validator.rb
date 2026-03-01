# frozen_string_literal: true

module Tin
  class CaGstValidator
    SUFFIX = "RT0001"

    def self.validate(normalized)
      cleaned = normalized.gsub(/\s+/, "")

      if (m = cleaned.match(/\A(\d{9})RT0001\z/i))
        formatted = "#{m[1]}#{SUFFIX}"
      elsif (m = cleaned.match(/\A(\d{9})\z/))
        formatted = "#{m[1]}#{SUFFIX}"
      else
        return { valid: false, formatted: nil, errors: ["must have 9 digits (optionally followed by RT0001)"] }
      end

      { valid: true, formatted: formatted, errors: [] }
    end
  end
end
