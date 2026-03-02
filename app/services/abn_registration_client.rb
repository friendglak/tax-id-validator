# frozen_string_literal: true

require "net/http"
require "rexml/document"

class AbnRegistrationClient
  class Error < StandardError; end
  class ApiUnreachableError < Error; end
  class BusinessNotRegisteredError < Error; end

  def initialize(base_url: nil)
    @base_url = base_url || ENV.fetch("ABN_QUERY_URL", "http://localhost:8080")
  end

  def lookup(abn)
    uri = URI("#{@base_url}/queryABN")
    uri.query = URI.encode_www_form(abn: abn)

    response = Net::HTTP.get_response(uri)

    case response.code.to_i
    when 500
      raise ApiUnreachableError, "registration API could not be reached"
    when 404
      raise BusinessNotRegisteredError, "business is not registered"
    when 200
      parse_response(response.body, abn)
    else
      raise ApiUnreachableError, "registration API could not be reached"
    end
  end

  private

  def parse_response(xml_body, abn)
    doc = REXML::Document.new(xml_body)

    business_entity = REXML::XPath.first(doc, "//businessEntity")
    return { gst_registered: false, name: nil, address: nil } unless business_entity

    gst = parse_boolean(REXML::XPath.first(business_entity, "goodsAndServicesTax")&.text)
    name = REXML::XPath.first(business_entity, "organisationName")&.text
    state = REXML::XPath.first(business_entity, "address/stateCode")&.text
    postcode = REXML::XPath.first(business_entity, "address/postcode")&.text
    address = [state, postcode].compact.join(" ").presence

    {
      gst_registered: gst,
      name: name,
      address: address
    }
  end

  def parse_boolean(value)
    return false if value.nil? || value.to_s.strip.empty?
    %w[true 1 yes].include?(value.to_s.strip.downcase)
  end
end
