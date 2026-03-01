# frozen_string_literal: true

module Tin
  class AuAcnValidator
    def self.validate(normalized)
      return { valid: false, formatted: nil, errors: ["must be 9 digits"] } unless normalized.match?(/\A\d{9}\z/)

      formatted = format_tin(normalized)
      { valid: true, formatted: formatted, errors: [] }
    end

    def self.format_tin(digits)
      "#{digits[0, 3]} #{digits[3, 3]} #{digits[6, 3]}"
    end
  end
end
