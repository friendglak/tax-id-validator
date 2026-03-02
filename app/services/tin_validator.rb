# frozen_string_literal: true

class TinValidator
  TIN_TYPES = %w[au_abn au_acn ca_gst in_gst].freeze

  def self.validate(country:, number:, abn_client: nil)
    country = country.to_s.upcase.strip
    normalized = number.to_s.gsub(/\s+/, "").gsub(/[-–—]/, "")

    return error_result("country is required") if country.blank?
    return error_result("number is required") if normalized.blank?

    case country
    when "AU"
      validate_au(normalized, abn_client: abn_client)
    when "CA"
      validate_ca(normalized)
    when "IN"
      validate_in(normalized)
    else
      error_result("unsupported country: #{country}")
    end
  end

  def self.validate_au(normalized, abn_client: nil)
    digits_only = normalized.gsub(/\D/, "")

    if digits_only.length == 11
      result = Tin::AuAbnValidator.validate(digits_only)
      result = result.merge(tin_type: "au_abn")

      if result[:valid]
        client = abn_client || AbnRegistrationClient.new
        result = validate_abn_registration(result, digits_only, client)
      end

      result
    elsif digits_only.length == 9
      result = Tin::AuAcnValidator.validate(digits_only)
      result.merge(tin_type: "au_acn")
    else
      { valid: false, tin_type: nil, formatted: nil, errors: ["AU TIN must be 9 digits (ACN) or 11 digits (ABN)"], business_registration: nil }
    end
  end

  def self.validate_abn_registration(result, abn, client)
    lookup = client.lookup(abn)

    unless lookup[:gst_registered]
      return result.merge(
        valid: false,
        errors: result[:errors] + ["not registered for GST"],
        business_registration: nil
      )
    end

    result.merge(
      business_registration: {
        name: lookup[:name],
        address: lookup[:address]
      }.compact
    )
  rescue AbnRegistrationClient::ApiUnreachableError => e
    result.merge(
      valid: false,
      errors: result[:errors] + [e.message],
      business_registration: nil
    )
  rescue AbnRegistrationClient::BusinessNotRegisteredError => e
    result.merge(
      valid: false,
      errors: result[:errors] + [e.message],
      business_registration: nil
    )
  end

  def self.validate_ca(normalized)
    result = Tin::CaGstValidator.validate(normalized)
    result.merge(tin_type: "ca_gst", business_registration: nil)
  end

  def self.validate_in(normalized)
    result = Tin::InGstValidator.validate(normalized)
    result.merge(tin_type: "in_gst", business_registration: nil)
  end

  def self.error_result(message)
    { valid: false, tin_type: nil, formatted: nil, errors: [message], business_registration: nil }
  end
end
