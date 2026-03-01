# frozen_string_literal: true

module Tin
  class AuAbnValidator
    WEIGHTS = [10, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19].freeze

    def self.validate(normalized)
      return { valid: false, formatted: nil, errors: ["must be 11 digits"] } unless normalized.match?(/\A\d{11}\z/)

      unless valid_checksum?(normalized)
        formatted = format_tin(normalized)
        return { valid: false, formatted: formatted, errors: ["invalid checksum"] }
      end

      formatted = format_tin(normalized)
      { valid: true, formatted: formatted, errors: [] }
    end

    def self.valid_checksum?(digits)
      first_digit = digits[0].to_i - 1
      sum = first_digit * WEIGHTS[0]

      (1..10).each do |i|
        sum += digits[i].to_i * WEIGHTS[i]
      end

      (sum % 89).zero?
    end

    def self.format_tin(digits)
      "#{digits[0, 2]} #{digits[2, 3]} #{digits[5, 3]} #{digits[8, 3]}"
    end
  end
end
