# frozen_string_literal: true

module Tin
  class AuAbnValidator
    def self.validate(normalized)
      return { valid: false, formatted: nil, errors: ["must be 11 digits"] } unless normalized.match?(/\A\d{11}\z/)

      formatted = format_tin(normalized)
      { valid: true, formatted: formatted, errors: [] }
    end

    def self.format_tin(digits)
      "#{digits[0, 2]} #{digits[2, 3]} #{digits[5, 3]} #{digits[8, 3]}"
    end
  end
end
