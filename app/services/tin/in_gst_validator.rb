# frozen_string_literal: true

module Tin
  class InGstValidator
    FORMAT_REGEX = /\A\d{2}[A-Za-z0-9]{10}\d[A-Za-z]\d\z/

    def self.validate(normalized)
      cleaned = normalized.gsub(/\s+/, "").upcase
      return { valid: false, formatted: nil, errors: ["must match format NNXXXXXXXXXXNAN (15 chars)"] } unless cleaned.length == 15 && cleaned.match?(FORMAT_REGEX)

      { valid: true, formatted: cleaned, errors: [] }
    end
  end
end
